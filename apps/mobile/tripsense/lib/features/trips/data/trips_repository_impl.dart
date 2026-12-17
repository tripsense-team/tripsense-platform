import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/gateway_client.dart';
import '../../places/data/place_json.dart';
import '../domain/trips.dart';
import '../domain/trips_repository.dart';

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => TripsRepositoryImpl(ref.watch(gatewayClientProvider)),
);

const _base = '/api/trips';

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int? _int(Object? value) => value is num ? value.toInt() : null;

String _id(String value) => Uri.encodeComponent(value);

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

Trip tripFromJson(Map<String, dynamic> json) => Trip(
  id: _text(json['id']) ?? '',
  name: _text(json['name']) ?? '',
  destinationName: _text(json['destinationName']) ?? '',
  startDate: _text(json['startDate']) ?? '',
  endDate: _text(json['endDate']) ?? '',
  status: parseTripStatus(json['status']),
  displayStatus: parseDisplayStatus(json['displayStatus']),
  ownerId: _text(json['ownerId']) ?? '',
  travelerCount: _int(json['travelerCount']),
  budgetAmount: json['budgetAmount'] is num
      ? json['budgetAmount'] as num
      : null,
  budgetCurrency: _text(json['budgetCurrency']),
  notes: _text(json['notes']),
  coverImageUrl: _text(json['coverImageUrl']),
  revision: _int(json['aggregateRevision']) ?? _int(json['version']) ?? 0,
);

ItineraryItem itemFromJson(Map<String, dynamic> json) => ItineraryItem(
  id: _text(json['id']) ?? '',
  dayId: _text(json['dayId']) ?? '',
  title: _text(json['title']) ?? '',
  type: parseItemType(json['type']),
  status: parseItemStatus(json['status']),
  startTime: _text(json['startTime']),
  endTime: _text(json['endTime']),
  notes: _text(json['notes']),
  placeRef: _text(json['placeRef']) ?? _text(json['placeId']),
  placeName: _text(json['placeNameSnapshot']),
  placeAddress: _text(json['placeAddressSnapshot']),
  lat: (json['latSnapshot'] as num?)?.toDouble(),
  lng: (json['lngSnapshot'] as num?)?.toDouble(),
  version: _int(json['version']) ?? 0,
);

TripMember _member(Map<String, dynamic> json) => TripMember(
  id: _text(json['id']) ?? '',
  userId: _text(json['userId']) ?? '',
  role: parseMemberRole(json['role']),
  email: _text(json['email']),
  displayName: _text(json['displayName']),
  avatarUrl: _text(json['avatarUrl']),
);

TripInvitation _invitation(Map<String, dynamic> json) => TripInvitation(
  id: _text(json['id']) ?? '',
  tripId: _text(json['tripId']) ?? '',
  tripName: _text(json['tripName']) ?? '',
  inviteeEmail: _text(json['inviteeEmail']) ?? '',
  role: parseMemberRole(json['role']),
  status: parseInvitationStatus(json['status']),
  inviterName: _text(json['inviterName']),
  token: _text(json['invitationToken']),
  message: _text(json['message']),
);

class TripsRepositoryImpl implements TripsRepository {
  TripsRepositoryImpl(this._dio);

  final Dio _dio;

  Object? _data(Response<Map<String, dynamic>> response) =>
      response.data?['data'];

  Map<String, dynamic> _map(Response<Map<String, dynamic>> response) =>
      jsonMap(_data(response)) ?? const {};

  @override
  Future<TripPage> list({int page = 0, int size = 20, String? status}) =>
      guardApi(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          _base,
          queryParameters: {'page': page, 'size': size, 'status': ?status},
        );
        final data = _map(response);
        return TripPage(
          items: [for (final t in jsonList(data['content'])) tripFromJson(t)],
          page: _int(data['page']) ?? _int(data['number']) ?? page,
          totalPages: _int(data['totalPages']) ?? 1,
          total: _int(data['totalElements']),
        );
      });

  @override
  Future<Trip> get(String tripId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/${_id(tripId)}',
    );
    return tripFromJson(_map(response));
  });

  @override
  Future<Trip> create(NewTrip trip) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      _base,
      data: {
        'name': trip.name.trim(),
        'destinationName': trip.destinationName.trim(),
        'startDate': trip.startDate,
        'endDate': trip.endDate,
        'travelerCount': ?trip.travelerCount,
        'budgetAmount': ?trip.budgetAmount,
        'notes': ?_text(trip.notes),
      },
    );
    return tripFromJson(_map(response));
  });

  @override
  Future<Trip> update(String tripId, {String? name, TripStatus? status}) =>
      guardApi(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          '$_base/${_id(tripId)}',
          data: {
            if (name != null) 'name': name.trim(),
            if (status != null) 'status': wireName(status),
          },
        );
        return tripFromJson(_map(response));
      });

  @override
  Future<Trip> updateDetails(String tripId, NewTrip details) =>
      guardApi(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          '$_base/${_id(tripId)}',
          data: {
            'name': details.name.trim(),
            'destinationName': details.destinationName.trim(),
            'startDate': details.startDate,
            'endDate': details.endDate,
            'travelerCount': ?details.travelerCount,
            'budgetAmount': ?details.budgetAmount,
            // An empty string clears the notes; null would keep them.
            'notes': details.notes?.trim() ?? '',
          },
        );
        return tripFromJson(_map(response));
      });

  @override
  Future<void> delete(String tripId) => guardApi(() async {
    await _dio.delete<Object?>('$_base/${_id(tripId)}');
  });

  @override
  Future<Itinerary> itinerary(String tripId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/itinerary',
    );
    final data = _map(response);
    final capabilities = jsonMap(data['capabilities']);
    return Itinerary(
      tripId: _text(data['tripId']) ?? tripId,
      revision: _int(data['revision']) ?? 0,
      canEdit: capabilities?['canEdit'] == true,
      canManageMembers: capabilities?['canManageMembers'] == true,
      days: [
        for (final day in jsonList(data['days']))
          ItineraryDay(
            id: _text(day['id']) ?? '',
            date: _text(day['date']) ?? '',
            dayNumber: _int(day['dayNumber']) ?? 0,
            version: _int(day['version']) ?? 0,
            items: [
              for (final item in jsonList(day['items'])) itemFromJson(item),
            ],
          ),
      ],
    );
  });

  /// The server accepts a UUID as `placeId` and anything else as `placeRef`.
  Map<String, Object?> _placeFields(String? ref) {
    final value = _text(ref);
    if (value == null) return const {};
    return {if (_uuid.hasMatch(value)) 'placeId': value, 'placeRef': value};
  }

  @override
  Future<ItineraryItem> addItem(
    String tripId,
    String dayId,
    NewItineraryItem item, {
    int? expectedTripRevision,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/itinerary/days/${_id(dayId)}/items',
      data: {
        'type': wireName(item.type),
        'title': item.title.trim(),
        'startTime': ?item.startTime,
        'endTime': ?item.endTime,
        'notes': ?_text(item.notes),
        ..._placeFields(item.placeRef),
        'expectedTripRevision': ?expectedTripRevision,
      },
    );
    return itemFromJson(_map(response));
  });

  @override
  Future<ItineraryItem> setItemStatus(
    String tripId,
    ItineraryItem item,
    ItineraryItemStatus status,
  ) => guardApi(() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/itinerary/items/${_id(item.id)}',
      data: {'status': wireName(status), 'version': item.version},
    );
    return itemFromJson(_map(response));
  });

  @override
  Future<ItineraryItem> updateItem(
    String tripId,
    ItineraryItem item,
    NewItineraryItem changes,
  ) => guardApi(() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/itinerary/items/${_id(item.id)}',
      data: {
        'type': wireName(changes.type),
        'title': changes.title.trim(),
        'startTime': ?changes.startTime,
        'endTime': ?changes.endTime,
        'clearTimes': changes.startTime == null && changes.endTime == null,
        'notes': changes.notes?.trim() ?? '',
        'version': item.version,
      },
    );
    return itemFromJson(_map(response));
  });

  @override
  Future<void> deleteItem(String tripId, ItineraryItem item, {int? revision}) =>
      guardApi(() async {
        await _dio.delete<Object?>(
          '$_base/${_id(tripId)}/itinerary/items/${_id(item.id)}',
          queryParameters: {
            'expectedTripRevision': ?revision,
            'expectedItemVersion': item.version,
          },
        );
      });

  @override
  Future<TripCollaboration> collaboration(String tripId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/collaboration',
    );
    final data = _map(response);
    final role = data['currentUserRole'];
    return TripCollaboration(
      members: [for (final m in jsonList(data['members'])) _member(m)],
      pendingInvitations: [
        for (final i in jsonList(data['pendingInvitations'])) _invitation(i),
      ],
      currentUserRole: role == 'NON_MEMBER' ? null : parseMemberRole(role),
    );
  });

  @override
  Future<TripInvitation> invite(
    String tripId, {
    required String email,
    required TripMemberRole role,
    String? message,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/invitations',
      data: {
        'email': email.trim(),
        'role': wireName(role),
        'message': ?_text(message),
      },
    );
    return _invitation(_map(response));
  });

  @override
  Future<void> changeRole(
    String tripId,
    String memberId,
    TripMemberRole role,
  ) => guardApi(() async {
    await _dio.patch<Object?>(
      '$_base/${_id(tripId)}/members/${_id(memberId)}',
      data: {'role': wireName(role)},
    );
  });

  @override
  Future<void> removeMember(String tripId, String memberId) =>
      guardApi(() async {
        await _dio.delete<Object?>(
          '$_base/${_id(tripId)}/members/${_id(memberId)}',
        );
      });

  @override
  Future<void> leave(String tripId) => guardApi(() async {
    await _dio.post<Object?>('$_base/${_id(tripId)}/leave');
  });

  @override
  Future<List<TripInvitation>> pendingInvitations() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/invitations/pending',
    );
    return [for (final i in jsonList(_data(response))) _invitation(i)];
  });

  @override
  Future<TripInvitationPreview> previewInvitation(String token) =>
      guardApi(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '$_base/invitations/token/${_id(token)}',
        );
        final data = _map(response);
        return TripInvitationPreview(
          tripName: _text(data['tripName']) ?? '',
          inviteeEmail: _text(data['inviteeEmail']) ?? '',
          role: parseMemberRole(data['role']),
          status: parseInvitationStatus(data['status']),
        );
      });

  @override
  Future<void> respondInvitation(String invitationId, {required bool accept}) =>
      guardApi(() async {
        await _dio.post<Object?>(
          '$_base/invitations/${_id(invitationId)}/'
          '${accept ? 'accept' : 'decline'}',
        );
      });

  @override
  Future<void> respondInvitationByToken(
    String token, {
    required bool accept,
  }) => guardApi(() async {
    await _dio.post<Object?>(
      '$_base/invitations/token/${_id(token)}/${accept ? 'accept' : 'decline'}',
    );
  });

  @override
  Future<ItineraryDay> reorderItems(
    String tripId,
    ItineraryDay day,
    List<String> orderedItemIds, {
    int? expectedTripRevision,
  }) => guardApi(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/itinerary/days/${_id(day.id)}/items/reorder',
      data: {
        'orderedItemIds': orderedItemIds,
        'version': day.version,
        'expectedTripRevision': ?expectedTripRevision,
        'preserveTimes': true,
      },
    );
    final data = _map(response);
    return ItineraryDay(
      id: _text(data['id']) ?? day.id,
      date: _text(data['date']) ?? day.date,
      dayNumber: _int(data['dayNumber']) ?? day.dayNumber,
      version: _int(data['version']) ?? day.version,
      items: [for (final item in jsonList(data['items'])) itemFromJson(item)],
    );
  });

  @override
  Future<List<TripPlace>> places(String tripId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/${_id(tripId)}/places',
      queryParameters: const {'size': 100},
    );
    return [
      for (final place in jsonList(_map(response)['content']))
        TripPlace(
          placeRef: _text(place['placeRef']) ?? '',
          name: _text(place['placeNameSnapshot']) ?? '',
          address: _text(place['placeAddressSnapshot']),
          lat: (place['latSnapshot'] as num?)?.toDouble(),
          lng: (place['lngSnapshot'] as num?)?.toDouble(),
        ),
    ];
  });

  @override
  Future<void> addPlace(String tripId, String placeRef) => guardApi(() async {
    await _dio.put<Object?>('$_base/${_id(tripId)}/places/${_id(placeRef)}');
  });

  @override
  Future<void> removePlace(String tripId, String placeRef) =>
      guardApi(() async {
        await _dio.delete<Object?>(
          '$_base/${_id(tripId)}/places/${_id(placeRef)}',
        );
      });

  @override
  Future<Map<String, List<String>>> placeMemberships(List<String> placeRefs) =>
      guardApi(() async {
        if (placeRefs.isEmpty) return const {};
        final response = await _dio.post<Map<String, dynamic>>(
          '$_base/place-memberships:batch',
          data: {'placeRefs': placeRefs},
        );
        return {
          for (final item in jsonList(_map(response)['items']))
            ?_text(item['placeRef']): [
              for (final id in (item['tripIds'] as List?) ?? const [])
                if (id is String) id,
            ],
        };
      });

  @override
  Stream<TripChange> watchChanges(
    String tripId, {
    int afterRevision = 0,
  }) async* {
    final Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        '$_base/${_id(tripId)}/collaboration/events',
        queryParameters: {'afterRevision': afterRevision},
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: Duration.zero,
          headers: const {'Accept': 'text/event-stream'},
        ),
      );
    } on DioException catch (error) {
      throw normalizeDioFailure(error);
    }
    yield* parseTripChanges(response.data!.stream);
  }
}

/// Parses an SSE byte stream into [TripChange]s (ignores heartbeats and
/// the `trip.connected` greeting).
Stream<TripChange> parseTripChanges(Stream<List<int>> bytes) async* {
  String? event;
  var data = StringBuffer();
  await for (final line
      in bytes
          // A dropped connection ends the stream and the caller reconnects.
          // As an error it would surface unhandled once the screen is closed.
          .handleError((Object _) {})
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (event == 'trip-change' && data.isNotEmpty) {
        final change = _tryParseChange(data.toString());
        if (change != null) yield change;
      }
      event = null;
      data = StringBuffer();
    } else if (line.startsWith('event:')) {
      event = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      if (data.isNotEmpty) data.write('\n');
      data.write(line.substring(5).trimLeft());
    }
  }
}

TripChange? _tryParseChange(String raw) {
  try {
    final json = jsonMap(jsonDecode(raw));
    if (json == null) return null;
    final revision = _int(json['revision']);
    if (revision == null) return null;
    return TripChange(
      revision: revision,
      type: _text(json['type']) ?? '',
      actorUserId: _text(json['actorUserId']),
    );
  } on Object {
    return null;
  }
}
