import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/social_sign_in.dart';
import 'auth_form_support.dart';
import 'session_controller.dart';

/// On iOS "Continue with Apple", then "Continue with Google", then an "or"
/// divider before the email form. Signing in flips the session, so the router
/// leaves this screen.
class SocialLoginButtons extends ConsumerStatefulWidget {
  const SocialLoginButtons({super.key});

  @override
  ConsumerState<SocialLoginButtons> createState() => _SocialLoginButtonsState();
}

class _SocialLoginButtonsState extends ConsumerState<SocialLoginButtons> {
  bool _busy = false;
  String? _error;

  Future<void> _run(String provider, Future<bool> Function() action) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AppFailure catch (failure) {
      if (mounted) {
        // There is no session yet, so a 401 here never means one expired.
        setState(
          () => _error = switch (failure.type) {
            AppFailureType.unauthorized => l10n.authSocialRejected(provider),
            AppFailureType.conflict => l10n.authSocialEmailTaken,
            _ => failureMessage(l10n, failure),
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final social = ref.watch(socialSignInProvider);
    final config = ref.watch(appConfigProvider);
    final googleReady =
        config.googleServerClientId.isNotEmpty &&
        (defaultTargetPlatform != TargetPlatform.iOS ||
            config.googleIosClientId.isNotEmpty);
    final session = ref.read(sessionControllerProvider.notifier);
    if (!googleReady && !social.appleAvailable) return const SizedBox.shrink();

    final divider = Row(
      children: [
        Expanded(child: Divider(color: colors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            l10n.authOr,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.mutedForeground),
          ),
        ),
        Expanded(child: Divider(color: colors.border)),
      ],
    );
    final apple = !social.appleAvailable
        ? null
        : _SocialButton(
            key: const Key('apple-sign-in'),
            label: l10n.authContinueWithApple,
            logo: Icon(Icons.apple, size: 26, color: colors.background),
            fill: colors.foreground,
            textColor: colors.background,
            onTap: _busy ? null : () => _run('Apple', session.loginWithApple),
          );
    final google = !googleReady
        ? null
        : _SocialButton(
            key: const Key('google-sign-in'),
            label: l10n.authContinueWithGoogle,
            logo: const _GoogleLogo(size: 22),
            fill: colors.card,
            textColor: colors.foreground,
            borderColor: colors.input,
            onTap: _busy ? null : () => _run('Google', session.loginWithGoogle),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormError(_error),
        ...() {
          final buttons = [?apple, ?google];
          return [
            for (final (i, button) in buttons.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              button,
            ],
          ];
        }(),
        const SizedBox(height: AppSpacing.lg),
        divider,
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// Full-width pill: the logo sits at the left edge, the label stays centred.
class _SocialButton extends StatelessWidget {
  const _SocialButton({
    super.key,
    required this.label,
    required this.logo,
    required this.fill,
    required this.textColor,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final Widget logo;
  final Color fill;
  final Color textColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!, width: 1.2),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: Material(
          color: fill,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox(
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(left: 22, child: logo),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 52),
                    child: _text(context, label),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _text(BuildContext context, String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      color: textColor,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// The four-colour Google "G", drawn so no image asset is needed.
class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GoogleLogoPainter());
}

class _GoogleLogoPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _red = Color(0xFFEA4335);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.22;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - stroke / 2,
    );
    double rad(double deg) => deg * math.pi / 180;
    void arc(Color color, double from, double to) => canvas.drawArc(
      rect,
      rad(from),
      rad(to - from),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    // Angles run clockwise from 3 o'clock; the gap of the G is upper right.
    arc(_red, 222, 312);
    arc(_yellow, 142, 222);
    arc(_green, 50, 142);
    arc(_blue, 0, 50);
    // The bar of the G.
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5,
        size.height * 0.5 - stroke / 2,
        size.width * 0.5,
        stroke,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter oldDelegate) => false;
}
