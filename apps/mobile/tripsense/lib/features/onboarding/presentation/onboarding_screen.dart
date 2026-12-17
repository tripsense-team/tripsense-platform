import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/brand.dart';
import '../../../core/ui/failure_message.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/onboarding_catalog.dart';
import 'onboarding_controller.dart';
import 'onboarding_steps.dart';
import 'option_labels.dart';

/// First-run wizard (web: `(main)/onboarding`). Required before the app.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: state.loading
            ? const LoadingView()
            : state.loadFailure != null
            ? ErrorView(
                error: state.loadFailure!,
                onRetry: controller.retryLoad,
              )
            : _Wizard(state: state, controller: controller),
      ),
    );
  }
}

class _Wizard extends StatelessWidget {
  const _Wizard({required this.state, required this.controller});

  final OnboardingState state;
  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final copy = stepCopy(l10n, state.step);

    return Column(
      // Stretch so narrow steps stay left-aligned instead of being centered.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(state: state, controller: controller),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(state.step),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xl,
              AppSpacing.page,
              AppSpacing.page,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(copy.title, style: theme.textTheme.headlineMedium),
                if (copy.subtitle.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    copy.subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.colors.mutedForeground,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                _StepBody(step: state.step),
              ],
            ),
          ),
        ),
        _BottomBar(state: state, controller: controller),
      ],
    );
  }
}

class _StepBody extends StatelessWidget {
  const _StepBody({required this.step});

  final OnboardingStep step;

  @override
  Widget build(BuildContext context) => switch (step) {
    OnboardingStep.name => const NameStep(),
    OnboardingStep.homeCity => const HomeCityStep(),
    OnboardingStep.visited ||
    OnboardingStep.bucketList => PlacesStep(step: step),
    OnboardingStep.budget => const BudgetStep(),
    OnboardingStep.note => const NoteStep(),
    OnboardingStep.travelParty ||
    OnboardingStep.stay ||
    OnboardingStep.food ||
    OnboardingStep.activity => PreferenceStepView(
      preference: preferenceFor(step)!,
    ),
  };
}

/// Back arrow at the top-left with the progress bar (platform convention for
/// wizards); the bottom bar keeps only the primary action.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.state, required this.controller});

  final OnboardingState state;
  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final progress = (state.stepIndex + 1) / state.totalSteps;
    final labelStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.mutedForeground,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Fixed slot so the bar does not jump between steps.
              SizedBox(
                width: 48,
                height: 48,
                child: state.stepIndex > 0
                    ? IconButton(
                        key: const Key('onboarding-back'),
                        tooltip: l10n.commonBack,
                        onPressed: state.saving ? null : controller.back,
                        icon: const Icon(AppIcons.arrowLeft),
                      )
                    : null,
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: colors.primary,
                    backgroundColor: colors.muted,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            // Lines up with the page content below.
            padding: const EdgeInsets.only(
              left: AppSpacing.page - AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.onbProgress(state.stepIndex + 1, state.totalSteps),
                      key: const Key('onboarding-progress'),
                      style: labelStyle,
                    ),
                  ),
                  // The wizard gates the whole app, so someone who signed in
                  // with the wrong account needs a way out of it.
                  if (state.stepIndex == 0)
                    Consumer(
                      builder: (context, ref, _) => TextButton(
                        key: const Key('onboarding-logout'),
                        onPressed: state.saving
                            ? null
                            : () => ref
                                  .read(sessionControllerProvider.notifier)
                                  .logout(),
                        child: Text(l10n.commonLogout),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary action pinned to the bottom.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state, required this.controller});

  final OnboardingState state;
  final OnboardingController controller;

  String? _message(AppLocalizations l10n) {
    if (state.issue == OnboardingIssue.validation) {
      return l10n.onbValidationFailed;
    }
    final failure = state.failure;
    return failure == null ? null : failureMessage(l10n, failure);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final message = _message(l10n);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: KeyedSubtree(
                key: const Key('onboarding-error'),
                child: InlineAlert(message),
              ),
            ),
          FilledButton(
            key: const Key('onboarding-continue'),
            onPressed: state.canContinue ? controller.next : null,
            child: state.saving
                ? SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: colors.primaryForeground,
                    ),
                  )
                : Text(state.isLastStep ? l10n.onbFinish : l10n.commonContinue),
          ),
          if (state.step.isOptional && !state.saving)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: TextButton(
                key: const Key('onboarding-skip'),
                onPressed: controller.skip,
                child: Text(
                  l10n.onbSkip,
                  style: TextStyle(color: colors.mutedForeground),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
