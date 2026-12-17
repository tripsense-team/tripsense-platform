import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/auth_repository_impl.dart';
import 'auth_form_support.dart';

/// Second step of signing up: the password for [email]. A code is then sent
/// to that address.
class RegisterPasswordScreen extends ConsumerStatefulWidget {
  const RegisterPasswordScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<RegisterPasswordScreen> createState() =>
      _RegisterPasswordScreenState();
}

class _RegisterPasswordScreenState extends ConsumerState<RegisterPasswordScreen>
    with SubmitMixin<RegisterPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthFormPage(
      showBack: true,
      centered: true,
      title: l10n.authRegisterPasswordTitle,
      children: [
        Form(
          key: formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  readOnly: true,
                  autofillHints: const [AutofillHints.newUsername],
                  decoration: InputDecoration(
                    labelText: l10n.authEmail,
                    suffixIcon: TextButton(
                      onPressed: busy
                          ? null
                          : () => context.canPop()
                                ? context.pop()
                                : context.go(Routes.register),
                      child: Text(l10n.authChangeEmail),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  autofocus: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  labelText: l10n.authPassword,
                  validator: AuthValidators(l10n).newPassword,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FormError(errorText),
        SubmitButton(
          label: l10n.authRegisterButton,
          busy: busy,
          onPressed: _submit,
        ),
      ],
    );
  }

  Future<void> _submit() => submit(() async {
    await ref
        .read(authRepositoryProvider)
        .register(email: widget.email, password: _password.text);
    if (mounted) context.go(Routes.withEmail(Routes.verifyEmail, widget.email));
  });
}
