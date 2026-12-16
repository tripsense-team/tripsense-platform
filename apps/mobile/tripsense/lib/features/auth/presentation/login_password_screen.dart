import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_form_support.dart';
import 'session_controller.dart';

/// Second step of signing in: the password for [email].
class LoginPasswordScreen extends ConsumerStatefulWidget {
  const LoginPasswordScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<LoginPasswordScreen> createState() =>
      _LoginPasswordScreenState();
}

class _LoginPasswordScreenState extends ConsumerState<LoginPasswordScreen>
    with SubmitMixin<LoginPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _changeEmail() =>
      context.canPop() ? context.pop() : context.go(Routes.login);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = AuthValidators(l10n);
    final session = ref.watch(sessionControllerProvider);
    final roleBlocked =
        session is SessionUnauthenticated && session.roleBlocked;

    return AuthFormPage(
      centered: true,
      showBack: true,
      title: l10n.authPasswordStepTitle,
      children: [
        Form(
          key: formKey,
          // The email stays a field so password managers can pair the two.
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  readOnly: true,
                  autofillHints: const [AutofillHints.username],
                  decoration: InputDecoration(
                    labelText: l10n.authEmail,
                    suffixIcon: TextButton(
                      onPressed: busy ? null : _changeEmail,
                      child: Text(l10n.authChangeEmail),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  autofocus: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  labelText: l10n.authPassword,
                  validator: validators.requiredPassword,
                  onFieldSubmitted: (_) => _submit(l10n),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => unawaited(
              context.push(
                Routes.withEmail(Routes.forgotPassword, widget.email),
              ),
            ),
            child: Text(
              l10n.authForgotPassword,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (roleBlocked) FormError(l10n.errWebOnlyRole),
        FormError(errorText),
        SubmitButton(
          label: l10n.authLoginButton,
          busy: busy,
          onPressed: () => _submit(l10n),
        ),
      ],
    );
  }

  Future<void> _submit(AppLocalizations l10n) => submit(
    () => ref
        .read(sessionControllerProvider.notifier)
        .login(email: widget.email, password: _password.text),
    unauthorizedMessage: l10n.errBadCredentials,
  );
}
