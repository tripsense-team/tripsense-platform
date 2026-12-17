import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/auth_repository_impl.dart';
import 'auth_form_support.dart';
import 'otp_field.dart';

/// First step of resetting a password: the emailed code, checked by the server
/// before [Routes.resetNewPassword] asks for the new password.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen>
    with SubmitMixin<ResetPasswordScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _continue(AppLocalizations l10n) => submit(() async {
    final code = _code.text.trim();
    await ref
        .read(authRepositoryProvider)
        .verifyResetCode(email: widget.email, code: code);
    if (!mounted) return;
    unawaited(
      context.push(
        Routes.withEmail(Routes.resetNewPassword, widget.email),
        extra: code,
      ),
    );
  }, unauthorizedMessage: l10n.errResetCode);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthFormPage(
      centered: true,
      showBack: true,
      title: l10n.authResetTitle,
      subtitle: widget.email.trim().isEmpty
          ? l10n.authVerifySubtitleNoEmail
          : l10n.authVerifySubtitle(widget.email),
      children: [
        Form(
          key: formKey,
          child: OtpField(
            controller: _code,
            label: l10n.authOtpCode,
            validator: AuthValidators(l10n).otp,
            onSubmitted: () => _continue(l10n),
          ),
        ),
        const SizedBox(height: 16),
        FormError(errorText),
        SubmitButton(
          label: l10n.authContinue,
          busy: busy,
          onPressed: () => _continue(l10n),
        ),
      ],
    );
  }
}
