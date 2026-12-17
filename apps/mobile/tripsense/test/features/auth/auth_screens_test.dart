import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/auth/presentation/forgot_password_screen.dart';
import 'package:trip/features/auth/presentation/register_password_screen.dart';
import 'package:trip/features/auth/presentation/login_screen.dart';
import 'package:trip/features/auth/presentation/register_screen.dart';
import 'package:trip/features/auth/presentation/reset_new_password_screen.dart';
import 'package:trip/features/auth/presentation/reset_password_screen.dart';
import 'package:trip/features/auth/presentation/verify_email_screen.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/test_app.dart';

Finder _button(String label) => find.widgetWithText(FilledButton, label);

void main() {
  useTallScreen();

  group('LoginScreen', () {
    testWidgets('offers both languages before signing in', (tester) async {
      await tester.pumpWidget(testApp(home: const LoginScreen()));

      await tester.tap(find.byKey(const Key('language-toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Tiếng Việt'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    testWidgets('asks only for a valid email first', (tester) async {
      await tester.pumpWidget(testApp(home: const RegisterScreen()));

      expect(find.byType(TextFormField), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'nope');
      await tester.tap(_button('Continue'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
    });
  });

  group('RegisterPasswordScreen', () {
    const screen = RegisterPasswordScreen(email: 'a@b.com');

    testWidgets('rejects short passwords', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(testApp(home: screen, repo: repo));

      await tester.enterText(find.byType(TextFormField).last, '123');
      await tester.tap(_button('Create account'));
      await tester.pump();

      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(repo.registered, isEmpty);
    });

    testWidgets('registers then opens the OTP screen for that email', (
      tester,
    ) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(testApp(home: screen, repo: repo));

      await tester.enterText(find.byType(TextFormField).last, 'secret1');
      await tester.tap(_button('Create account'));
      await tester.pumpAndSettle();

      expect(repo.registered, ['a@b.com']);
      expect(find.text('VERIFY a@b.com'), findsOneWidget);
    });

    testWidgets('shows the conflict message from the server', (tester) async {
      final repo = FakeAuthRepository()
        ..registerError = const AppFailure(
          type: AppFailureType.conflict,
          serverMessage: 'Email already registered',
        );
      await tester.pumpWidget(testApp(home: screen, repo: repo));

      await tester.enterText(find.byType(TextFormField).last, 'secret1');
      await tester.tap(_button('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Email already registered'), findsOneWidget);
    });
  });

  group('VerifyEmailScreen', () {
    testWidgets('requires a 6-digit code', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(
          home: const VerifyEmailScreen(email: 'a@b.com'),
          repo: repo,
        ),
      );

      await tester.enterText(find.byType(TextFormField), '12');
      await tester.tap(_button('Verify'));
      await tester.pump();

      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      expect(repo.verified, isEmpty);
    });

    testWidgets('verifies and returns to login with a confirmation', (
      tester,
    ) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(
          home: const VerifyEmailScreen(email: 'a@b.com'),
          repo: repo,
        ),
      );

      await tester.enterText(find.byType(TextFormField), '123456');
      await tester.tap(_button('Verify'));
      await tester.pumpAndSettle();

      expect(repo.verified, ['a@b.com:123456']);
      expect(find.textContaining('LOGIN'), findsOneWidget);
      expect(find.text('Email verified. Please sign in.'), findsOneWidget);
    });

    testWidgets('resend requests a new code and confirms', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(
          home: const VerifyEmailScreen(email: 'a@b.com'),
          repo: repo,
        ),
      );

      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();

      expect(repo.resent, ['a@b.com']);
      expect(find.text('A new code has been sent.'), findsOneWidget);
    });
  });

  group('ForgotPasswordScreen', () {
    testWidgets('validates the email', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(home: const ForgotPasswordScreen(), repo: repo),
      );

      await tester.tap(_button('Send code'));
      await tester.pump();

      expect(find.text('Enter your email'), findsOneWidget);
      expect(repo.forgot, isEmpty);
    });

    testWidgets('sends the code and opens the reset screen', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(home: const ForgotPasswordScreen(), repo: repo),
      );

      await tester.enterText(find.byType(TextFormField), 'a@b.com');
      await tester.tap(_button('Send code'));
      await tester.pumpAndSettle();

      expect(repo.forgot, ['a@b.com']);
      expect(find.text('RESET a@b.com'), findsOneWidget);
    });
  });

  group('ResetPasswordScreen', () {
    testWidgets('asks only for the code first', (tester) async {
      await tester.pumpWidget(
        testApp(home: const ResetPasswordScreen(email: 'a@b.com')),
      );

      expect(find.byType(TextFormField), findsOneWidget);
      await tester.tap(_button('Continue'));
      await tester.pump();

      expect(find.text('Enter the 6-digit code'), findsOneWidget);
    });

    testWidgets('a wrong code stays on the code step', (tester) async {
      final repo = FakeAuthRepository()
        ..verifyResetError = const AppFailure(
          type: AppFailureType.unauthorized,
        );
      await tester.pumpWidget(
        testApp(
          home: const ResetPasswordScreen(email: 'a@b.com'),
          repo: repo,
        ),
      );

      await tester.enterText(find.byType(TextFormField), '000000');
      await tester.tap(_button('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('That code is wrong or has expired.'), findsOneWidget);
      expect(find.textContaining('NEW PASSWORD'), findsNothing);
    });

    testWidgets('a verified code opens the new password step', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(
        testApp(
          home: const ResetPasswordScreen(email: 'a@b.com'),
          repo: repo,
        ),
      );

      await tester.enterText(find.byType(TextFormField), '654321');
      await tester.tap(_button('Continue'));
      await tester.pumpAndSettle();

      expect(repo.verifiedResetCodes, ['a@b.com:654321']);
      expect(find.text('NEW PASSWORD 654321 a@b.com'), findsOneWidget);
    });
  });

  group('ResetNewPasswordScreen', () {
    const screen = ResetNewPasswordScreen(email: 'a@b.com', code: '654321');

    testWidgets('requires a valid new password', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(testApp(home: screen, repo: repo));

      await tester.tap(_button('Update password'));
      await tester.pump();

      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(repo.reset, isEmpty);
    });

    testWidgets('resets the password and returns to login', (tester) async {
      final repo = FakeAuthRepository();
      await tester.pumpWidget(testApp(home: screen, repo: repo));

      await tester.enterText(find.byType(TextFormField), 'newpass1');
      await tester.tap(_button('Update password'));
      await tester.pumpAndSettle();

      expect(repo.reset, ['a@b.com:654321']);
      expect(find.textContaining('LOGIN'), findsOneWidget);
      expect(find.text('Password updated. Please sign in.'), findsOneWidget);
    });
  });
}
