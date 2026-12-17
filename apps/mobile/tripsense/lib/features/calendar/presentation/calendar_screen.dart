import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/domain/trips.dart';
import '../../trips/presentation/trip_labels.dart';
import '../domain/calendar_model.dart';
import 'calendar_controller.dart';

/// Month calendar of all trips; picking a day lists its trips and plans.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trips = ref.watch(calendarTripsProvider);
    final notifier = ref.read(calendarTripsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.calendarTitle),
        actions: [
          TextButton(
            key: const Key('calendar-today'),
            onPressed: () {
              ref.read(calendarMonthProvider.notifier).today();
              ref
                  .read(calendarSelectedDayProvider.notifier)
                  .select(DateTime.now());
            },
            child: Text(l10n.calendarToday),
          ),
        ],
      ),
      body: trips.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: notifier.refresh),
        data: (list) => RefreshIndicator(
          onRefresh: notifier.refresh,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              PageBanner(
                art: EmptyArtKind.route,
                title: l10n.calendarBannerTitle,
                body: l10n.calendarBannerBody,
              ),
              const SizedBox(height: AppSpacing.md),
              _MonthGrid(trips: list),
              const SizedBox(height: AppSpacing.xl),
              _DayAgenda(trips: list),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends ConsumerWidget {
  const _MonthGrid({required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final locale = Localizations.localeOf(context).toString();
    final month = ref.watch(calendarMonthProvider);
    final selected = ref.watch(calendarSelectedDayProvider);
    final busy = busyDaysOfMonth(trips, month);
    final today = dateOnly(DateTime.now());
    // 2024-01-01 was a Monday: a stable source of localized weekday names.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale).format(DateTime(2024, 1, 1 + i)),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                color: colors.brandSoft,
              ),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('calendar-prev'),
                    style: IconButton.styleFrom(backgroundColor: colors.card),
                    tooltip: l10n.calendarPrevMonth,
                    onPressed: () =>
                        ref.read(calendarMonthProvider.notifier).shift(-1),
                    icon: const Icon(AppIcons.caretLeft),
                  ),
                  Expanded(
                    child: Text(
                      toBeginningOfSentenceCase(
                        DateFormat.yMMMM(locale).format(month),
                      ),
                      key: const Key('calendar-month'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('calendar-next'),
                    style: IconButton.styleFrom(backgroundColor: colors.card),
                    tooltip: l10n.calendarNextMonth,
                    onPressed: () =>
                        ref.read(calendarMonthProvider.notifier).shift(1),
                    icon: const Icon(AppIcons.caretRight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final w in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final week in _weeks(monthCells(month)))
              Row(
                children: [
                  for (final day in week)
                    Expanded(
                      child: day == null
                          ? const SizedBox(height: 48)
                          : _DayCell(
                              day: day,
                              isToday: sameDay(day, today),
                              isSelected: sameDay(day, selected),
                              hasTrip: busy.contains(day.day),
                            ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static List<List<DateTime?>> _weeks(List<DateTime?> cells) => [
    for (var i = 0; i < cells.length; i += 7) cells.sublist(i, i + 7),
  ];
}

class _DayCell extends ConsumerWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.hasTrip,
  });

  final DateTime day;
  final bool isToday;
  final bool isSelected;
  final bool hasTrip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final fill = isSelected
        ? colors.brandText
        : hasTrip
        ? colors.brandSoft
        : Colors.transparent;
    final textColor = isSelected ? Colors.white : colors.foreground;

    return Semantics(
      button: true,
      selected: isSelected,
      label: DateFormat.yMMMMd(
        Localizations.localeOf(context).toString(),
      ).format(day),
      child: InkWell(
        key: Key('calendar-day-${formatDay(day)}'),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => ref.read(calendarSelectedDayProvider.notifier).select(day),
        child: SizedBox(
          height: 48,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(color: colors.brandText, width: 1.5)
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${day.day}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                      fontWeight: isSelected || isToday
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  if (hasTrip)
                    Container(
                      key: Key('calendar-dot-${formatDay(day)}'),
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : colors.brandText,
                        shape: BoxShape.circle,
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

class _DayAgenda extends ConsumerWidget {
  const _DayAgenda({required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final day = ref.watch(calendarSelectedDayProvider);
    final locale = Localizations.localeOf(context).toString();
    final onDay = tripsOnDay(trips, day);
    final entries = ref.watch(calendarEntriesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          toBeginningOfSentenceCase(DateFormat.MMMMEEEEd(locale).format(day)),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (onDay.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.muted,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              children: [
                const EmptyArt(EmptyArtKind.route, width: 112, stroke: 3),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.calendarNothingToday,
                  key: const Key('calendar-empty'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          // An empty day still points at what is coming up next.
          if (_upcoming(trips).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.calendarUpcoming, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final trip in _upcoming(trips))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _TripRow(trip: trip),
              ),
          ],
        ] else ...[
          Text(
            l10n.calendarTripsOnDay,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final trip in onDay)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _TripRow(trip: trip),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.calendarPlansOnDay,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          entries.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: LoadingView(),
            ),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(calendarEntriesProvider),
            ),
            data: (list) => list.isEmpty
                ? Text(
                    l10n.calendarNothingToday,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  )
                : Column(
                    children: [
                      for (final e in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _EntryRow(entry: e),
                        ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}

/// Up to three trips that start today or later, soonest first.
List<Trip> _upcoming(List<Trip> trips) {
  final today = dateOnly(DateTime.now());
  final dated = [
    for (final t in trips)
      if (DateTime.tryParse(t.startDate) case final start?
          when !dateOnly(start).isBefore(today))
        (start, t),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final e in dated.take(3)) e.$2];
}

class _TripRow extends StatelessWidget {
  const _TripRow({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        key: Key('calendar-trip-${trip.id}'),
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push(Routes.trip(trip.id), extra: trip),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.brandSoft,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Icon(AppIcons.suitcaseRolling, color: colors.brandText),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // Two short lines so the dates survive a larger system font.
                    Text(
                      trip.destinationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                    Text(
                      formatTripRange(context, trip),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              TripChip(
                label: displayStatusLabel(l10n, trip.displayStatus),
                color: statusColor(colors, trip.displayStatus),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final CalendarEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final time = entry.item.startTime;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      onTap: () => context.push(Routes.trip(entry.trip.id), extra: entry.trip),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              child: Text(
                time == null
                    ? l10n.calendarAllDay
                    : (time.length >= 5 ? time.substring(0, 5) : time),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.item.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: entry.item.status == ItineraryItemStatus.done
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  Text(
                    entry.trip.name,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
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
