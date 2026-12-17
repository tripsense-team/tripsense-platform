import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/brand.dart';
import '../../../core/ui/app_loader.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import 'intro_controller.dart';

/// The first screen of a cold start: the three destination photos fly in and
/// the name appears under them. It stays up until that has played and the
/// session has been restored, and offers a retry when the server is away.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Without an intro to play, everything is already in place.
    value: ref.read(introProvider) == IntroPhase.playing ? 0 : 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (ref.read(introProvider) == IntroPhase.playing) _play();
  }

  Future<void> _play() async {
    final reduced = MediaQuery.disableAnimationsOf(context);
    // Decoded first, or a photo would pop in halfway through its flight.
    await Future.wait([
      for (final asset in PhotoCollage.assets)
        precacheImage(PhotoCollage.imageFor(asset), context),
    ]);
    if (!mounted) return;
    if (reduced) {
      _controller.value = 1;
    } else {
      _controller.duration = ref.read(introProvider.notifier).duration;
      try {
        await _controller.forward().orCancel;
      } on TickerCanceled {
        // Skipped by a tap, or the screen went away.
        return;
      }
    }
    _finish();
  }

  Future<void> _skip() async {
    if (ref.read(introProvider) != IntroPhase.playing) return;
    try {
      await _controller
          .animateTo(1, duration: const Duration(milliseconds: 260))
          .orCancel;
    } on TickerCanceled {
      return;
    }
    _finish();
  }

  void _finish() {
    if (mounted) ref.read(introProvider.notifier).finish();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(sessionControllerProvider) is SessionOffline;
    final playing = ref.watch(introProvider) == IntroPhase.playing;
    final name = l10n.appName;

    double phase(double from, double to) => Curves.easeOutCubic.transform(
      ((_controller.value - from) / (to - from)).clamp(0.0, 1.0),
    );

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: playing ? _skip : null,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    PhotoCollage(height: 250, progress: _controller),
                    const SizedBox(height: AppSpacing.xxl),
                    Semantics(
                      header: true,
                      label: name,
                      excludeSemantics: true,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // One letter after another, each rising into place.
                              for (var i = 0; i < name.length; i++)
                                _Rising(
                                  t: phase(0.42 + i * 0.032, 0.62 + i * 0.032),
                                  child: Text(
                                    name[i],
                                    style: theme.textTheme.displayLarge,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) =>
                          _Rising(t: phase(0.74, 0.96), child: child!),
                      child: Text(
                        l10n.introTagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    // Always takes its space, so nothing jumps when it shows.
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: offline && !playing
                          ? Column(
                              children: [
                                Text(
                                  l10n.errNetwork,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                FilledButton(
                                  key: const Key('startup-retry'),
                                  onPressed: () => ref
                                      .read(sessionControllerProvider.notifier)
                                      .retryRestore(),
                                  child: Text(l10n.commonRetry),
                                ),
                                TextButton(
                                  key: const Key('startup-sign-in'),
                                  onPressed: () => ref
                                      .read(sessionControllerProvider.notifier)
                                      .giveUpRestore(),
                                  child: Text(l10n.startupSignInInstead),
                                ),
                              ],
                            )
                          : playing
                          ? null
                          : const Center(child: DelayedLoader()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rising extends StatelessWidget {
  const _Rising({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: t,
    child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: child),
  );
}
