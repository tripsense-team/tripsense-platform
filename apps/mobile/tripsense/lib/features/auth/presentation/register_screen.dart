import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ui/empty_art.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_form_support.dart';
import 'social_login_buttons.dart';

/// First step of signing up: a provider button, or an email that leads to
/// [Routes.registerPassword].
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.push(
        Routes.withEmail(Routes.registerPassword, _email.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthFormPage(
      showBack: true,
      // The drawing is 168x128; twice that fills the space without crowding.
      art: Transform.scale(
        scale: 1.6,
        child: const EmptyArt(EmptyArtKind.trips),
      ),
      title: l10n.authRegisterTitle,
      subtitle: l10n.authWelcomeSubtitle,
      footer: AuthSwitchLink(
        prompt: l10n.authHaveAccount,
        action: l10n.authLoginTitle,
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(Routes.login),
      ),
      children: [
        const SocialLoginButtons(),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.newUsername],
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
