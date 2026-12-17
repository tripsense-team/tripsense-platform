import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/brand.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';

const minPasswordLength = 6;
const otpLength = 6;

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Field validators returning localized messages (null = valid).
class AuthValidators {
  const AuthValidators(this.l10n);
  final AppLocalizations l10n;

  String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return l10n.validationEmailRequired;
    return _emailPattern.hasMatch(text) ? null : l10n.validationEmail;
  }

  String? requiredPassword(String? value) =>
      (value == null || value.isEmpty) ? l10n.validationPasswordRequired : null;

  String? newPassword(String? value) =>
      (value ?? '').length >= minPasswordLength
      ? null
      : l10n.validationPasswordMin(minPasswordLength);

  String? otp(String? value) => RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
      ? null
      : l10n.validationOtp;
}

/// Shared busy/error handling for single-action auth forms.
mixin SubmitMixin<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  String? errorText;

  /// Validates, runs [action], and surfaces an [AppFailure] as [errorText].
  Future<void> submit(
    Future<void> Function() action, {
    String? unauthorizedMessage,
  }) async {
    if (busy || !(formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      busy = true;
      errorText = null;
    });
    try {
      await action();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => errorText = failureMessage(
          l10n,
          failure,
          unauthorized: unauthorizedMessage,
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// Common page chrome, in one of three shapes:
/// - [art]: logo in the bar, a picture taking the free space, the form at the
///   bottom of the screen (login, register).
/// - [centered]: logo in the bar, title and form centred vertically (a short
///   step of a flow).
/// - none of them: the title and form from the top.
/// [footer] sits at the bottom of the screen, or after the form when it is long.
class AuthFormPage extends StatelessWidget {
  const AuthFormPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.showBack = false,
    this.art,
    this.centered = false,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;
  final Widget? art;
  final bool centered;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final staged = art != null || centered;
    final align = art != null ? TextAlign.center : TextAlign.start;

    return Scaffold(
      // Back lives in a real app bar (system position), not beside the logo.
      appBar: showBack || staged
          ? AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              scrolledUnderElevation: 0,
              centerTitle: true,
              title: staged ? const BrandHeader(size: 28) : null,
              systemOverlayStyle: theme.brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              leading: showBack
                  ? BackButton(onPressed: () => Navigator.maybePop(context))
                  : null,
            )
          : null,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 488),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      showBack ? AppSpacing.sm : AppSpacing.lg,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (art != null)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                              ),
                              child: Center(child: art),
                            ),
                          ),
                        if (centered) const Spacer(flex: 2),
                        Text(
                          title,
                          textAlign: align,
                          style: theme.textTheme.headlineMedium,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            subtitle!,
                            textAlign: align,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        ...children,
                        if (centered) const Spacer(flex: 3),
                        if (footer != null) ...[
                          if (!staged) const Spacer(),
                          const SizedBox(height: AppSpacing.lg),
                          footer!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "No account? Create one" and its mirror on the register page.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(prompt),
      TextButton(
        onPressed: onPressed,
        child: Text(
          action,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    ],
  );
}

class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InlineAlert(message!),
    );
  }
}

/// Primary pill button that shows a spinner while [busy].
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    child: busy
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: context.colors.primaryForeground,
            ),
          )
        : Text(label),
  );
}

/// Password input with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.labelText,
    this.validator,
    this.autofillHints,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofocus = false,
  });

  final bool autofocus;
  final TextEditingController controller;
  final String labelText;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _obscure,
    autofocus: widget.autofocus,
    autofillHints: widget.autofillHints,
    textInputAction: widget.textInputAction,
    validator: widget.validator,
    onFieldSubmitted: widget.onFieldSubmitted,
    decoration: InputDecoration(
      labelText: widget.labelText,
      suffixIcon: IconButton(
        icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeSlash),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    ),
  );
}
