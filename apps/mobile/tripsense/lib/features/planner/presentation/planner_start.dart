import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/destination_cover.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/widgets/place_card.dart';
import '../domain/planner.dart';
import 'planner_controller.dart';

/// Destination picked on the start page. A provider, so Explore can open the
/// planner with its city already chosen.
class PlannerDestination extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? destination) => state = destination;
}

final plannerDestinationProvider =
    NotifierProvider<PlannerDestination, String?>(PlannerDestination.new);

const _destinations = [
  'Đà Nẵng',
  'Hà Nội',
  'Hội An',
  'Đà Lạt',
  'Phú Quốc',
  'TP. Hồ Chí Minh',
];
const _dayChoices = [2, 3, 4, 5, 7];

/// First screen of the planner: four taps build the request, so nobody has to
/// know how to prompt. Free text stays available in the composer below.
class PlannerStart extends ConsumerStatefulWidget {
  const PlannerStart({
    super.key,
    required this.onSend,
    required this.onOpenChat,
    required this.onSeeAll,
  });

  final void Function(String) onSend;
  final void Function(PlannerChat) onOpenChat;
  final VoidCallback onSeeAll;

  @override
  ConsumerState<PlannerStart> createState() => _PlannerStartState();
}

class _PlannerStartState extends ConsumerState<PlannerStart> {
  int _days = 3;
  String? _who;
  String? _budget;

  Future<void> _otherPlace() async {
    final typed = await showDialog<String>(
      context: context,
      builder: (_) => const _DestinationDialog(),
    );
    if (typed == null || typed.trim().isEmpty || !mounted) return;
    ref.read(plannerDestinationProvider.notifier).select(typed.trim());
  }

  void _submit(String place) {
    final l10n = AppLocalizations.of(context);
    final prompt = [
      l10n.plannerPrompt(_days, place),
      if (_who != null) l10n.plannerPromptWho(_who!),
      if (_budget != null) l10n.plannerPromptBudget(_budget!),
    ].join(' ');
    ref.read(plannerDestinationProvider.notifier).select(null);
    widget.onSend(prompt);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final destination = ref.watch(plannerDestinationProvider);
    final recent = ref.watch(plannerChatsProvider).value ?? const [];

    Widget question(String title, {bool optional = false}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          if (optional)
            Text(
              l10n.plannerOptional,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
        ],
      ),
    );

    Widget choices(
      List<String> options,
      String? current,
      ValueChanged<String?> onChanged,
    ) => Wrap(
      spacing: AppSpacing.sm,
      children: [
        for (final option in options)
          AppChip(
            label: Text(option),
            selected: option == current,
            onSelected: (on) => onChanged(on ? option : null),
          ),
      ],
    );

    final suggestions = [
      l10n.plannerSuggestion1,
      l10n.plannerSuggestion2,
      l10n.plannerSuggestion3,
    ];

    return SingleChildScrollView(
      key: const Key('planner-start'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.plannerWelcomeTitle, style: theme.textTheme.displayLarge),
          question(l10n.plannerFieldWhere),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final city in {..._destinations, ?destination})
                AppChip(
                  key: Key('planner-place-$city'),
                  label: Text(city),
                  selected: city == destination,
                  onSelected: (on) => ref
                      .read(plannerDestinationProvider.notifier)
                      .select(on ? city : null),
                ),
              AppChip(
                key: const Key('planner-place-other'),
                avatar: const Icon(AppIcons.plus),
                label: Text(l10n.plannerOtherPlace),
                onSelected: (_) => _otherPlace(),
              ),
            ],
          ),
          question(l10n.plannerFieldDays),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final n in _dayChoices)
                AppChip(
                  key: Key('planner-days-$n'),
                  label: Text(l10n.plannerDaysCount(n)),
                  selected: n == _days,
                  onSelected: (_) => setState(() => _days = n),
                ),
            ],
          ),
          question(l10n.plannerFieldWho, optional: true),
          choices(
            [
              l10n.plannerWhoSolo,
              l10n.plannerWhoCouple,
              l10n.plannerWhoFamily,
              l10n.plannerWhoFriends,
            ],
            _who,
            (value) => setState(() => _who = value),
          ),
          question(l10n.plannerFieldBudget, optional: true),
          choices(
            [
              l10n.plannerBudgetLow,
              l10n.plannerBudgetMid,
              l10n.plannerBudgetHigh,
            ],
            _budget,
            (value) => setState(() => _budget = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('planner-start-submit'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: destination == null ? null : () => _submit(destination),
            child: Text(
              destination == null
                  ? l10n.plannerStartPickFirst
                  : l10n.plannerStartCta,
            ),
          ),
          if (recent.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.plannerRecent,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  key: const Key('planner-see-all'),
                  onPressed: widget.onSeeAll,
                  child: Text(l10n.plannerSeeAll),
                ),
              ],
            ),
            for (final chat in recent.take(3))
              AppListTile(
                key: Key('planner-recent-${chat.id}'),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                leading: Icon(
                  chat.tripId == null
                      ? AppIcons.chatCircle
                      : AppIcons.suitcaseRolling,
                ),
                title: Text(
                  chat.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(chat.updatedAt),
                ),
                onTap: () => widget.onOpenChat(chat),
              ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.plannerTryThese, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < suggestions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                key: Key('planner-suggestion-$i'),
                onTap: () => widget.onSend(suggestions[i]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 112,
                      child: destinationAsset(suggestions[i]) == null
                          ? PlaceArt(
                              place: Place(
                                id: suggestions[i],
                                name: suggestions[i],
                                categories: const ['beach'],
                              ),
                            )
                          : Image.asset(
                              destinationAsset(suggestions[i])!,
                              fit: BoxFit.cover,
                              cacheWidth: 900,
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        suggestions[i],
                        style: theme.textTheme.titleSmall,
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
