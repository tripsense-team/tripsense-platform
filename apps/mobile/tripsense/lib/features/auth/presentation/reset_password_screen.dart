import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_form_support.dart';
import 'otp_field.dart';

/// First step of resetting a password: the emailed code. The server only
/// checks it together with the new password, on [Routes.resetNewPassword].
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.push(
        Routes.withEmail(Routes.resetNewPassword, widget.email),
        extra: _code.text,
      ),
    );
  }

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
          key: _formKey,
          child: OtpField(
            controller: _code,
            label: l10n.authOtpCode,
            validator: AuthValidators(l10n).otp,
            onSubmitted: _continue,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _continue, child: Text(l10n.authContinue)),
      ],
    );
  }
}
