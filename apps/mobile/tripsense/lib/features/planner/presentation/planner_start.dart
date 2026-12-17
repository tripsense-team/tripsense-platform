import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/empty_art.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../collections/presentation/collections_controller.dart';

/// Destination picked on the start page. A provider, so Explore can open the
/// planner with its city already chosen.
class PlannerDestination extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(signedInUserIdProvider);
    return null;
  }

  void select(String? destination) => state = destination;
}

final plannerDestinationProvider =
    NotifierProvider<PlannerDestination, String?>(PlannerDestination.new);

typedef PlannerIntake = ({int? days, String? who, String? budget});

/// The optional details picked beside the destination.
class PlannerIntakeController extends Notifier<PlannerIntake> {
  static const PlannerIntake _empty = (days: null, who: null, budget: null);

  @override
  PlannerIntake build() {
    ref.watch(signedInUserIdProvider);
    return _empty;
  }

  void setDays(int? days) =>
      state = (days: days, who: state.who, budget: state.budget);
  void setWho(String? who) =>
      state = (days: state.days, who: who, budget: state.budget);
  void setBudget(String? budget) =>
      state = (days: state.days, who: state.who, budget: budget);
  void clear() => state = _empty;
}

final plannerIntakeProvider =
    NotifierProvider<PlannerIntakeController, PlannerIntake>(
      PlannerIntakeController.new,
    );

/// The message to send: what was picked, followed by what was typed.
String plannerRequest(
  AppLocalizations l10n, {
  required String? destination,
  required PlannerIntake intake,
  required String typed,
}) {
  final days = intake.days;
  return [
    if (destination != null && days != null)
      l10n.plannerPrompt(days, destination)
    else if (destination != null)
      l10n.plannerPromptPlace(destination)
    else if (days != null)
      l10n.plannerPromptDays(days),
    if (intake.who != null) l10n.plannerPromptWho(intake.who!),
    if (intake.budget != null) l10n.plannerPromptBudget(intake.budget!),
    if (typed.trim().isNotEmpty) typed.trim(),
  ].join(' ');
}

const _destinations = [
  'Đà Nẵng',
  'Hà Nội',
  'Hội An',
  'Đà Lạt',
  'Phú Quốc',
  'TP. Hồ Chí Minh',
];
const _dayChoices = [2, 3, 4, 5, 7];

/// An empty conversation: the same greeting as the web, and the four trip
/// details as pills that open only when tapped.
class PlannerStart extends ConsumerWidget {
  const PlannerStart({super.key, required this.onAsk});

  /// Sends one of the suggested questions as it is.
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final destination = ref.watch(plannerDestinationProvider);
    final intake = ref.watch(plannerIntakeProvider);
    final notifier = ref.read(plannerIntakeProvider.notifier);
    final session = ref.watch(sessionControllerProvider);
    final name = session is SessionAuthenticated
        ? session.user.name?.trim().split(RegExp(r'\s+')).last
        : null;

    Future<void> pick(
      String title,
      List<String> options,
      String? current,
      ValueChanged<String?> onPicked, {
      String? otherLabel,
    }) async {
      FocusManager.instance.primaryFocus?.unfocus();
      final choice = await showModalBottomSheet<_Choice>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _ChoiceSheet(
          title: title,
          options: options,
          current: current,
          otherLabel: otherLabel,
        ),
      );
      if (choice == null || !context.mounted) return;
      if (!choice.other) return onPicked(choice.value);
      final typed = await showDialog<String>(
        context: context,
        builder: (_) => const _DestinationDialog(),
      );
      if (typed != null && typed.trim().isNotEmpty) onPicked(typed.trim());
    }

    Widget pill(
      String key,
      IconData icon,
      String label,
      String? value,
      VoidCallback onTap,
    ) => Expanded(
      child: _DetailTile(
        key: Key('planner-pick-$key'),
        icon: icon,
        label: value ?? label,
        selected: value != null,
        onTap: onTap,
      ),
    );

    final dayLabels = {
      for (final n in _dayChoices) l10n.plannerDaysCount(n): n,
    };
    final days = intake.days;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        key: const Key('planner-start'),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // With the keyboard up, the room goes to the question.
                if (constraints.maxHeight > 420) ...[
                  const EmptyArt(EmptyArtKind.chat, width: 148),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  name == null || name.isEmpty
                      ? l10n.plannerGreeting
                      : l10n.plannerGreetingName(name),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.plannerGreetingBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    pill(
                      'where',
                      AppIcons.mapPin,
                      l10n.plannerFieldWhere,
                      destination,
                      () => pick(
                        l10n.plannerFieldWhere,
                        {..._destinations, ?destination}.toList(),
                        destination,
                        ref.read(plannerDestinationProvider.notifier).select,
                        otherLabel: l10n.plannerOtherPlace,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    pill(
                      'days',
                      AppIcons.calendarDots,
                      l10n.plannerPillDays,
                      days == null ? null : l10n.plannerDaysCount(days),
                      () => pick(
                        l10n.plannerFieldDays,
                        dayLabels.keys.toList(),
                        days == null ? null : l10n.plannerDaysCount(days),
                        (label) => notifier.setDays(dayLabels[label]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    pill(
                      'who',
                      AppIcons.usersThree,
                      l10n.plannerPillWho,
                      intake.who,
                      () => pick(
                        l10n.plannerFieldWho,
                        [
                          l10n.plannerWhoSolo,
                          l10n.plannerWhoCouple,
                          l10n.plannerWhoFamily,
                          l10n.plannerWhoFriends,
                        ],
                        intake.who,
                        notifier.setWho,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    pill(
                      'budget',
                      AppIcons.wallet,
                      l10n.plannerFieldBudget,
                      intake.budget,
                      () => pick(
                        l10n.plannerFieldBudget,
                        [
                          l10n.plannerBudgetLow,
                          l10n.plannerBudgetMid,
                          l10n.plannerBudgetHigh,
                        ],
                        intake.budget,
                        notifier.setBudget,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.plannerStarterTitle,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
                for (final (i, question) in [
                  l10n.plannerStarter1,
                  l10n.plannerStarter2,
                  l10n.plannerStarter3,
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Material(
                      color: colors.brandSoft,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('planner-starter-$i'),
                        onTap: () => onAsk(question),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.sparkle,
                                size: 20,
                                color: colors.brandText,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  question,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Icon(
                                AppIcons.arrowRight,
                                size: 18,
                                color: colors.brandText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One trip detail to fill in, half a row wide.
class _DetailTile extends StatelessWidget {
  const _DetailTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.brandSoft : colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: selected ? colors.brandText : colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: colors.brandText),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the sheet closed with: a value, null to clear, or "type my own".
typedef _Choice = ({String? value, bool other});

class _ChoiceSheet extends StatelessWidget {
  const _ChoiceSheet({
    required this.title,
    required this.options,
    required this.current,
    this.otherLabel,
  });

  final String title;
  final List<String> options;
  final String? current;
  final String? otherLabel;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final option in options)
                AppChip(
                  key: Key('planner-option-$option'),
                  label: Text(option),
                  selected: option == current,
                  // Tapping the chosen one again takes it back.
                  onSelected: (on) => Navigator.pop<_Choice>(context, (
                    value: on ? option : null,
                    other: false,
                  )),
                ),
              if (otherLabel != null)
                AppChip(
                  key: const Key('planner-option-other'),
                  avatar: const Icon(AppIcons.plus),
                  label: Text(otherLabel!),
                  onSelected: (_) => Navigator.pop<_Choice>(context, (
                    value: null,
                    other: true,
                  )),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _DestinationDialog extends StatefulWidget {
  const _DestinationDialog();

  @override
  State<_DestinationDialog> createState() => _DestinationDialogState();
}

class _DestinationDialogState extends State<_DestinationDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: Text(l10n.plannerOtherPlace),
      content: TextField(
        key: const Key('planner-place-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 80,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: l10n.plannerOtherPlaceField,
          counterText: '',
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('planner-place-confirm'),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.commonAdd),
        ),
      ],
    );
  }
}
