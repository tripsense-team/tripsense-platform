import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/core/ui/app_icons.dart';
import 'package:trip/features/collections/data/collections_repository_impl.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/places/data/places_repository_impl.dart';
import 'package:trip/features/places/domain/place.dart';
import 'package:trip/features/places/presentation/explore_screen.dart';
import 'package:trip/features/places/presentation/place_detail_screen.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_collections_repository.dart';
import '../../support/fake_places_repository.dart';
import '../../support/test_app.dart';

Future<GoRouter> _pump(WidgetTester tester, FakePlacesRepository repo) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: ExploreScreen()),
      ),
      GoRoute(
        path: Routes.placePattern,
        builder: (_, state) => PlaceDetailScreen(place: state.extra! as Place),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        placesRepositoryProvider.overrideWithValue(repo),
        collectionsRepositoryProvider.overrideWithValue(
          FakeCollectionsRepository(),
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
  return router;
}

void main() {
  useTallScreen();

  testWidgets('shows the personalized feed as place cards', (tester) async {
    final repo = FakePlacesRepository()
      ..feedResult = [samplePlace('a', name: 'Cafe A')];
    await _pump(tester, repo);

    expect(find.text('Cafe A'), findsWidgets);
    expect(find.text('Where to today?'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('For you'), findsOneWidget);
  });

  testWidgets('shows the fallback note when the feed failed', (tester) async {
    final repo = FakePlacesRepository()..feedError = serverFailure;
    await _pump(tester, repo);

    expect(
      find.text('Showing popular places while we personalize your feed.'),
      findsOneWidget,
    );
    expect(find.text('Place s1'), findsWidgets);
  });

  testWidgets('shows an empty state', (tester) async {
    final repo = FakePlacesRepository()
      ..feedResult = []
      ..searchResult = [];
    await _pump(tester, repo);

    expect(find.textContaining('No places found'), findsOneWidget);
  });

  testWidgets('shows an error with retry that reloads', (tester) async {
    final repo = FakePlacesRepository()
      ..feedError = serverFailure
      ..searchError = serverFailure;
    await _pump(tester, repo);
    expect(find.text('Try again'), findsOneWidget);

    repo
      ..searchError = null
      ..searchResult = [samplePlace('ok', name: 'Recovered')];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Recovered'), findsWidgets);
  });

  testWidgets('a category chip searches that category', (tester) async {
    final repo = FakePlacesRepository();
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('tab-cafes')));
    await tester.pumpAndSettle();

    expect(repo.searchCalls.last.category, PlaceCategory.cafe);
  });

  testWidgets('submitting a search shows results and can be cleared', (
    tester,
  ) async {
    final repo = FakePlacesRepository()
      ..searchResult = [samplePlace('b', name: 'Bun Cha')];
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('explore-search')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('explore-search-input')),
      'bun cha',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Bun Cha'), findsWidgets);
    expect(find.text('Results for "bun cha"'), findsOneWidget);

    await tester.tap(find.byKey(const Key('explore-clear')));
    await tester.pumpAndSettle();
    expect(find.text('Results for "bun cha"'), findsNothing);
  });

  testWidgets('searching from a scrolled feed does not jump to the top', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    // Back to the tall screen the other tests in this file expect.
    addTearDown(() => tester.view.physicalSize = const Size(800, 2600));
    final repo = FakePlacesRepository()
      ..feedResult = [
        for (var i = 0; i < 10; i++) samplePlace('p$i', name: 'Place $i'),
      ];
    await _pump(tester, repo);
    final list = find.byKey(const Key('explore-list'));
    await tester.drag(list, const Offset(0, -900));
    await tester.pumpAndSettle();
    double offset() => tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)).first,
        )
        .position
        .pixels;
    final scrolled = offset();
    expect(scrolled, greaterThan(300));

    await tester.tap(find.byIcon(AppIcons.magnifyingGlass).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-layer')), findsOneWidget);
    expect(offset(), scrolled, reason: 'opening search must not scroll');

    await tester.tap(find.byKey(const Key('search-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-layer')), findsNothing);
    expect(offset(), scrolled, reason: 'closing returns to the same spot');
  });

  testWidgets('the search layer focuses its box and explains the empty state', (
    tester,
  ) async {
    await _pump(tester, FakePlacesRepository());

    await tester.tap(find.byKey(const Key('explore-search')));
    await tester.pumpAndSettle();

    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('explore-search-input')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.focusNode.hasFocus, isTrue);
    expect(find.text('Type a place, dish or cafe name.'), findsOneWidget);
  });

  testWidgets('back closes the search layer before leaving the page', (
    tester,
  ) async {
    await _pump(tester, FakePlacesRepository());

    await tester.tap(find.byKey(const Key('explore-search')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-layer')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-layer')), findsNothing);
  });

  testWidgets('there is no city picker, and no guides shortcut', (
    tester,
  ) async {
    await _pump(tester, FakePlacesRepository());

    expect(find.byKey(const Key('destination-pill')), findsNothing);
    expect(find.text('Huế'), findsNothing);
    expect(find.text('Hội An'), findsNothing);
    expect(find.byKey(const Key('shortcut-guides')), findsNothing);
    for (final id in ['hotels', 'restaurants', 'rentals', 'community']) {
      expect(find.byKey(Key('shortcut-$id')), findsOneWidget, reason: id);
    }
    expect(find.byKey(const Key('explore-chatbot')), findsOneWidget);
  });

  testWidgets('tapping a card opens the place detail', (tester) async {
    final repo = FakePlacesRepository()
      ..feedResult = [
        samplePlace('a', name: 'Cafe A', hours: 'Thứ Hai: 07:00–22:00'),
      ]
      ..detailsResult = const Place(
        id: 'a',
        name: 'Cafe A',
        description: 'Cozy spot',
        phone: '0123',
      );
    final router = await _pump(tester, repo);

    await tester.tap(find.text('Cafe A').last);
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.place('a'));
    expect(find.text('Cozy spot'), findsOneWidget);
    expect(find.text('0123'), findsOneWidget);
    expect(find.text('Opening hours'), findsOneWidget);

    await tester.tap(find.byKey(const Key('place-back')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  testWidgets('place detail still renders when details fail to load', (
    tester,
  ) async {
    final repo = FakePlacesRepository()
      ..feedResult = [samplePlace('a', name: 'Cafe A')]
      ..detailsError = serverFailure;
    await _pump(tester, repo);

    await tester.tap(find.text('Cafe A').last);
    await tester.pumpAndSettle();

    expect(find.text('Cafe A'), findsWidgets);
    expect(find.text('1 Main St'), findsOneWidget);
  });
}
