import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/gateway_client.dart';
import '../../../core/network/sse.dart';
import '../domain/planner.dart';
import '../domain/planner_repository.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>(
  (ref) => PlannerRepositoryImpl(ref.watch(gatewayClientProvider)),
);

const _base = '/api/ai';

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int _int(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;

ProposalStatus _status(Object? value) => switch (value) {
  'APPLIED' => ProposalStatus.applied,
  'PARTIALLY_APPLIED' => ProposalStatus.partiallyApplied,
  _ => ProposalStatus.pending,
};

ProposalActivity _activity(Map<String, dynamic> json) => ProposalActivity(
  itemKey: _text(json['itemKey']) ?? '',
  title: _text(json['title']) ?? '',
  timeSlot: _text(json['timeSlot']),
  description: _text(json['description']),
  category: _text(json['category']),
  estimatedCost: _text(json['estimatedCost']),
  address: _text(json['address']),
  placeId: _text(json['placeId']),
);

/// Reads a proposal from the tool output or `GET /proposals/:id`
/// (`itineraryJson` + row fields).
TripProposal? proposalFromJson(Map<String, dynamic> json) {
  final id = _text(json['proposalId']) ?? _text(json['id']);
  if (id == null || json['days'] is! List) return null;
  return TripProposal(
    id: id,
    title: _text(json['title']) ?? '',
    destination: _text(json['destination']) ?? '',
    durationDays: _int(json['durationDays'], 1),
    summary: _text(json['summary']),
    estimatedBudget: _text(json['estimatedBudget']),
    status: _status(json['status']),
    // A plan the server saved by itself names the trip under `autoCommit`.
    appliedTripId:
        _text(json['appliedTripId']) ??
        (json['autoCommit'] is Map
            ? _text((json['autoCommit'] as Map)['tripId'])
            : null),
    changedDays: [
      if (json['changedDays'] case final List<dynamic> changed)
        for (final day in changed)
          if (day is num) day.toInt(),
    ],
    days: [
      for (final day in asJsonList(json['days']))
        ProposalDay(
          dayNumber: _int(day['dayNumber'], 1),
          theme: _text(day['theme']) ?? '',
          activities: [
            for (final a in asJsonList(day['activities'])) _activity(a),
          ],
        ),
    ],
  );
}

PlannerChat _chat(Map<String, dynamic> json) => PlannerChat(
  id: _text(json['id']) ?? '',
  title: _text(json['title']) ?? '',
  tripId: _text(json['tripId']),
  updatedAt:
      DateTime.tryParse('${json['updatedAt'] ?? ''}')?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0),
);

/// Turns a stored assistant/user message (`parts`) into a [PlannerMessage].
PlannerMessage? messageFromJson(Map<String, dynamic> json) {
  final role = json['role'];
  if (role != 'user' && role != 'assistant') return null;
  final buffer = StringBuffer();
  final proposals = <TripProposal>[];
  for (final part in asJsonList(json['parts'])) {
    final type = part['type'];
    if (type == 'text') {
      buffer.write(part['text'] ?? '');
    } else if (type == 'tool-createTripProposal' ||
        type == 'tool-reviseTripDraft') {
      final output = part['output'];
      if (output is Map<String, dynamic> && output['success'] == true) {
        final proposal = proposalFromJson(output);
        if (proposal != null) proposals.add(proposal);
      }
    }
  }
  final text = buffer.toString().trim();
  if (text.isEmpty && proposals.isEmpty) return null;
  return PlannerMessage(
    id: _text(json['id']) ?? '',
    role: role == 'user' ? PlannerRole.user : PlannerRole.assistant,
    text: text,
    proposals: proposals,
  );
}

/// Decodes the Vercel AI SDK UI message stream into [PlannerEvent]s.
Stream<PlannerEvent> decodePlannerStream(Stream<SseEvent> events) async* {
  final toolNames = <String, String>{};
  await for (final event in events) {
    if (event.data == '[DONE]') return;
    Object? decoded;
    try {
      decoded = jsonDecode(event.data);
    } on FormatException {
      continue;
    }
    if (decoded is! Map<String, dynamic>) continue;
    switch (decoded['type']) {
      case 'text-delta':
        final delta = decoded['delta'];
        if (delta is String && delta.isNotEmpty) yield TextDelta(delta);
      case 'tool-input-start' || 'tool-input-available':
        final name = _text(decoded['toolName']);
        final callId = _text(decoded['toolCallId']);
        if (name != null) {
          if (callId != null && toolNames[callId] == null) {
            yield ToolStarted(name);
          }
          if (callId != null) toolNames[callId] = name;
        }
      case 'tool-output-available':
        final name = toolNames[_text(decoded['toolCallId']) ?? ''];
        final output = decoded['output'];
        if ((name == 'createTripProposal' || name == 'reviseTripDraft') &&
            output is Map<String, dynamic> &&
            output['success'] == true) {
          final proposal = proposalFromJson(output);
          if (proposal != null) yield ProposalReady(proposal);
        }
      case 'error':
        yield const StreamFailed();
        return;
    }
  }
}

class PlannerRepositoryImpl implements PlannerRepository {
  PlannerRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<AiModelList> models() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>('$_base/models');
    final data = response.data ?? const {};
    return AiModelList(
      models: [
        for (final m in asJsonList(data['models']))
          AiModel(
            id: _text(m['id']) ?? '',
            name: _text(m['name']) ?? '',
            description: _text(m['description']),
            badge: _text(m['badge']),
          ),
      ],
      defaultId: _text(data['defaultModel']) ?? '',
    );
  });

  @override
  Future<List<PlannerChat>> chats() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>('$_base/chats');
    return [for (final c in asJsonList(response.data?['chats'])) _chat(c)];
  });

  @override
  Future<List<PlannerMessage>> history(String chatId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/chats/${Uri.encodeComponent(chatId)}/messages',
    );
    return [
      for (final m in asJsonList(response.data?['messages']))
        ?messageFromJson(m),
    ];
  });

  @override
  Future<void> deleteChat(String chatId) => guardApi(() async {
    await _dio.delete<void>('$_base/chats/${Uri.encodeComponent(chatId)}');
  });

  @override
  Stream<PlannerEvent> send({
    required String chatId,
    required String messageId,
    required String text,
    String? modelId,
  }) async* {
    try {
      yield* decodePlannerStream(
        openSse(
          _dio,
          '$_base/chat',
          method: 'POST',
          body: {
            'id': chatId,
            // Nothing goes into the trip until the user saves it.
            'saveMode': 'manual',
            'message': {
              'id': messageId,
              'role': 'user',
              'parts': [
                {'type': 'text', 'text': text},
              ],
            },
            'selectedModel': ?modelId,
          },
        ),
      );
    } on Object {
      yield const StreamFailed();
    }
  }

  @override
  Future<TripProposal> proposal(String proposalId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/proposals/${Uri.encodeComponent(proposalId)}',
    );
    final row = asJsonMap(response.data?['proposal']);
    final itinerary = asJsonMap(row['itineraryJson']);
    final proposal = proposalFromJson({
      ...itinerary,
      'proposalId': row['id'],
      'status': row['status'],
      'appliedTripId': row['appliedTripId'],
    });
    if (proposal == null) throw const FormatException('proposal');
    return proposal;
  });

  @override
  Future<ApplyResult> apply(
    String proposalId, {
    required String chatId,
    required ApplyAction action,
    required String idempotencyKey,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? selectedItemKeys,
  }) => guardApi(() async {
    String day(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final response = await _dio.post<Map<String, dynamic>>(
      '$_base/proposals/${Uri.encodeComponent(proposalId)}/apply',
      data: {
        'chatId': chatId,
        'action': switch (action) {
          ApplyAction.createTrip => 'CREATE_TRIP',
          ApplyAction.addToLinkedTrip => 'ADD_TO_LINKED_TRIP',
          ApplyAction.replaceLinkedDays => 'REPLACE_LINKED_DAYS',
        },
        'selectedItemKeys': ?selectedItemKeys,
        if (startDate != null && endDate != null)
          'tripDraft': {'startDate': day(startDate), 'endDate': day(endDate)},
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final data = response.data ?? const {};
    return ApplyResult(
      tripId: _text(data['tripId']) ?? '',
      appliedCount: _int(data['appliedCount']),
    );
  });
}
