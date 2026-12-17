import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/auth/data/auth_repository_impl.dart';
import 'package:trip/features/auth/domain/app_user.dart';
import 'package:trip/features/auth/presentation/session_controller.dart';
import 'package:trip/features/profile/data/profile_repository_impl.dart';
import 'package:trip/features/profile/domain/profile.dart';
import 'package:trip/features/profile/domain/profile_repository.dart';
import 'package:trip/features/profile/presentation/edit_profile_screen.dart';
import 'package:trip/features/profile/presentation/profile_screen.dart';
import 'package:trip/features/settings/presentation/locale_controller.dart';
import 'package:trip/features/settings/presentation/settings_screen.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/test_app.dart';

class _FakeProfileRepository implements ProfileRepository {
  UserProfile stored = const UserProfile(
    userId: 'u1',
    email: 'a@b.com',
    displayName: 'Alex Traveler',
    bio: 'Chasing sunsets',
    location: 'Da Nang',
  );
  Object? updateError;
  ProfileUpdate? lastUpdate;

  /// Set to hold every load until the test lets it through.
  Completer<void>? loadGate;

  @override
  Future<UserProfile> load(String userId) async {
    await loadGate?.future;
    return stored;
  }

  @override
  Future<UserProfile> update(ProfileUpdate update) async {
    final error = updateError;
    if (error != null) throw error;
    lastUpdate = update;
    stored = UserProfile(
      userId: 'u1',
      email: 'a@b.com',
      displayName: update.displayName.trim(),
      bio: update.bio.trim().isEmpty ? null : update.bio.trim(),
      location: update.location.trim().isEmpty ? null : update.location.trim(),
    );
    return stored;
  }
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  required _FakeProfileRepository profiles,
  FakeAuthRepository? auth,
  AppUser? user,
}) async {
  final authRepo = auth ?? FakeAuthRepository(restored: user ?? travelerUser);
  final router = GoRouter(
    initialLocation: Routes.profile,
    routes: [
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const ProfileScreen(),
        routes: [
          GoRoute(path: 'edit', builder: (_, _) => const EditProfileScreen()),
        ],
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          routerConfig: router,
          theme: buildTripSenseTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: supportedAppLocales,
          locale: ref.watch(localeProvider) ?? const Locale('en'),
        ),
      ),
    ),
  );
  // Sign the user in through the real session controller.
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  await container
      .read(sessionControllerProvider.notifier)
      .login(email: 'a@b.com', password: 'secret1');
  await tester.pumpAndSettle();
  return router;
}

void main() {
  useTallScreen();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('profile shows name, location and bio', (tester) async {
    await _pump(tester, profiles: _FakeProfileRepository());
    expect(find.byKey(const Key('profile-name')), findsOneWidget);
    expect(find.text('Alex Traveler'), findsOneWidget);
    expect(find.text('Da Nang'), findsOneWidget);
    expect(find.text('Chasing sunsets'), findsOneWidget);
  });

  testWidgets('empty bio shows an invitation to add one', (tester) async {
    final profiles = _FakeProfileRepository()
      ..stored = const UserProfile(
        userId: 'u1',
        email: 'a@b.com',
        displayName: 'Alex Traveler',
      );
    await _pump(tester, profiles: profiles);
    expect(find.textContaining('Add a short bio'), findsOneWidget);
  });

  testWidgets('editing saves the profile and refreshes the screen', (
    tester,
  ) async {
    final profiles = _FakeProfileRepository();
    await _pump(tester, profiles: profiles);

    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-name')), 'Alex N');
    await tester.enterText(find.byKey(const Key('edit-bio')), 'New bio');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    expect(profiles.lastUpdate?.displayName, 'Alex N');
    expect(find.text('Alex N'), findsOneWidget);
    expect(find.text('New bio'), findsOneWidget);
  });

  testWidgets('the edit form waits for the saved profile', (tester) async {
    final profiles = _FakeProfileRepository()..loadGate = Completer<void>();
    final router = await _pump(tester, profiles: profiles);
    unawaited(router.push('${Routes.profile}/edit'));
    // The loader animates, so the screen never settles while waiting.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('edit-save')), findsNothing);

    profiles.loadGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit-save')), findsOneWidget);
    expect(find.text('Chasing sunsets'), findsOneWidget);
  });

  testWidgets('a blank name is rejected before calling the server', (
    tester,
  ) async {
    final profiles = _FakeProfileRepository();
    await _pump(tester, profiles: profiles);
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-name')), '  ');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a display name'), findsOneWidget);
    expect(profiles.lastUpdate, isNull);
  });

  testWidgets('a failed save shows a safe message and stays on the form', (
    tester,
  ) async {
    final profiles = _FakeProfileRepository()
      ..updateError = const AppFailure(type: AppFailureType.network);
    await _pump(tester, profiles: profiles);
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit-save')), findsOneWidget);
    expect(find.textContaining('connection'), findsOneWidget);
  });

  testWidgets('settings changes the password', (tester) async {
    final auth = FakeAuthRepository(restored: travelerUser);
    final router = await _pump(
      tester,
      profiles: _FakeProfileRepository(),
      auth: auth,
    );
    unawaited(router.push(Routes.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-password')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('current-password')),
      'oldpass1',
    );
    await tester.enterText(find.byKey(const Key('new-password')), 'newpass12');
    await tester.tap(find.byKey(const Key('change-password')));
    await tester.pumpAndSettle();

    expect(auth.passwordChanges, ['oldpass1>newpass12']);
    expect(find.text('Password updated'), findsOneWidget);
  });

  testWidgets('wrong current password shows a specific message', (
    tester,
  ) async {
    final auth = FakeAuthRepository(restored: travelerUser)
      ..changePasswordError = const AppFailure(
        type: AppFailureType.unauthorized,
      );
    final router = await _pump(
      tester,
      profiles: _FakeProfileRepository(),
      auth: auth,
    );
    unawaited(router.push(Routes.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-password')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('current-password')), 'nope');
    await tester.enterText(find.byKey(const Key('new-password')), 'newpass12');
    await tester.tap(find.byKey(const Key('change-password')));
    await tester.pumpAndSettle();

    expect(find.text('Current password is incorrect'), findsOneWidget);
  });

  testWidgets('accounts without a password see a hint instead of the form', (
    tester,
  ) async {
    const noPassword = AppUser(
      id: 'u2',
      email: 'g@b.com',
      role: UserRole.user,
      hasPassword: false,
    );
    final auth = FakeAuthRepository(restored: noPassword)
      ..loginResult = noPassword;
    final router = await _pump(
      tester,
      profiles: _FakeProfileRepository(),
      auth: auth,
    );
    unawaited(router.push(Routes.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-password')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no-password-note')), findsOneWidget);
    expect(find.byKey(const Key('change-password')), findsNothing);
  });

  testWidgets('language picker switches the app language and persists it', (
    tester,
  ) async {
    final router = await _pump(tester, profiles: _FakeProfileRepository());
    unawaited(router.push(Routes.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tiếng Việt'));
    await tester.pumpAndSettle();

    expect(find.text('Cài đặt'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'vi');
  });
}
