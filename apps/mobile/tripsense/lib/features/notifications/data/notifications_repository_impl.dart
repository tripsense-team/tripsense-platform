import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/gateway_client.dart';
import '../../chat/data/chat_repository_impl.dart';
import '../../chat/domain/chat_repository.dart';
import '../../trips/data/trips_repository_impl.dart';
import '../../trips/domain/trips_repository.dart';
import '../domain/notifications.dart';
import '../domain/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepositoryImpl(
    dio: ref.watch(gatewayClientProvider),
    trips: ref.watch(tripsRepositoryProvider),
    chat: ref.watch(chatRepositoryProvider),
  ),
);

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Reads a field that the server may spell snake_case or camelCase.
Object? _field(Map<String, dynamic> json, String camel, String snake) =>
    json[camel] ?? json[snake];

AppNotification hotelNotificationFromJson(Map<String, dynamic> json) {
  final id = _text(json['id']) ?? '';
  final eventType = _text(_field(json, 'eventType', 'event_type'));
  return AppNotification(
    id: 'hotel-$id',
    kind: NotificationKind.hotel,
    read: _field(json, 'readAt', 'read_at') != null,
    createdAt: DateTime.tryParse(
      '${_field(json, 'createdAt', 'created_at') ?? ''}',
    )?.toLocal(),
    message: _text(json['message']),
    eventType: eventType,
    bookingId: (eventType ?? '').contains('BOOKING')
        ? _text(_field(json, 'aggregateId', 'aggregate_id'))
        : null,
  );
}

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    required this._dio,
    required this._trips,
    required this._chat,
  });

  final Dio _dio;
  final TripsRepository _trips;
  final ChatRepository _chat;

  Future<List<AppNotification>> _invitations() async {
    final pending = await _trips.pendingInvitations();
    return [
      for (final inv in pending)
        AppNotification(
          id: 'trip-inv-${inv.id}',
          kind: NotificationKind.tripInvitation,
          read: false,
          tripId: inv.tripId,
          tripName: inv.tripName,
          inviterName: inv.inviterName,
          invitationId: inv.id,
          message: inv.message,
        ),
    ];
  }

  Future<List<AppNotification>> _hotel() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/hotels/notifications',
      );
      return [
        for (final item in asJsonList(response.data?['data']))
          hotelNotificationFromJson(item),
      ];
    } on DioException catch (error) {
      throw normalizeDioFailure(error);
    }
  }

  Future<List<AppNotification>> _chatSummary() async {
    final summary = await _chat.unreadSummary();
    if (summary.conversations <= 0) return const [];
    return [
      AppNotification(
        id: 'chat-summary',
        kind: NotificationKind.chat,
        read: false,
        unreadConversations: summary.conversations,
        unreadMessages: summary.messages,
      ),
    ];
  }

  /// One source failing must not hide the others; fail only when all fail.
  @override
  Future<List<AppNotification>> load() async {
    final results = await Future.wait([
      _settle(_invitations),
      _settle(_hotel),
      _settle(_chatSummary),
    ]);
    final failures = [
      for (final r in results)
        if (r.failure != null) r.failure!,
    ];
    if (failures.length == results.length) throw failures.first;
    return sortNotifications([for (final r in results) ...r.items]);
  }

  Future<({List<AppNotification> items, AppFailure? failure})> _settle(
    Future<List<AppNotification>> Function() source,
  ) async {
    try {
      return (items: await source(), failure: null);
    } on AppFailure catch (failure) {
      return (items: const <AppNotification>[], failure: failure);
    }
  }

  @override
  Future<void> markHotelRead(String notificationId) => guardApi(() async {
    await _dio.post<Object?>(
      '/api/hotels/notifications/${Uri.encodeComponent(notificationId)}/read',
    );
  });

  @override
  Future<void> markAllHotelRead() => guardApi(() async {
    await _dio.post<Object?>('/api/hotels/notifications/read-all');
  });
}
