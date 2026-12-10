import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/live_location/data/address_search_repository_impl.dart';
import 'package:trip/features/live_location/data/live_location_repository_impl.dart';
import 'package:trip/features/live_location/data/position_source.dart';
import 'package:trip/features/live_location/domain/live_location.dart';
import 'package:trip/features/live_location/presentation/live_location_screen.dart';
import 'package:trip/features/live_location/presentation/live_map.dart';
import 'package:trip/features/places/data/places_repository_impl.dart';
import 'package:trip/features/places/domain/place.dart';
import 'package:trip/features/trips/data/trips_repository_impl.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_live_location.dart';
import '../../support/fake_places_repository.dart';
import '../../support/fake_trips_repository.dart';
import '../../support/test_app.dart';

/// Stand-in for MapLibre: shows what it was given and lets tests pick a point.
Widget _fakeMap(BuildContext context, LiveMapData data) => Column(
  key: const Key('fake-live-map'),
  children: [
    Text('members:${data.members.map((m) => m.name).join(',')}'),
    Text('pick:${data.pickMode} flag:${data.meetup?.id ?? '-'}'),
    Text('lines:${data.routeLines.length}'),
    Text('places:${data.places.map((p) => p.itemId).join(',')}'),
    for (final p in data.places)
      TextButton(
        key: Key('map-place-${p.itemId}'),
        onPressed: () => data.onSelectPlace!(p.itemId),
        child: Text('open ${p.itemId}'),
      ),
    TextButton(
      key: const Key('map-pick'),
      onPressed: () => data.onPick(const GeoPoint(16.07, 108.22)),
      child: const Text('pick'),
    ),
    for (final m in data.members)
      TextButton(
        key: Key('map-member-${m.userId}'),
        onPressed: () => data.onSelectMember(m.userId),
        child: Text('select ${m.userId}'),
      ),
  ],
);

void main() {
  useTallScreen();

  late FakeLiveLocationRepository repo;
  late FakePositionSource positions;
  late FakeAddressSearchRepository addresses;
  late FakePlacesRepository places;
  late FakeTripsRepository trips;

  setUp(() {
    places = FakePlacesRepository()
      ..searchResult = [
        samplePlace('s1', location: const GeoPoint(16.06, 108.22)),
      ];
    trips = FakeTripsRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    LiveSnapshot? snapshot,
    LiveRoutes? routes,
  }) async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeLiveLocationRepository(snapshot);
    if (routes != null) repo.routesData = routes;
    positions = FakePositionSource();
    addresses = FakeAddressSearchRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveLocationRepositoryProvider.overrideWithValue(repo),
          addressSearchRepositoryProvider.overrideWithValue(addresses),
          positionSourceProvider.overrideWithValue(positions),
          tripsRepositoryProvider.overrideWithValue(trips),
          placesRepositoryProvider.overrideWithValue(places),
          signedInUserIdProvider.overrideWithValue('u1'),
          liveMapBuilderProvider.overrideWithValue(_fakeMap),
        ],
        child: MaterialApp(
          theme: buildTripSenseTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          locale: const Locale('en'),
          home: const LiveLocationScreen(tripId: 't1', tripName: 'Da Nang'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('shows the itinerary places of the chosen day only', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('places:${sampleItem.id}'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-day-d2')));
    await tester.pumpAndSettle();
    expect(find.text('places:'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-day-d1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('map-place-${sampleItem.id}')));
    await tester.pump();
    expect(find.byKey(const Key('live-pin-card')), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-day-hidden')));
    await tester.pumpAndSettle();
    expect(find.text('places:'), findsOneWidget);
    expect(find.byKey(const Key('live-pin-card')), findsNothing);
  });

  testWidgets('counts places it cannot position instead of guessing', (
    tester,
  ) async {
    places.searchResult = [
      samplePlace('far', location: const GeoPoint(21.03, 105.85)),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('places:'), findsOneWidget);
    expect(find.byKey(const Key('live-unplaced')), findsOneWidget);
  });

  testWidgets('says nobody is sharing and offers to share', (tester) async {
    await pump(tester);
    expect(find.text('Group location · Da Nang'), findsOneWidget);
    expect(find.byKey(const Key('live-empty')), findsOneWidget);
    expect(find.byKey(const Key('live-share')), findsOneWidget);
    expect(find.byKey(const Key('live-sharing-bar')), findsNothing);
  });

  testWidgets('shows what sharing means before it starts', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('live-share')));
    await tester.pump();

    expect(find.byKey(const Key('live-consent')), findsOneWidget);
    expect(find.textContaining('Only members of this trip'), findsOneWidget);
    expect(find.textContaining('not saved'), findsOneWidget);
    expect(find.textContaining('map provider'), findsOneWidget);
    expect(repo.started, isEmpty);
  });

  testWidgets('starts sharing for the chosen time and shows the bar', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('live-share')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-duration-15')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-consent-start')));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(repo.started, [15]);
    expect(find.byKey(const Key('live-sharing-bar')), findsOneWidget);
    expect(find.byKey(const Key('live-consent')), findsNothing);
    expect(positions.watchCalls, 1);
  });

  testWidgets('stopping sharing removes the bar', (tester) async {
    await pump(
      tester,
      snapshot: liveSnapshot(sharing: true, members: [liveMember('u1')]),
    );
    expect(find.byKey(const Key('live-sharing-bar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('live-stop')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(repo.stops, 1);
    expect(find.byKey(const Key('live-sharing-bar')), findsNothing);
  });

  testWidgets('refused location access explains itself and starts nothing', (
    tester,
  ) async {
    await pump(tester);
    positions.access = LocationAccess.deniedForever;
    await tester.tap(find.byKey(const Key('live-share')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-consent-start')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('live-notice')), findsOneWidget);
    expect(find.textContaining('blocked'), findsOneWidget);
    expect(repo.started, isEmpty);
    expect(find.byKey(const Key('live-sharing-bar')), findsNothing);
  });

  testWidgets('lists members with distance, time and an estimate marker', (
    tester,
  ) async {
    final snapshot = liveSnapshot(
      members: [
        liveMember('u1'),
        liveMember('u2', lat: 16.0678, lng: 108.2247, speed: 1.4),
        liveMember('u3', lat: 16.0, lng: 108.0, stale: true),
      ],
      sharing: true,
      meetup: liveMeetup(by: 'u2', label: 'Cho Han'),
      travel: LiveTravel(
        mode: TravelMode.moto,
        computedAt: t0,
        members: const [
          TravelMemberInfo(
            userId: 'u1',
            distanceM: 1500,
            durationS: 204.9,
            isRoute: true,
          ),
        ],
      ),
    );
    await pump(tester, snapshot: snapshot);

    expect(find.byKey(const Key('live-member-u1')), findsOneWidget);
    expect(find.text('You'), findsWidgets);
    expect(find.text('Owner'), findsNothing); // you are shown as "You"
    expect(find.text('1.5 km'), findsOneWidget);
    expect(find.text('3 min'), findsOneWidget);
    expect(find.text('Arrived'), findsOneWidget);
    expect(find.textContaining('Signal lost'), findsOneWidget);
    expect(find.textContaining('estimate'), findsWidgets);
    expect(find.textContaining('members:'), findsOneWidget);
  });

  testWidgets(
    'planting a flag needs a point on the map, then sends it with mode and name',
    (tester) async {
      await pump(
        tester,
        snapshot: liveSnapshot(members: [liveMember('u1')], sharing: true),
      );
      await tester.tap(find.byKey(const Key('live-plant-flag')));
      await tester.pump();
      expect(find.textContaining('pick:true'), findsOneWidget);

      var send = tester.widget<FilledButton>(
        find.byKey(const Key('live-send-flag')),
      );
      expect(send.onPressed, isNull);

      await tester.tap(find.byKey(const Key('map-pick')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('live-mode-walk')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('live-flag-label')),
        'Cho Han',
      );
      send = tester.widget<FilledButton>(
        find.byKey(const Key('live-send-flag')),
      );
      expect(send.onPressed, isNotNull);
      expect(find.text('Send to 1 members'), findsOneWidget);

      await tester.tap(find.byKey(const Key('live-send-flag')));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(repo.planted.single.lat, 16.07);
      expect(repo.planted.single.mode, TravelMode.walk);
      expect(repo.planted.single.label, 'Cho Han');
      expect(find.byKey(const Key('live-flag-card')), findsOneWidget);
      expect(find.byKey(const Key('live-flag-form')), findsNothing);
    },
  );

  testWidgets('your own location can be used as the flag point', (
    tester,
  ) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        members: [liveMember('u1', lat: 16.1, lng: 108.3)],
        sharing: true,
      ),
    );
    await tester.tap(find.byKey(const Key('live-plant-flag')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-use-my-location')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-send-flag')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(repo.planted.single.lat, 16.1);
    expect(repo.planted.single.lng, 108.3);
  });

  testWidgets('the flag card can remove the flag', (tester) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        meetup: liveMeetup(by: 'u2', label: 'Gate'),
      ),
    );
    expect(find.text('Gate'), findsWidgets);
    expect(find.textContaining('Planted by'), findsOneWidget);
    await tester.tap(find.byKey(const Key('live-remove-flag')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(repo.cleared, 1);
    expect(find.byKey(const Key('live-flag-card')), findsNothing);
  });

  testWidgets(
    'a flag planted by someone else shows a banner that can be closed',
    (tester) async {
      await pump(tester);
      repo.replace(
        meetup: liveMeetup(id: 'fresh', by: 'u2', label: 'Gate'),
      );

      await tester.pump(const Duration(seconds: 6));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('live-banner')), findsOneWidget);
      expect(
        find.textContaining('planted a meeting flag at Gate'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('live-banner-close')));
      await tester.pump();
      expect(find.byKey(const Key('live-banner')), findsNothing);
    },
  );

  testWidgets(
    'shows a safe message and a retry when the group cannot be loaded',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      repo = FakeLiveLocationRepository()
        ..snapshotError = const AppFailure(
          type: AppFailureType.server,
          incidentId: 'X-1',
        );
      positions = FakePositionSource();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            liveLocationRepositoryProvider.overrideWithValue(repo),
            positionSourceProvider.overrideWithValue(positions),
            tripsRepositoryProvider.overrideWithValue(FakeTripsRepository()),
            placesRepositoryProvider.overrideWithValue(places),
            signedInUserIdProvider.overrideWithValue('u1'),
            liveMapBuilderProvider.overrideWithValue(_fakeMap),
          ],
          child: MaterialApp(
            theme: buildTripSenseTheme(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            locale: const Locale('en'),
            home: const LiveLocationScreen(tripId: 't1'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Could not load the group map.'), findsOneWidget);
      expect(find.byKey(const Key('live-retry')), findsOneWidget);

      repo.snapshotError = null;
      await tester.tap(find.byKey(const Key('live-retry')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Could not load the group map.'), findsNothing);
      expect(find.byKey(const Key('live-share')), findsOneWidget);
    },
  );

  testWidgets('draws the route of each member and lets you hide yours', (
    tester,
  ) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        members: [liveMember('u1')],
        meetup: liveMeetup(id: 'm1'),
      ),
      routes: LiveRoutes(
        meetupId: 'm1',
        routes: [
          LiveRoute(
            userId: 'u1',
            isRoute: true,
            distanceM: 1234,
            durationS: 321,
            computedAt: t0,
            path: const [
              (lat: 16.0544, lng: 108.2022),
              (lat: 16.0678, lng: 108.2247),
            ],
          ),
        ],
      ),
    );
    await tester.pump();
    expect(find.text('lines:1'), findsOneWidget);
    expect(find.text('Hide my route'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('live-toggle-routes')));
    await tester.tap(find.byKey(const Key('live-toggle-routes')));
    await tester.pump();
    expect(find.text('lines:0'), findsOneWidget);
    expect(find.text('Show my route'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-toggle-routes')));
    await tester.pump();
    expect(find.text('lines:1'), findsOneWidget);
  });

  LiveRoutes routesFor(List<String> ids) => LiveRoutes(
    meetupId: 'm1',
    routes: [
      for (final id in ids)
        LiveRoute(
          userId: id,
          isRoute: true,
          distanceM: 1234,
          durationS: 321,
          computedAt: t0,
          path: const [
            (lat: 16.0544, lng: 108.2022),
            (lat: 16.0678, lng: 108.2247),
          ],
        ),
    ],
  );

  testWidgets('asks before drawing your way to a flag', (tester) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        members: [liveMember('u1'), liveMember('u2', lat: 16.06)],
        sharing: true,
        meetup: liveMeetup(going: {'u2'}),
      ),
      // Even a leftover route of yours is not drawn before you agree.
      routes: routesFor(['u1', 'u2']),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-answer-card')), findsOneWidget);
    // The question sits above the flag card, and there is no line of yours yet.
    expect(
      tester.getTopLeft(find.byKey(const Key('live-answer-card'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('live-flag-card'))).dy),
    );
    expect(find.byKey(const Key('live-toggle-routes')), findsNothing);
    expect(
      find.textContaining('planted a meeting flag. Are you going there?'),
      findsOneWidget,
    );
    expect(find.text('lines:1'), findsOneWidget);
    expect(find.text('No answer yet'), findsOneWidget);
    expect(find.text('Going to the flag'), findsOneWidget);

    repo.replace(meetup: liveMeetup(going: {'u1', 'u2'}));
    await tester.tap(find.byKey(const Key('live-answer-yes')));
    await tester.pumpAndSettle();
    expect(repo.answers.single, (meetupId: 'm1', going: true));
    expect(find.byKey(const Key('live-answer-card')), findsNothing);
    expect(find.byKey(const Key('live-toggle-routes')), findsOneWidget);
    expect(find.text('lines:2'), findsOneWidget);
  });

  testWidgets('saying no keeps you without a route and can be undone', (
    tester,
  ) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        members: [liveMember('u1')],
        sharing: true,
        meetup: liveMeetup(going: const {}),
      ),
    );
    await tester.pumpAndSettle();
    repo.replace(
      meetup: liveMeetup(going: const {}, declined: {'u1'}),
    );
    await tester.tap(find.byKey(const Key('live-answer-no')));
    await tester.pumpAndSettle();
    expect(repo.answers.single.going, isFalse);
    expect(find.text('lines:0'), findsOneWidget);
    expect(find.text('Not going'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-answer-change')));
    await tester.pumpAndSettle();
    expect(repo.answers.last.going, isTrue);
  });

  testWidgets('saying yes without sharing offers to share, not start it', (
    tester,
  ) async {
    await pump(
      tester,
      snapshot: liveSnapshot(meetup: liveMeetup(going: const {'u2'})),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-answer-yes')));
    await tester.pumpAndSettle();
    expect(
      find.text('You are going. Share your location to see your route.'),
      findsOneWidget,
    );
    expect(repo.started, isEmpty);
    expect(positions.watchCalls, 0);
  });

  testWidgets('a server that does not ask keeps everyone routed', (
    tester,
  ) async {
    await pump(
      tester,
      snapshot: liveSnapshot(
        members: [liveMember('u1')],
        sharing: true,
        meetup: liveMeetup(),
      ),
      routes: routesFor(['u1']),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-answer-card')), findsNothing);
    expect(find.byKey(const Key('live-answer-change')), findsNothing);
    expect(find.text('lines:1'), findsOneWidget);
  });
}
