import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/auth_repository_impl.dart';
import 'auth_form_support.dart';
import 'otp_field.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen>
    with SubmitMixin<VerifyEmailScreen> {
  final _code = TextEditingController();

  /// Seconds until another code can be asked for.
  int _wait = 0;
  Timer? _ticker;

  void _startCooldown() {
    _ticker?.cancel();
    setState(() => _wait = 30);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _wait <= 1) timer.cancel();
      if (mounted) setState(() => _wait--);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = AuthValidators(l10n);

    return AuthFormPage(
      centered: true,
      showBack: true,
      title: l10n.authVerifyTitle,
      subtitle: widget.email.trim().isEmpty
          ? l10n.authVerifySubtitleNoEmail
          : l10n.authVerifySubtitle(widget.email),
      children: [
        Form(
          key: formKey,
          child: OtpField(
            controller: _code,
            label: l10n.authOtpCode,
            validator: validators.otp,
            onSubmitted: () => _verify(l10n),
          ),
        ),
        const SizedBox(height: 16),
        FormError(errorText),
        SubmitButton(
          label: l10n.authVerifyButton,
          busy: busy,
          onPressed: () => _verify(l10n),
        ),
        TextButton(
          onPressed: busy || _wait > 0 ? null : () => _resend(l10n),
          child: Text(
            _wait > 0 ? l10n.authResendIn(_wait) : l10n.authResendCode,
          ),
        ),
      ],
    );
  }

  Future<void> _verify(AppLocalizations l10n) => submit(() async {
    await ref
        .read(authRepositoryProvider)
        .verifyEmail(email: widget.email, code: _code.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.authVerified)));
    // The email is known, so the only thing left to ask for is the password.
    context.go(
      widget.email.isEmpty
          ? Routes.login
          : Routes.withEmail(Routes.loginPassword, widget.email),
    );
  });

  Future<void> _resend(AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authRepositoryProvider).resendCode(email: widget.email);
      if (mounted) _startCooldown();
      messenger.showSnackBar(SnackBar(content: Text(l10n.authCodeSent)));
    } on AppFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    }
  }
}
