import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/auth_repository_impl.dart';
import 'auth_form_support.dart';

/// Second step of resetting a password. [code] passed the check on the previous
/// step but is only consumed here, so it can still have expired by now.
class ResetNewPasswordScreen extends ConsumerStatefulWidget {
  const ResetNewPasswordScreen({
    super.key,
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  @override
  ConsumerState<ResetNewPasswordScreen> createState() =>
      _ResetNewPasswordScreenState();
}

class _ResetNewPasswordScreenState extends ConsumerState<ResetNewPasswordScreen>
    with SubmitMixin<ResetNewPasswordScreen> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthFormPage(
      centered: true,
      showBack: true,
      title: l10n.authNewPassword,
      children: [
        Form(
          key: formKey,
          child: PasswordField(
            controller: _password,
            autofocus: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            labelText: l10n.authNewPassword,
            validator: AuthValidators(l10n).newPassword,
            onFieldSubmitted: (_) => _submit(l10n),
          ),
        ),
        const SizedBox(height: 16),
        FormError(errorText),
        SubmitButton(
          label: l10n.authResetButton,
          busy: busy,
          onPressed: () => _submit(l10n),
        ),
        if (errorText != null)
          TextButton(
            onPressed: busy
                ? null
                : () => context.canPop()
                      ? context.pop()
                      : context.go(
                          Routes.withEmail(Routes.resetPassword, widget.email),
                        ),
            child: Text(l10n.authReenterCode),
          ),
      ],
    );
  }

  Future<void> _submit(AppLocalizations l10n) => submit(() async {
    await ref
        .read(authRepositoryProvider)
        .resetPassword(
          email: widget.email,
          code: widget.code,
          newPassword: _password.text,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.authResetDone)));
    context.go(Routes.login);
  }, unauthorizedMessage: l10n.errResetCode);
}
