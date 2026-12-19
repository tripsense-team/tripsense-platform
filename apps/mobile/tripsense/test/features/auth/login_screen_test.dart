import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/core/config/app_config.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/auth/data/auth_repository_impl.dart';
import 'package:trip/features/auth/data/social_sign_in.dart';
import 'package:trip/features/auth/presentation/login_password_screen.dart';
import 'package:trip/features/auth/presentation/login_screen.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_social_sign_in.dart';
import '../../support/test_app.dart';

Widget _app(
  FakeAuthRepository repo, {
  FakeSocialSignIn? social,
  String googleClientId = '',
  String googleIosClientId = '',
}) => ProviderScope(
  overrides: [
    authRepositoryProvider.overrideWithValue(repo),
    socialSignInProvider.overrideWithValue(social ?? FakeSocialSignIn()),
    appConfigProvider.overrideWithValue(
      AppConfig(
        googleServerClientId: googleClientId,
        googleIosClientId: googleIosClientId,
      ),
    ),
  ],
  child: MaterialApp.router(
    routerConfig: _router(),
    theme: buildTripSenseTheme(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    locale: const Locale('en'),
  ),
);

GoRouter _router() {
  String email(GoRouterState s) =>
      s.uri.queryParameters[Routes.emailParam] ?? '';
  final router = GoRouter(
    initialLocation: Routes.login,
    routes: [
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.loginPassword,
        builder: (_, s) => LoginPasswordScreen(email: email(s)),
      ),
      GoRoute(
        path: Routes.register,
        builder: (_, s) => Scaffold(body: Text('REGISTER ${email(s)}')),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, s) => Scaffold(body: Text('FORGOT ${email(s)}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  return router;
}

Future<void> _continueWith(WidgetTester tester, String email) async {
  await tester.enterText(find.byType(TextFormField), email);
  await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
  await tester.pumpAndSettle();
}

void main() {
  useTallScreen();

  testWidgets('the first step asks only for an email', (tester) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Forgot password?'), findsNothing);
  });

  testWidgets('stays on the first step until the email is valid', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));

    await _continueWith(tester, '');
    expect(find.text('Enter your email'), findsOneWidget);

    await _continueWith(tester, 'not-an-email');
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.byType(LoginPasswordScreen), findsNothing);
  });

  testWidgets('a valid email opens the password step for it', (tester) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));

    await _continueWith(tester, ' a@b.com ');

    expect(
      tester
          .widget<LoginPasswordScreen>(find.byType(LoginPasswordScreen))
          .email,
      'a@b.com',
    );
  });

  testWidgets('the password step requires a password', (tester) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));
    await _continueWith(tester, 'a@b.com');

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('shows a friendly message for wrong credentials', (tester) async {
    final repo = FakeAuthRepository()
      ..loginError = const AppFailure(type: AppFailureType.unauthorized);
    await tester.pumpWidget(_app(repo));
    await _continueWith(tester, 'a@b.com');

    await tester.enterText(find.byType(TextFormField).last, 'wrongpw');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('Change goes back with the email still filled in', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));
    await _continueWith(tester, 'a@b.com');

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPasswordScreen), findsNothing);
    expect(find.text('a@b.com'), findsOneWidget);
  });

  testWidgets('forgot password carries the email over', (tester) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));
    await _continueWith(tester, 'a@b.com');

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('FORGOT a@b.com'), findsOneWidget);
  });

  testWidgets('create account carries over an email already typed', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeAuthRepository()));

    await tester.enterText(find.byType(TextFormField), 'a@b.com');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('REGISTER a@b.com'), findsOneWidget);
  });

  group('social buttons', () {
    testWidgets('show Google and Apple when both are available', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(FakeAuthRepository(), googleClientId: 'web'),
      );

      expect(find.byKey(const Key('google-sign-in')), findsOneWidget);
      expect(find.byKey(const Key('apple-sign-in')), findsOneWidget);
    });

    testWidgets('stack full width above the email field, Apple first', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(FakeAuthRepository(), googleClientId: 'web'),
      );

      final apple = tester.getRect(find.byKey(const Key('apple-sign-in')));
      final google = tester.getRect(find.byKey(const Key('google-sign-in')));
      final field = tester.getRect(find.byType(TextFormField));
      expect(apple.bottom, lessThan(google.top));
      expect(apple.width, field.width);
      expect(google.width, field.width);
      expect(
        google.bottom,
        lessThan(tester.getTopLeft(find.byType(TextFormField)).dy),
      );
    });

    testWidgets('Google alone takes the full width', (tester) async {
      final social = FakeSocialSignIn()..appleAvailable = false;
      await tester.pumpWidget(
        _app(FakeAuthRepository(), social: social, googleClientId: 'web'),
      );

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('google-sign-in'))).width,
        tester.getSize(find.byType(TextFormField)).width,
      );
    });

    testWidgets('hide Apple off iOS and Google without a client id', (
      tester,
    ) async {
      final social = FakeSocialSignIn()..appleAvailable = false;
      await tester.pumpWidget(_app(FakeAuthRepository(), social: social));

      expect(find.byKey(const Key('google-sign-in')), findsNothing);
      expect(find.byKey(const Key('apple-sign-in')), findsNothing);
    });

    testWidgets('tapping Google signs in through the repository', (
      tester,
    ) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(_app(repo, googleClientId: 'web'));

      await tester.tap(find.byKey(const Key('google-sign-in')));
      await tester.pumpAndSettle();

      expect(repo.googleCalls, 1);
    });

    testWidgets(
      'no Google button on iOS until the iOS client id is built in',
      (tester) async {
        await tester.pumpWidget(
          _app(FakeAuthRepository(), googleClientId: 'web'),
        );
        expect(find.byKey(const Key('google-sign-in')), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            FakeAuthRepository(),
            googleClientId: 'web',
            googleIosClientId: 'ios',
          ),
        );
        expect(find.byKey(const Key('google-sign-in')), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    for (final (type, message) in [
      (AppFailureType.unauthorized, 'Could not sign in with Apple'),
      (AppFailureType.conflict, 'This email already has a TripSense account'),
    ]) {
      testWidgets('Apple sign-in refused as ${type.name} says why', (
        tester,
      ) async {
        final repo = FakeAuthRepository()..appleError = AppFailure(type: type);
        await tester.pumpWidget(_app(repo));

        await tester.tap(find.byKey(const Key('apple-sign-in')));
        await tester.pumpAndSettle();

        expect(find.textContaining(message), findsOneWidget);
        expect(find.textContaining('expired'), findsNothing);
      });
    }

    testWidgets('closing the sheet shows no error', (tester) async {
      final repo = FakeAuthRepository()..appleResult = null;
      await tester.pumpWidget(_app(repo, googleClientId: 'web'));

      await tester.tap(find.byKey(const Key('apple-sign-in')));
      await tester.pumpAndSettle();

      expect(repo.appleCalls, 1);
    });

    testWidgets('a failure shows a friendly message, not the raw error', (
      tester,
    ) async {
      final repo = FakeAuthRepository()
        ..googleError = const AppFailure(type: AppFailureType.network);
      await tester.pumpWidget(_app(repo, googleClientId: 'web'));

      await tester.tap(find.byKey(const Key('google-sign-in')));
      await tester.pumpAndSettle();

      expect(find.textContaining('connection'), findsOneWidget);
    });
  });
}
