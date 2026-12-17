import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/features/auth/data/auth_repository_impl.dart';
import 'package:trip/features/auth/presentation/session_controller.dart';
import 'package:trip/features/collections/data/collections_repository_impl.dart';
import 'package:trip/features/places/data/places_repository_impl.dart';
import 'package:trip/features/trips/data/trips_repository_impl.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../support/fake_auth_repository.dart';
import '../support/fake_collections_repository.dart';
import '../support/fake_places_repository.dart';
import '../support/fake_trips_repository.dart';
import '../support/test_app.dart';

/// Boots the real router (guard + shell + tabs) with a fake backend.
Future<(FakeAuthRepository, GoRouter)> _pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? repo,
}) async {
  final fake = repo ?? FakeAuthRepository(restored: travelerUser);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(fake),
      placesRepositoryProvider.overrideWithValue(FakePlacesRepository()),
      collectionsRepositoryProvider.overrideWithValue(
        FakeCollectionsRepository(),
      ),
      tripsRepositoryProvider.overrideWithValue(FakeTripsRepository()),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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
  return (fake, router);
}

void main() {
  useTallScreen();

  testWidgets('guests land on the login screen', (tester) async {
    final (_, router) = await _pumpApp(tester, repo: FakeAuthRepository());

    expect(router.state.uri.path, Routes.login);
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('a restored traveler lands on Explore with five tabs', (
    tester,
  ) async {
    final (_, router) = await _pumpApp(tester);

    expect(router.state.uri.path, Routes.explore);
    expect(find.byKey(const Key('tab-bar')), findsOneWidget);
    for (final id in ['explore', 'chat', 'trips', 'planner', 'saved']) {
      expect(find.byKey(Key('nav-$id')), findsOneWidget, reason: id);
    }
  });

  testWidgets('every tab opens its own page', (tester) async {
    final (_, router) = await _pumpApp(tester);

    for (final (id, path) in [
      ('chat', Routes.chat),
      ('trips', Routes.trips),
      ('planner', Routes.aiPlanner),
      ('saved', Routes.saved),
      ('explore', Routes.explore),
    ]) {
      // The planner keeps its height for the chat: the tabs open on demand.
      if (router.state.uri.path == Routes.aiPlanner) {
        expect(find.byKey(Key('nav-$id')).hitTestable(), findsNothing);
        await tester.tap(find.byKey(const Key('planner-tabs')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(Key('nav-$id')));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, path, reason: id);
      expect(find.text('Coming soon'), findsNothing, reason: id);
    }
  });

  testWidgets('the header shows the brand, the menu and search', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('TripSense'), findsOneWidget);
    expect(find.byKey(const Key('menu-button')), findsOneWidget);
    expect(find.byKey(const Key('header-notifications')), findsOneWidget);
    expect(find.byKey(const Key('explore-search')), findsOneWidget);
  });

  testWidgets('the logo on another tab leads back to Explore', (tester) async {
    final (_, router) = await _pumpApp(tester);

    for (final id in ['chat', 'trips', 'planner', 'saved']) {
      await tester.tap(find.byKey(Key('nav-$id')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('header-notifications')).hitTestable(),
        findsOneWidget,
        reason: id,
      );

      await tester.tap(find.byKey(const Key('brand-home')).hitTestable());
      await tester.pumpAndSettle();
      expect(router.state.uri.path, Routes.explore, reason: id);
    }
  });

  testWidgets('the Ask AI button opens the planner chat', (tester) async {
    final (_, router) = await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('explore-chatbot')));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.aiPlanner);
  });

  testWidgets('the bar has no profile tab and no create button', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.byKey(const Key('nav-profile')), findsNothing);
    expect(find.byKey(const Key('nav-create')), findsNothing);
  });

  testWidgets('the menu pushes the page aside and the page closes it again', (
    tester,
  ) async {
    await _pumpApp(tester);
    final bar = find.byKey(const Key('tab-bar'));
    final closedLeft = tester.getTopLeft(bar).dx;
    expect(
      find.byKey(const Key('account-profile')).hitTestable(),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    // The whole page, tab bar included, slides right; the menu shows behind.
    expect(tester.getTopLeft(bar).dx, greaterThan(closedLeft + 200));
    expect(
      find.byKey(const Key('account-profile')).hitTestable(),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(780, 600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dx, closedLeft);
  });

  testWidgets('screen readers reach the open menu, not the page', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();

    expect(find.semantics.byLabel('Log out'), findsOne);
    expect(find.semantics.byLabel('TripSense'), findsOne);
    handle.dispose();
  });

  testWidgets('swiping left on the open menu closes it', (tester) async {
    await _pumpApp(tester);
    final bar = find.byKey(const Key('tab-bar'));
    final closedLeft = tester.getTopLeft(bar).dx;
    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();

    await tester.dragFrom(const Offset(500, 900), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(bar).dx, closedLeft);
  });

  testWidgets('swiping in from the left opens the menu', (tester) async {
    await _pumpApp(tester);
    final bar = find.byKey(const Key('tab-bar'));
    final closedLeft = tester.getTopLeft(bar).dx;

    await tester.dragFrom(const Offset(40, 800), const Offset(500, 0));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(bar).dx, greaterThan(closedLeft + 200));
  });

  testWidgets('the side panel opens reservations and community', (
    tester,
  ) async {
    final (_, router) = await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-reservations')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.reservations);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-community')));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.community);
    expect(find.byKey(const Key('community-compose')), findsOneWidget);
  });

  testWidgets('the profile opens from the side panel with a back button', (
    tester,
  ) async {
    final (_, router) = await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-profile')));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, Routes.profile);
    expect(find.text('Alex Traveler'), findsWidgets);
    expect(find.text('a@b.com'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('logging out from the user menu returns to login', (
    tester,
  ) async {
    final (repo, router) = await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-logout')));
    await tester.pumpAndSettle();
    expect(repo.logoutCalls, 0, reason: 'asks first');

    await tester.tap(find.byKey(const Key('logout-confirm')));
    await tester.pumpAndSettle();

    expect(repo.logoutCalls, 1);
    expect(router.state.uri.path, Routes.login);
  });

  testWidgets('the next sign-in does not resume on the last user\'s page', (
    tester,
  ) async {
    final (_, router) = await _pumpApp(tester);
    await tester.tap(find.byKey(const Key('nav-planner')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.aiPlanner);

    final session = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(sessionControllerProvider.notifier);
    await session.logout();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.login);

    await session.login(email: 'a@b.com', password: 'secret');
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.explore);
  });
}
