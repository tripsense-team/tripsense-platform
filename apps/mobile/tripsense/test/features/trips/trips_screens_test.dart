import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/trips/data/trips_repository_impl.dart';
import 'package:trip/features/trips/domain/trips.dart';
import 'package:trip/features/trips/presentation/create_trip_screen.dart';
import 'package:trip/features/trips/presentation/join_trip_screen.dart';
import 'package:trip/features/trips/presentation/trip_detail_screen.dart';
import 'package:trip/features/trips/presentation/trips_screen.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_trips_repository.dart';
import '../../support/test_app.dart';

const _serverFailure = AppFailure(type: AppFailureType.server);

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeTripsRepository repo, {
  required String initial,
}) async {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: Routes.trips,
        builder: (_, _) => const Scaffold(body: TripsScreen()),
      ),
      GoRoute(
        path: Routes.tripNew,
        builder: (_, _) => const CreateTripScreen(),
      ),
      GoRoute(
        path: Routes.tripJoin,
        builder: (_, state) =>
            JoinTripScreen(token: state.uri.queryParameters['token'] ?? ''),
      ),
      GoRoute(
        path: Routes.tripPattern,
        builder: (_, state) =>
            TripDetailScreen(tripId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tripsRepositoryProvider.overrideWithValue(repo),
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
  return router;
}

void main() {
  useTallScreen();

  group('Trips tab', () {
    testWidgets('lists trips with status and dates', (tester) async {
      await _pump(tester, FakeTripsRepository(), initial: Routes.trips);
      expect(find.text('Your trips'), findsOneWidget);
      expect(find.text('Da Nang escape'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.textContaining('Dec 24'), findsOneWidget);
      expect(find.text('Da Nang, 3 days'), findsOneWidget);
    });

    testWidgets('shows an empty state with a create button', (tester) async {
      final repo = FakeTripsRepository()..trips = [];
      await _pump(tester, repo, initial: Routes.trips);
      expect(find.textContaining('No trips yet'), findsOneWidget);
      expect(find.byKey(const Key('create-trip')), findsOneWidget);
    });

    testWidgets('shows an error with retry', (tester) async {
      final repo = FakeTripsRepository()..error = _serverFailure;
      await _pump(tester, repo, initial: Routes.trips);
      expect(find.text('Try again'), findsOneWidget);

      repo.error = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Da Nang escape'), findsOneWidget);
    });

    testWidgets('accepts a pending invitation from the banner', (tester) async {
      final repo = FakeTripsRepository()
        ..pending = [
          const TripInvitation(
            id: 'inv1',
            tripId: 't9',
            tripName: 'Hue weekend',
            inviteeEmail: 'me@example.com',
            role: TripMemberRole.editor,
            status: TripInvitationStatus.pending,
          ),
        ];
      await _pump(tester, repo, initial: Routes.trips);
      expect(find.text('1 trip invitation'), findsOneWidget);
      expect(find.textContaining('Hue weekend'), findsOneWidget);

      await tester.tap(find.byKey(const Key('accept-inv1')));
      await tester.pumpAndSettle();
      expect(repo.responses, [('inv1', true)]);
      expect(find.byKey(const Key('invitations-banner')), findsNothing);
    });

    testWidgets('the create button opens the form', (tester) async {
      await _pump(tester, FakeTripsRepository(), initial: Routes.trips);
      await tester.tap(find.byKey(const Key('create-trip')));
      await tester.pumpAndSettle();
      expect(find.text('New trip'), findsOneWidget);
    });
  });

  group('Create trip', () {
    testWidgets('requires a name, a destination and dates', (tester) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: Routes.tripNew);
      await tester.tap(find.byKey(const Key('trip-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a trip name'), findsOneWidget);
      expect(find.text('Enter a destination'), findsOneWidget);
      expect(find.text('Pick a start and an end date'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('creates the trip and opens its detail', (tester) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: Routes.tripNew);
      await tester.enterText(find.byKey(const Key('trip-name')), 'Hue trip');
      await tester.enterText(find.byKey(const Key('trip-destination')), 'Hue');
      await tester.pump();

      // Pick start (today) and end (same day) through the date dialogs.
      await tester.tap(find.byKey(const Key('trip-start')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-end')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('trip-submit')));
      await tester.pumpAndSettle();

      expect(repo.created.single.name, 'Hue trip');
      expect(repo.created.single.destinationName, 'Hue');
      expect(repo.created.single.startDate, repo.created.single.endDate);
      // Landed on the detail screen of the new trip.
      expect(find.text('Itinerary'), findsOneWidget);
    });

    testWidgets('shows a safe message when creation fails', (tester) async {
      final repo = FakeTripsRepository()..error = _serverFailure;
      await _pump(tester, repo, initial: Routes.tripNew);
      await tester.enterText(find.byKey(const Key('trip-name')), 'Hue trip');
      await tester.enterText(find.byKey(const Key('trip-destination')), 'Hue');
      await tester.pump();
      await tester.tap(find.byKey(const Key('trip-start')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-end')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-submit')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(const Key('trip-submit')), findsOneWidget);
    });
  });

  group('Trip detail', () {
    testWidgets('shows the itinerary grouped by day', (tester) async {
      await _pump(tester, FakeTripsRepository(), initial: '/trips/t1');
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Dec 24, 2026'), findsOneWidget);
      expect(find.text('My Khe beach'), findsOneWidget);
      expect(find.text('08:30'), findsOneWidget);
      expect(find.text('Nothing planned for this day.'), findsOneWidget);
    });

    testWidgets('viewers get no edit controls', (tester) async {
      final repo = FakeTripsRepository()
        ..itineraryData = Itinerary(
          tripId: 't1',
          days: FakeTripsRepository().itineraryData.days,
        );
      await _pump(tester, repo, initial: '/trips/t1');
      expect(find.byKey(const Key('add-item-d1')), findsNothing);
      expect(find.byKey(const Key('item-menu-i1')), findsNothing);
      expect(find.textContaining('view this trip'), findsOneWidget);
    });

    testWidgets('adds an item to a day', (tester) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: '/trips/t1');
      await tester.tap(find.byKey(const Key('add-item-d2')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item-submit')));
      await tester.pumpAndSettle();
      expect(repo.addedItems, isEmpty, reason: 'title is required');

      await tester.tap(find.byKey(const Key('item-type-meal')));
      await tester.enterText(find.byKey(const Key('item-title')), 'Lunch');
      await tester.pump();
      await tester.tap(find.byKey(const Key('item-submit')));
      await tester.pumpAndSettle();

      expect(repo.addedItems.single.$1, 'd2');
      expect(repo.addedItems.single.$2.title, 'Lunch');
      expect(repo.addedItems.single.$2.type, ItineraryItemType.meal);
    });

    testWidgets('edits an item from its menu', (tester) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: '/trips/t1');

      await tester.tap(find.byKey(const Key('item-menu-i1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit item').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('item-title')), 'Renamed');
      await tester.pump();
      await tester.tap(find.byKey(const Key('item-submit')));
      await tester.pumpAndSettle();

      expect(repo.itemUpdates.single.$1, 'i1');
      expect(repo.itemUpdates.single.$2.title, 'Renamed');
      expect(repo.addedItems, isEmpty);
    });

    testWidgets('edits the trip from the menu with its values filled in', (
      tester,
    ) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: '/trips/t1');

      await tester.tap(find.byKey(const Key('trip-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit trip').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('trip-name')), 'New name');
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('trip-submit')));
      await tester.tap(find.byKey(const Key('trip-submit')));
      await tester.pumpAndSettle();

      expect(repo.detailUpdates.single.name, 'New name');
      expect(repo.detailUpdates.single.destinationName, isNotEmpty);
    });

    testWidgets('marks an item done and deletes it after confirming', (
      tester,
    ) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: '/trips/t1');

      await tester.tap(find.byKey(const Key('item-menu-i1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as done'));
      await tester.pumpAndSettle();
      expect(repo.statusChanges, [('i1', ItineraryItemStatus.done)]);

      await tester.tap(find.byKey(const Key('item-menu-i1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from itinerary').last);
      await tester.pumpAndSettle();
      expect(repo.deletedItems, isEmpty, reason: 'needs confirmation');
      await tester.tap(find.byKey(const Key('confirm-action')));
      await tester.pumpAndSettle();
      expect(repo.deletedItems, ['i1']);
    });

    testWidgets('shows an error with retry', (tester) async {
      final repo = FakeTripsRepository()..error = _serverFailure;
      await _pump(tester, repo, initial: '/trips/t1');
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('owner can invite and change roles', (tester) async {
      final repo = FakeTripsRepository();
      await _pump(tester, repo, initial: '/trips/t1');
      await tester.tap(find.byKey(const Key('shortcut-members')));
      await tester.pumpAndSettle();

      expect(find.text('Owner'), findsWidgets);
      expect(find.text('friend@example.com'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('invite-email')),
        'new@example.com',
      );
      await tester.tap(find.byKey(const Key('invite-role-viewer')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('invite-submit')));
      await tester.pumpAndSettle();
      expect(repo.invited, [('new@example.com', TripMemberRole.viewer)]);

      await tester.tap(find.byKey(const Key('member-menu-m2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from trip'));
      await tester.pumpAndSettle();
      expect(repo.removedMembers, isEmpty, reason: 'asks first');
      await tester.tap(find.text('Remove from trip').last);
      await tester.pumpAndSettle();
      expect(repo.removedMembers, ['m2']);
    });
  });

  group('Join trip', () {
    testWidgets('previews and accepts an invitation link', (tester) async {
      final repo = FakeTripsRepository();
      final router = await _pump(
        tester,
        repo,
        initial: '${Routes.tripJoin}?token=abc',
      );
      expect(router, isNotNull);
      expect(find.text('Hue weekend'), findsOneWidget);
      await tester.tap(find.byKey(const Key('join-accept')));
      await tester.pumpAndSettle();
      expect(repo.tokenResponses, [('abc', true)]);
    });

    testWidgets('a missing token shows the invalid message', (tester) async {
      await _pump(tester, FakeTripsRepository(), initial: Routes.tripJoin);
      expect(find.textContaining('invalid or has expired'), findsOneWidget);
    });
  });
}
