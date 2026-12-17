import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/snack.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../onboarding/presentation/vnd_input_formatter.dart'
    show VndInputFormatter, digitsOf;
import '../data/planning_brief_repository.dart';

/// One-line summary of what the assistant knows about the trip being planned.
/// Opens a sheet to fill in the rest or to stop planning.
class PlanningBriefCard extends ConsumerWidget {
  const PlanningBriefCard({super.key, required this.chatId});

  final String chatId;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(planningBriefProvider(chatId));
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    PlanningBrief brief,
  ) async {
    final repo = ref.read(planningBriefRepositoryProvider);
    final result = await showModalBottomSheet<_SheetResult>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _BriefSheet(brief: brief),
    );
    if (result == null || !context.mounted) return;
    switch (result) {
      case _Save(:final patch):
        await _run(context, ref, () => repo.patch(chatId, brief, patch));
      case _Stop():
        final l10n = AppLocalizations.of(context);
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AppDialog(
            title: Text(l10n.briefStop),
            content: Text(l10n.briefStopBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.briefKeep),
              ),
              FilledButton(
                key: const Key('brief-stop-confirm'),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.briefStop),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
        await _run(context, ref, () => repo.cancel(chatId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brief = ref.watch(planningBriefProvider(chatId)).value;
    if (brief == null || !brief.isActive) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;

    final missing = [
      if (brief.destination == null) l10n.briefWhere,
      if (brief.startDate == null || brief.endDate == null) l10n.briefWhen,
      if (brief.adults == null) l10n.briefWho,
      if (!brief.flexibleBudget && brief.budgetAmount == null) l10n.briefBudget,
    ];
    final known = [
      ?brief.destination,
      if (brief.startDate != null && brief.endDate != null)
        formatDateRange(context, brief.startDate!, brief.endDate!),
      if (brief.adults != null)
        l10n.restaurantParties(brief.adults!, brief.children ?? 0),
      if (brief.flexibleBudget)
        l10n.briefBudgetFlexible
      else if (brief.budgetAmount != null)
        formatVnd(context, brief.budgetAmount!),
    ];

    return Padding(
      key: const Key('planning-brief'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('brief-edit'),
          onTap: () => _open(context, ref, brief),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(AppIcons.mapTrifold, size: 22, color: colors.brandText),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            known.isEmpty ? l10n.briefTitle : known.join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            missing.isEmpty
                                ? l10n.briefComplete
                                : l10n.briefMissing(missing.join(', ')),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (brief.status == 'CREATING_TRIP')
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  if (brief.canRetry)
                    TextButton(
                      key: const Key('brief-retry'),
                      onPressed: () => _run(
                        context,
                        ref,
                        () => ref
                            .read(planningBriefRepositoryProvider)
                            .retry(chatId),
                      ),
                      child: Text(l10n.commonRetry),
                    )
                  else
                    Text(
                      l10n.briefEdit,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.brandText,
                      ),
                    ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

sealed class _SheetResult {
  const _SheetResult();
}

class _Save extends _SheetResult {
  const _Save(this.patch);
  final PlanningBriefPatch patch;
}

class _Stop extends _SheetResult {
  const _Stop();
}

class _BriefSheet extends StatefulWidget {
  const _BriefSheet({required this.brief});

  final PlanningBrief brief;

  @override
  State<_BriefSheet> createState() => _BriefSheetState();
}

class _BriefSheetState extends State<_BriefSheet> {
  late final _destination = TextEditingController(
    text: widget.brief.destination ?? '',
  );
  late final _budget = TextEditingController(
    text: const VndInputFormatter()
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: widget.brief.budgetAmount?.round().toString() ?? '',
          ),
        )
        .text,
  );
  late DateTimeRange? _range =
      widget.brief.startDate == null || widget.brief.endDate == null
      ? null
      : DateTimeRange(
          start: widget.brief.startDate!,
          end: widget.brief.endDate!,
        );
  late int _adults = widget.brief.adults ?? 2;
  late int _children = widget.brief.children ?? 0;
  late bool _flexible = widget.brief.flexibleBudget;

  /// The steppers open on a default. Until the group is known or touched,
  /// saving must not tell the assistant that two adults are going.
  late bool _groupKnown = widget.brief.adults != null;

  @override
  void dispose() {
    _destination.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  Widget _stepper(
    String label,
    int value,
    ValueChanged<int> onChanged,
    int min,
  ) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        icon: const Icon(AppIcons.minusCircle),
        onPressed: value > min ? () => onChanged(value - 1) : null,
      ),
      SizedBox(width: 24, child: Center(child: Text('$value'))),
      IconButton(
        icon: const Icon(AppIcons.plusCircle),
        onPressed: value < 20 ? () => onChanged(value + 1) : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
        left: AppSpacing.page,
        right: AppSpacing.page,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.briefTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('brief-destination'),
              controller: _destination,
              decoration: InputDecoration(labelText: l10n.briefWhere),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('brief-dates'),
              style: pickerFieldStyle(context),
              onPressed: _pickDates,
              icon: const Icon(AppIcons.calendarCheck),
              label: Text(
                _range == null
                    ? l10n.tripFormPickDates
                    : formatDateRange(context, _range!.start, _range!.end),
              ),
            ),
            _stepper(
              l10n.inquiryAdults,
              _adults,
              (v) => setState(() {
                _adults = v;
                _groupKnown = true;
              }),
              1,
            ),
            _stepper(
              l10n.inquiryChildren,
              _children,
              (v) => setState(() {
                _children = v;
                _groupKnown = true;
              }),
              0,
            ),
            AppSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.briefBudgetFlexible),
              value: _flexible,
              onChanged: (v) => setState(() => _flexible = v),
            ),
            if (!_flexible)
              TextField(
                key: const Key('brief-budget'),
                controller: _budget,
                keyboardType: TextInputType.number,
                inputFormatters: const [VndInputFormatter()],
                decoration: InputDecoration(labelText: l10n.tripFormBudget),
              ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('brief-save'),
              onPressed: () => Navigator.pop<_SheetResult>(
                context,
                _Save(
                  PlanningBriefPatch(
                    destination: _destination.text,
                    startDate: _range?.start,
                    endDate: _range?.end,
                    adults: _groupKnown ? _adults : null,
                    children: _groupKnown ? _children : null,
                    budgetAmount: _flexible
                        ? null
                        : int.tryParse(digitsOf(_budget.text)),
                    flexibleBudget: _flexible,
                  ),
                ),
              ),
              child: Text(l10n.itemFormSave),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const Key('brief-cancel'),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.destructive,
                minimumSize: const Size(0, 48),
              ),
              onPressed: () =>
                  Navigator.pop<_SheetResult>(context, const _Stop()),
              child: Text(l10n.briefStop),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
