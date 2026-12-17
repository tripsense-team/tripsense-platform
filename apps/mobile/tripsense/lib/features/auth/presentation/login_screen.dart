import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ui/brand.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_form_support.dart';
import '../../startup/presentation/intro_controller.dart';
import 'session_controller.dart';
import 'social_login_buttons.dart';

/// First step of signing in: a provider button, or an email that leads to
/// [Routes.loginPassword].
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.push(Routes.withEmail(Routes.loginPassword, _email.text.trim())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final roleBlocked =
        session is SessionUnauthenticated && session.roleBlocked;

    return AuthFormPage(
      art: PhotoCollage(
        // After the opening animation the prints are already here.
        animate: ref.read(introProvider) != IntroPhase.done,
      ),
      footer: AuthSwitchLink(
        prompt: l10n.authNoAccount,
        action: l10n.authRegisterTitle,
        onPressed: () {
          final email = _email.text.trim();
          unawaited(
            context.push(
              email.isEmpty
                  ? Routes.register
                  : Routes.withEmail(Routes.register, email),
            ),
          );
        },
      ),
      title: l10n.authLoginTitle,
      subtitle: l10n.authWelcomeSubtitle,
      children: [
        if (roleBlocked) FormError(l10n.errWebOnlyRole),
        const SocialLoginButtons(),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            textInputAction: TextInputAction.go,
            decoration: InputDecoration(labelText: l10n.authEmail),
            validator: AuthValidators(l10n).email,
            onFieldSubmitted: (_) => _continue(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _continue, child: Text(l10n.authContinue)),
      ],
    );
  }
}
