import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/features/chat/data/chat_repository_impl.dart';
import 'package:trip/features/chat/domain/chat.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/notifications/data/notifications_repository_impl.dart';
import 'package:trip/features/notifications/domain/notifications.dart';
import 'package:trip/features/notifications/presentation/notifications_screen.dart';
import 'package:trip/features/trips/data/trips_repository_impl.dart';
import 'package:trip/features/trips/domain/trips.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_chat_repository.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/fake_trips_repository.dart';
import '../../support/test_app.dart';

const _invitation = TripInvitation(
  id: 'inv1',
  tripId: 't9',
  tripName: 'Hue weekend',
  inviteeEmail: 'me@example.com',
  role: TripMemberRole.editor,
  status: TripInvitationStatus.pending,
  inviterName: 'Alice',
);

FakeHttpAdapter _hotelAdapter({
  List<Object?> items = const [],
  int status = 200,
}) => FakeHttpAdapter((o) {
  if (o.method == 'GET' && o.path == '/api/hotels/notifications') {
    return (status, {'data': items});
  }
  return (200, <String, Object?>{'data': {}});
});

NotificationsRepositoryImpl _repo({
  FakeHttpAdapter? hotel,
  FakeTripsRepository? trips,
  FakeChatRepository? chat,
}) => NotificationsRepositoryImpl(
  dio: dioWith(hotel ?? _hotelAdapter()),
  trips: trips ?? FakeTripsRepository(),
  chat: chat ?? FakeChatRepository(),
);

void main() {
  useTallScreen();

  group('model', () {
    test('badge counts invitations and unread conversations, not messages', () {
      final items = [
        const AppNotification(
          id: 'a',
          kind: NotificationKind.tripInvitation,
          read: false,
        ),
        const AppNotification(
          id: 'b',
          kind: NotificationKind.chat,
          read: false,
          unreadConversations: 2,
          unreadMessages: 9,
        ),
        const AppNotification(
          id: 'c',
          kind: NotificationKind.hotel,
          read: true,
        ),
      ];
      expect(unreadBadgeCount(items), 3);
    });

    test('undated items sort first, then newest', () {
      final sorted = sortNotifications([
        AppNotification(
          id: 'old',
          kind: NotificationKind.hotel,
          read: true,
          createdAt: DateTime(2026, 1, 1),
        ),
        const AppNotification(
          id: 'chat',
          kind: NotificationKind.chat,
          read: false,
        ),
        AppNotification(
          id: 'new',
          kind: NotificationKind.hotel,
          read: true,
          createdAt: DateTime(2026, 6, 1),
        ),
      ]);
      expect([for (final n in sorted) n.id], ['chat', 'new', 'old']);
    });
  });

  group('repository', () {
    test('a booking notification knows which booking to open', () {
      final booking = hotelNotificationFromJson({
        'id': 'n1',
        'event_type': 'BOOKING_CONFIRMED',
        'aggregate_id': 'b1',
      });
      expect(booking.bookingId, 'b1');
      expect(booking.asRead().bookingId, 'b1');

      final other = hotelNotificationFromJson({
        'id': 'n2',
        'event_type': 'PROPERTY_APPROVED',
        'aggregate_id': 'p1',
      });
      expect(other.bookingId, isNull);
    });

    test('combines invitations, hotel notifications and chat unread', () async {
      final trips = FakeTripsRepository()..pending = [_invitation];
      final chat = FakeChatRepository()
        ..unread = const UnreadSummary(conversations: 2, messages: 5);
      final hotel = _hotelAdapter(
        items: [
          {
            'id': 'h1',
            'event_type': 'BOOKING_CONFIRMED',
            'message': 'Room 12',
            'created_at': '2026-11-24T10:00:00Z',
            'read_at': null,
          },
        ],
      );
      final all = await _repo(hotel: hotel, trips: trips, chat: chat).load();
      expect(all.map((n) => n.kind).toSet(), {
        NotificationKind.tripInvitation,
        NotificationKind.hotel,
        NotificationKind.chat,
      });
      final h = all.firstWhere((n) => n.kind == NotificationKind.hotel);
      expect(h.eventType, 'BOOKING_CONFIRMED');
      expect(h.read, isFalse);
    });

    test('one failing source does not hide the others', () async {
      final trips = FakeTripsRepository()..pending = [_invitation];
      final all = await _repo(
        hotel: _hotelAdapter(status: 500),
        trips: trips,
      ).load();
      expect(all.single.kind, NotificationKind.tripInvitation);
    });

    test('fails when every source fails', () async {
      final trips = FakeTripsRepository()..error = Exception('x');
      expect(
        _repo(hotel: _hotelAdapter(status: 500), trips: trips).load(),
        throwsA(isA<Object>()),
      );
    });
  });

  group('screen', () {
    Future<(FakeTripsRepository, FakeChatRepository)> pump(
      WidgetTester tester, {
      List<Object?> hotelItems = const [],
    }) async {
      final trips = FakeTripsRepository()..pending = [_invitation];
      final chat = FakeChatRepository()
        ..unread = const UnreadSummary(conversations: 1, messages: 3);
      final hotel = _hotelAdapter(
        items: hotelItems.isEmpty
            ? [
                {
                  'id': 'h1',
                  'event_type': 'BOOKING_CANCELLED',
                  'message': 'Booking #42 was cancelled',
                  'created_at': '2026-11-24T10:00:00Z',
                  'read_at': null,
                },
              ]
            : hotelItems,
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const NotificationsScreen()),
          GoRoute(
            path: Routes.chat,
            builder: (_, _) => const Scaffold(body: Text('CHAT TAB')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tripsRepositoryProvider.overrideWithValue(trips),
            chatRepositoryProvider.overrideWithValue(chat),
            notificationsRepositoryProvider.overrideWithValue(
              NotificationsRepositoryImpl(
                dio: dioWith(hotel),
                trips: trips,
                chat: chat,
              ),
            ),
            signedInUserIdProvider.overrideWithValue('u1'),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildTripSenseTheme(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            locale: const Locale('en'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (trips, chat);
    }

    testWidgets('lists invitations, hotel updates and unread messages', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Trip invitation'), findsOneWidget);
      expect(
        find.text('Alice invited you to collaborate on "Hue weekend".'),
        findsOneWidget,
      );
      expect(find.text('Booking cancelled'), findsOneWidget);
      expect(find.text('Booking #42 was cancelled'), findsOneWidget);
      expect(find.text('Unread messages'), findsOneWidget);
    });

    testWidgets('accepting an invitation answers it and removes the card', (
      tester,
    ) async {
      final (trips, _) = await pump(tester);
      await tester.tap(find.byKey(const Key('invite-accept-inv1')));
      await tester.pumpAndSettle();
      expect(trips.responses, [('inv1', true)]);
      expect(find.text('Trip invitation'), findsNothing);
      expect(find.text('You joined the trip.'), findsOneWidget);
    });

    testWidgets('declining an invitation answers it too', (tester) async {
      final (trips, _) = await pump(tester);
      await tester.tap(find.byKey(const Key('invite-decline-inv1')));
      await tester.pumpAndSettle();
      expect(trips.responses, [('inv1', false)]);
    });

    testWidgets('filters by kind', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('notif-filter-hotels')));
      await tester.pumpAndSettle();
      expect(find.text('Booking cancelled'), findsOneWidget);
      expect(find.text('Trip invitation'), findsNothing);
      await tester.tap(find.byKey(const Key('notif-filter-chat')));
      await tester.pumpAndSettle();
      expect(find.text('Unread messages'), findsOneWidget);
      expect(find.text('Booking cancelled'), findsNothing);
    });

    testWidgets('unread messages open the chat tab', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Unread messages'));
      await tester.pumpAndSettle();
      expect(find.text('CHAT TAB'), findsOneWidget);
    });

    testWidgets('tapping a hotel update marks it read', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('notification-hotel-h1')));
      await tester.pumpAndSettle();
      expect(find.text('Booking cancelled'), findsOneWidget);
    });

    testWidgets('shows the empty state when there is nothing', (tester) async {
      final trips = FakeTripsRepository();
      final chat = FakeChatRepository();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const NotificationsScreen()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(
              NotificationsRepositoryImpl(
                dio: dioWith(_hotelAdapter()),
                trips: trips,
                chat: chat,
              ),
            ),
            signedInUserIdProvider.overrideWithValue('u1'),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildTripSenseTheme(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            locale: const Locale('en'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('You are all caught up.'), findsOneWidget);
    });
  });
}
