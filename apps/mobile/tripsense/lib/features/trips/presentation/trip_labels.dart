import 'package:flutter/material.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/format/formatters.dart' as fmt;
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/trips.dart';

String displayStatusLabel(AppLocalizations l10n, TripDisplayStatus status) =>
    switch (status) {
      TripDisplayStatus.draft => l10n.tripStatusDraft,
      TripDisplayStatus.upcoming => l10n.tripStatusUpcoming,
      TripDisplayStatus.ongoing => l10n.tripStatusOngoing,
      TripDisplayStatus.completed => l10n.tripStatusCompleted,
      TripDisplayStatus.cancelled => l10n.tripStatusCancelled,
      TripDisplayStatus.archived => l10n.tripStatusArchived,
    };

/// The order a traveler looks for trips in: what is happening now, then what
/// comes next (soonest first), then what is over (most recent first).
List<Trip> tripsInTravelOrder(List<Trip> trips, DateTime now) {
  final today =
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  int group(Trip t) {
    if (t.endDate.compareTo(today) < 0 ||
        t.displayStatus == TripDisplayStatus.cancelled ||
        t.displayStatus == TripDisplayStatus.archived) {
      return 2;
    }
    return t.startDate.compareTo(today) <= 0 ? 0 : 1;
  }

  return [...trips]..sort((a, b) {
    final ga = group(a);
    final byGroup = ga.compareTo(group(b));
    if (byGroup != 0) return byGroup;
    return ga == 2
        ? b.endDate.compareTo(a.endDate)
        : a.startDate.compareTo(b.startDate);
  });
}

String roleLabel(AppLocalizations l10n, TripMemberRole role) => switch (role) {
  TripMemberRole.owner => l10n.tripRoleOwner,
  TripMemberRole.editor => l10n.tripRoleEditor,
  TripMemberRole.viewer => l10n.tripRoleViewer,
};

String itemTypeLabel(AppLocalizations l10n, ItineraryItemType type) =>
    switch (type) {
      ItineraryItemType.place => l10n.tripItemTypePlace,
      ItineraryItemType.meal => l10n.tripItemTypeMeal,
      ItineraryItemType.hotel => l10n.tripItemTypeHotel,
      ItineraryItemType.flight => l10n.tripItemTypeFlight,
      ItineraryItemType.transfer => l10n.tripItemTypeTransfer,
      ItineraryItemType.activity => l10n.tripItemTypeActivity,
      ItineraryItemType.note => l10n.tripItemTypeNote,
    };

IconData itemTypeIcon(ItineraryItemType type) => switch (type) {
  ItineraryItemType.place => AppIcons.mapPin,
  ItineraryItemType.meal => AppIcons.forkKnife,
  ItineraryItemType.hotel => AppIcons.buildings,
  ItineraryItemType.flight => AppIcons.airplaneTilt,
  ItineraryItemType.transfer => AppIcons.bus,
  ItineraryItemType.activity => AppIcons.ticket,
  ItineraryItemType.note => AppIcons.note,
};

Color statusColor(AppColors colors, TripDisplayStatus status) =>
    switch (status) {
      TripDisplayStatus.ongoing => colors.emerald,
      TripDisplayStatus.upcoming => colors.blue,
      TripDisplayStatus.cancelled => colors.destructive,
      TripDisplayStatus.completed => colors.mutedForeground,
      TripDisplayStatus.archived => colors.mutedForeground,
      TripDisplayStatus.draft => colors.amber,
    };

/// `2026-12-24` -> `24/12/2026`; falls back to the raw text.
String formatDate(BuildContext context, String iso) {
  final date = DateTime.tryParse(iso);
  return date == null ? iso : fmt.formatDate(context, date);
}

/// "24 thg 12 – 26 thg 12, 2026"; a day trip is a single date.
String formatTripRange(BuildContext context, Trip trip) {
  final start = DateTime.tryParse(trip.startDate);
  final end = DateTime.tryParse(trip.endDate);
  if (start == null || end == null)
    return '${trip.startDate} – ${trip.endDate}';
  if (start == end) return fmt.formatDate(context, start);
  return start.year == end.year
      ? fmt.formatDateRange(context, start, end)
      : '${fmt.formatDate(context, start)} – ${fmt.formatDate(context, end)}';
}

String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// `07:30:00` -> `07:30`.
String shortTime(String? time) =>
    time == null || time.length < 5 ? (time ?? '') : time.substring(0, 5);

String timeOfDayWire(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}:00';

void showFailureSnack(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  final failure = error is AppFailure
      ? error
      : const AppFailure(type: AppFailureType.unknown);
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
}

/// Small rounded tag, e.g. the trip status.
class TripChip extends StatelessWidget {
  const TripChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
    ),
  );
}
