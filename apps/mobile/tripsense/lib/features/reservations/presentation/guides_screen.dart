import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../onboarding/presentation/vnd_input_formatter.dart'
    show VndInputFormatter, digitsOf;
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

class GuidesScreen extends ConsumerStatefulWidget {
  const GuidesScreen({super.key});

  @override
  ConsumerState<GuidesScreen> createState() => _GuidesScreenState();
}

class _GuidesScreenState extends ConsumerState<GuidesScreen> {
  GuideFilter _filter = const GuideFilter();

  Widget _filterRow(
    String label,
    List<TaxonomyItem> items,
    String? selected,
    ValueChanged<String?> onSelect,
    bool vi,
  ) => items.isEmpty
      ? const SizedBox.shrink()
      : SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: Center(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.colors.mutedForeground,
                    ),
                  ),
                ),
              ),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: AppChip(
                    key: Key('guide-filter-${item.id}'),
                    label: Text(item.label(vi)),
                    selected: selected == item.id,
                    onSelected: (on) => onSelect(on ? item.id : null),
                  ),
                ),
            ],
          ),
        );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final taxonomy = ref.watch(guideTaxonomyProvider).value;
    final async = ref.watch(guidesProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.guidesTitle),
        actions: [
          // With large text the label would push the screen title out.
          if (MediaQuery.textScalerOf(context).scale(14) > 16)
            IconButton(
              key: const Key('guides-my-requests'),
              tooltip: l10n.guidesMyRequests,
              onPressed: () => context.push(Routes.guideInquiries),
              icon: const Icon(AppIcons.receipt),
            )
          else
            TextButton(
              key: const Key('guides-my-requests'),
              onPressed: () => context.push(Routes.guideInquiries),
              child: Text(l10n.guidesMyRequests),
            ),
        ],
      ),
      body: Column(
        children: [
          if (taxonomy != null) ...[
            _filterRow(
              l10n.guidesArea,
              taxonomy.areas,
              _filter.areaId,
              (v) => setState(
                () => _filter = GuideFilter(
                  areaId: v,
                  topicId: _filter.topicId,
                  language: _filter.language,
                ),
              ),
              vi,
            ),
            _filterRow(
              l10n.guidesTopic,
              taxonomy.topics,
              _filter.topicId,
              (v) => setState(
                () => _filter = GuideFilter(
                  areaId: _filter.areaId,
                  topicId: v,
                  language: _filter.language,
                ),
              ),
              vi,
            ),
          ],
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(guidesProvider(_filter));
                await ref
                    .read(guidesProvider(_filter).future)
                    .catchError((_) => <GuideProfile>[]);
              },
              child: async.when(
                loading: () => const LoadingView(),
                error: (e, _) => ListView(
                  children: [
                    ErrorView(
                      error: e,
                      onRetry: () => ref.invalidate(guidesProvider(_filter)),
                    ),
                  ],
                ),
                data: (items) => items.isEmpty
                    ? ListView(
                        children: [
                          const SizedBox(height: AppSpacing.xxl),
                          EmptyView(
                            message: l10n.guidesNone,
                            icon: AppIcons.personSimpleHike,
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.page),
                        children: [
                          for (final g in items)
                            ReservationCard(
                              key: Key('guide-${g.businessId}'),
                              onTap: () =>
                                  context.push(Routes.guide(g.businessId)),
                              child: ServiceRow(
                                icon: AppIcons.personSimpleHike,
                                children: [
                                  Text(
                                    g.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (g.bio != null)
                                    Text(
                                      g.bio!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  if (g.yearsExperience != null)
                                    Text(
                                      l10n.guidesExperience(g.yearsExperience!),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color:
                                                context.colors.mutedForeground,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GuideDetailScreen extends ConsumerWidget {
  const GuideDetailScreen({super.key, required this.guideId});

  final String guideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(guideProvider(guideId));

    return Scaffold(
      appBar: AppBar(leading: linkBack(context), title: Text(l10n.guidesTitle)),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(guideProvider(guideId)),
        ),
        data: (g) => ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            DetailHeader(
              icon: AppIcons.personSimpleHike,
              title: g.name,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (g.yearsExperience != null)
                      Tag(l10n.guidesExperience(g.yearsExperience!)),
                    for (final language in g.languages)
                      Tag(language.toUpperCase()),
                  ],
                ),
              ],
            ),
            if (g.bio != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(g.bio!, style: theme.textTheme.bodyLarge),
            ],
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.guidesPackages, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            for (final p in g.promotions)
              ReservationCard(
                key: Key('promotion-${p.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title, style: theme.textTheme.titleMedium),
                    if (p.summary != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          p.summary!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.colors.mutedForeground,
                          ),
                        ),
                      ),
                    if (p.priceAmount != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          _priceWithUnit(context, p.priceAmount!, p.priceUnit),
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      key: Key('request-${p.id}'),
                      onPressed: p.canRequest
                          ? () => showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              showDragHandle: true,
                              builder: (_) => InquiryFormSheet(
                                guideId: g.businessId,
                                promotion: p,
                              ),
                            )
                          : null,
                      child: Text(
                        p.canRequest ? l10n.guidesRequest : l10n.guidesPaused,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class InquiryFormSheet extends ConsumerStatefulWidget {
  const InquiryFormSheet({
    super.key,
    required this.guideId,
    required this.promotion,
  });

  final String guideId;
  final GuidePromotion promotion;

  @override
  ConsumerState<InquiryFormSheet> createState() => _InquiryFormSheetState();
}

class _InquiryFormSheetState extends ConsumerState<InquiryFormSheet> {
  final _goals = TextEditingController();
  final _notes = TextEditingController();
  final _minBudget = TextEditingController(text: '500.000');
  final _maxBudget = TextEditingController(text: '2.000.000');
  DateTimeRange _range = DateTimeRange(
    start: dateOnly(DateTime.now()).add(const Duration(days: 3)),
    end: dateOnly(DateTime.now()).add(const Duration(days: 4)),
  );
  int _adults = 2;
  int _children = 0;
  int _hours = 3;
  bool _invalid = false;
  bool _busy = false;

  @override
  void dispose() {
    _goals.dispose();
    _notes.dispose();
    _minBudget.dispose();
    _maxBudget.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    if (_goals.text.trim().isEmpty) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _busy = true);
    try {
      final inquiry = await ref
          .read(reservationsRepositoryProvider)
          .createInquiry(
            widget.guideId,
            GuideInquiryDraft(
              promotion: widget.promotion,
              dateFrom: _range.start,
              dateTo: _range.end,
              adults: _adults,
              children: _children,
              durationMinutes: _hours * 60,
              goals: _goals.text,
              supportNotes: _notes.text,
              minBudgetVnd: int.tryParse(digitsOf(_minBudget.text)),
              maxBudgetVnd: int.tryParse(digitsOf(_maxBudget.text)),
            ),
          );
      ref.invalidate(myInquiriesProvider);
      if (!mounted) return;
      final router = GoRouter.of(context);
      Navigator.pop(context);
      showTextSnack(context, l10n.inquirySent);
      unawaited(router.push(Routes.guideInquiry(inquiry.id)));
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showFailureSnack(context, e);
      }
    }
  }

  Widget _stepper(
    String label,
    int value,
    ValueChanged<int> onChanged, {
    int min = 0,
    int max = 30,
  }) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        tooltip: AppLocalizations.of(context).stepperDecrease(label),
        icon: const Icon(AppIcons.minusCircle),
        onPressed: value > min ? () => onChanged(value - 1) : null,
      ),
      SizedBox(width: 24, child: Center(child: Text('$value'))),
      IconButton(
        tooltip: AppLocalizations.of(context).stepperIncrease(label),
        icon: const Icon(AppIcons.plusCircle),
        onPressed: value < max ? () => onChanged(value + 1) : null,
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
              l10n.inquiryTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('inquiry-goals'),
              controller: _goals,
              minLines: 3,
              maxLines: 6,
              maxLength: 4000,
              decoration: InputDecoration(
                labelText: l10n.inquiryGoals,
                errorText: _invalid ? l10n.inquiryGoalsRequired : null,
              ),
            ),
            OutlinedButton.icon(
              key: const Key('inquiry-dates'),
              style: pickerFieldStyle(context),
              onPressed: _pickDates,
              icon: const Icon(AppIcons.calendarCheck),
              label: Text(formatDateRange(context, _range.start, _range.end)),
            ),
            _stepper(
              l10n.inquiryAdults,
              _adults,
              (v) => setState(() => _adults = v),
              min: 1,
            ),
            _stepper(
              l10n.inquiryChildren,
              _children,
              (v) => setState(() => _children = v),
            ),
            _stepper(
              l10n.inquiryDuration,
              _hours,
              (v) => setState(() => _hours = v),
              min: 1,
              max: 24,
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minBudget,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [VndInputFormatter()],
                    decoration: InputDecoration(
                      labelText: l10n.inquiryBudgetMin,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _maxBudget,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [VndInputFormatter()],
                    decoration: InputDecoration(
                      labelText: l10n.inquiryBudgetMax,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _notes,
              maxLength: 500,
              decoration: InputDecoration(labelText: l10n.inquirySupport),
            ),
            FilledButton(
              key: const Key('inquiry-send'),
              onPressed: _busy ? null : _send,
              child: Text(l10n.inquirySend),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class GuideInquiriesScreen extends ConsumerWidget {
  const GuideInquiriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(myInquiriesProvider);
    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.inquiryMyTitle),
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(myInquiriesProvider),
        ),
        data: (items) => items.isEmpty
            ? EmptyView(
                message: l10n.guideInquiriesEmpty,
                icon: AppIcons.clipboardText,
                actionLabel: l10n.guideInquiriesBrowse,
                onAction: () => context.go(Routes.guides),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  for (final i in items)
                    ReservationCard(
                      key: Key('inquiry-${i.id}'),
                      onTap: () => context.push(Routes.guideInquiry(i.id)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              i.goals ?? l10n.inquiryDetailTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          StatusPill(i.state),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class GuideInquiryDetailScreen extends ConsumerWidget {
  const GuideInquiryDetailScreen({super.key, required this.inquiryId});

  final String inquiryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(inquiryProvider(inquiryId));

    Future<void> withdraw(GuideInquiry i) async {
      final ok = await confirmDialog(
        context,
        title: l10n.inquiryWithdraw,
        confirmLabel: l10n.inquiryWithdraw,
        dismissLabel: l10n.briefKeep,
      );
      if (!ok) return;
      try {
        await ref.read(reservationsRepositoryProvider).withdrawInquiry(i);
        ref.invalidate(inquiryProvider(inquiryId));
        ref.invalidate(myInquiriesProvider);
      } on Object catch (e) {
        if (context.mounted) showFailureSnack(context, e);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.inquiryDetailTitle),
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(inquiryProvider(inquiryId)),
        ),
        data: (i) => ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            Align(alignment: Alignment.centerLeft, child: StatusPill(i.state)),
            const SizedBox(height: AppSpacing.md),
            if (i.goals != null) Text(i.goals!),
            if (i.dateFrom != null && i.dateTo != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(formatDateRange(context, i.dateFrom!, i.dateTo!)),
              ),
            for (final e in i.entries)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text('• $e'),
              ),
            if (i.canWithdraw)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: OutlinedButton(
                  key: const Key('inquiry-withdraw'),
                  onPressed: () => withdraw(i),
                  child: Text(l10n.inquiryWithdraw),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A price alone does not say whether it buys an hour or the whole day.
String _priceWithUnit(BuildContext context, num amount, String? unit) {
  final l10n = AppLocalizations.of(context);
  final price = formatVnd(context, amount);
  return switch (unit) {
    'HOUR' => l10n.pricePerHour(price),
    'DAY' => l10n.pricePerDay(price),
    'PERSON' => l10n.pricePerPerson(price),
    'GROUP' => l10n.pricePerGroup(price),
    _ => price,
  };
}
