import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/features/collections/data/collections_repository_impl.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/collections/presentation/save_to_collection_sheet.dart';
import 'package:trip/features/collections/presentation/saved_screen.dart';
import 'package:trip/features/places/data/places_repository_impl.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_collections_repository.dart';
import '../../support/fake_places_repository.dart';
import '../../support/test_app.dart';

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeCollectionsRepository repo, {
  required String initial,
  Widget? home,
}) async {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/', builder: (_, _) => home ?? const SizedBox()),
      GoRoute(
        path: Routes.saved,
        builder: (_, _) => const Scaffold(body: SavedScreen()),
      ),
      GoRoute(
        path: Routes.collectionDetailPattern,
        builder: (_, state) => CollectionScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.placePattern,
        builder: (_, state) => const Scaffold(body: Text('PLACE DETAIL')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        collectionsRepositoryProvider.overrideWithValue(repo),
        placesRepositoryProvider.overrideWithValue(FakePlacesRepository()),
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

  testWidgets('saving before the saved status arrives keeps old collections', (
    tester,
  ) async {
    final repo = FakeCollectionsRepository()
      ..membership['p1'] = ['c1']
      ..statusGate = Completer<void>();
    await _pump(
      tester,
      repo,
      initial: '/',
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showSaveToCollectionSheet(context, samplePlace('p1')),
            child: const Text('OPEN'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pick-c2')));
    repo.statusGate!.complete();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save-memberships')));
    await tester.pumpAndSettle();
    expect(repo.removed, isEmpty);
    expect(repo.membership['p1'], unorderedEquals(['c1', 'c2']));
  });

  group('Saved tab', () {
    testWidgets('shows collections as tiles that open their own page', (
      tester,
    ) async {
      final repo = FakeCollectionsRepository();
      final router = await _pump(tester, repo, initial: Routes.saved);

      expect(find.text('Saved places'), findsOneWidget);
      expect(find.byKey(const Key('saved-tile-all')), findsOneWidget);
      expect(find.text('Favorites'), findsOneWidget);

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.collectionDetail('c1'));
      expect(repo.savedCalls.map((c) => c.collectionId), contains('c1'));
      expect(find.byKey(const Key('collection-rename')), findsOneWidget);
    });

    testWidgets('all places has no rename or delete', (tester) async {
      final repo = FakeCollectionsRepository()
        ..savedPages = [
          [savedItem('a'), savedItem('b')],
        ];
      await _pump(tester, repo, initial: Routes.collectionDetail('all'));
      expect(find.text('Saved a'), findsWidgets);
      expect(find.text('Saved b'), findsWidgets);
      expect(find.byKey(const Key('collection-rename')), findsNothing);
      expect(find.byKey(const Key('collection-delete')), findsNothing);
    });

    testWidgets('shows an empty state', (tester) async {
      await _pump(
        tester,
        FakeCollectionsRepository(),
        initial: Routes.collectionDetail('all'),
      );
      expect(find.textContaining('No saved places yet'), findsOneWidget);
      expect(find.text('Explore places'), findsOneWidget);
      expect(find.byKey(const Key('saved-search')), findsNothing);
    });

    testWidgets('shows an error with retry', (tester) async {
      final repo = FakeCollectionsRepository()..error = serverFailure;
      await _pump(tester, repo, initial: Routes.collectionDetail('all'));
      expect(find.text('Try again'), findsOneWidget);

      repo
        ..error = null
        ..savedPages = [
          [savedItem('z')],
        ];
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Saved z'), findsWidgets);
    });

    testWidgets('tapping a card opens the place', (tester) async {
      final repo = FakeCollectionsRepository()
        ..savedPages = [
          [savedItem('a')],
        ];
      final router = await _pump(
        tester,
        repo,
        initial: Routes.collectionDetail('all'),
      );
      await tester.tap(find.text('Saved a').last);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.place('a'));
    });

    testWidgets('creates, renames and deletes a collection', (tester) async {
      final repo = FakeCollectionsRepository();
      final router = await _pump(tester, repo, initial: Routes.saved);

      await tester.tap(find.byKey(const Key('collection-new')));
      await tester.pumpAndSettle();
      // An empty name cannot be submitted.
      final create = find.byKey(const Key('collection-save'));
      expect(tester.widget<FilledButton>(create).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('collection-name')), 'Food');
      await tester.pump();
      await tester.tap(find.byKey(const Key('collection-save')));
      await tester.pumpAndSettle();
      // A new collection opens straight away.
      expect(find.text('Food'), findsOneWidget);

      await tester.tap(find.byKey(const Key('collection-rename')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('collection-name')), 'Trips');
      await tester.pump();
      await tester.tap(find.byKey(const Key('collection-save')));
      await tester.pumpAndSettle();
      expect(find.text('Trips'), findsOneWidget);

      await tester.tap(find.byKey(const Key('collection-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('collection-confirm-delete')));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.saved);
      expect(find.text('Trips'), findsNothing);
      expect(repo.deleted, ['new-2']);
    });

    testWidgets('a tile can rename its collection in place', (tester) async {
      final repo = FakeCollectionsRepository();
      await _pump(tester, repo, initial: Routes.saved);
      await tester.tap(find.byKey(const Key('collection-menu-c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename collection'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('collection-name')), 'Beach');
      await tester.pump();
      await tester.tap(find.byKey(const Key('collection-save')));
      await tester.pumpAndSettle();
      expect(find.text('Beach'), findsOneWidget);
    });

    testWidgets('a failed create shows a message and keeps the list', (
      tester,
    ) async {
      final repo = FakeCollectionsRepository();
      await _pump(tester, repo, initial: Routes.saved);
      repo.error = serverFailure;

      await tester.tap(find.byKey(const Key('collection-new')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('collection-name')), 'X');
      await tester.pump();
      await tester.tap(find.byKey(const Key('collection-save')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Favorites'), findsOneWidget);
    });
  });
}
