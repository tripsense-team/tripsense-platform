import 'package:flutter/material.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../core/format/formatters.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../trips/presentation/trip_labels.dart';
import '../../domain/community.dart';

/// Day by day stops of a shared trip, used both before publishing (the
/// author's preview) and on the published post.
class SharedItineraryView extends StatelessWidget {
  const SharedItineraryView({super.key, required this.days});

  final List<SharedTripDay> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.mutedForeground,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in days)
          Container(
            key: Key('shared-day-${day.number}'),
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.tripDetailDay(day.number),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (day.date case final date?)
                      Text(formatDateRange(context, date, date), style: muted),
                  ],
                ),
                if (day.stops.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(l10n.tripDayEmpty, style: muted),
                  ),
                for (final stop in day.stops)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.muted,
                          ),
                          child: Icon(
                            itemTypeIcon(stop.type),
                            size: 18,
                            semanticLabel: itemTypeLabel(l10n, stop.type),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stop.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (stop.placeName != null &&
                                  stop.placeName != stop.title)
                                Text(stop.placeName!, style: muted),
                              if (stop.startTime != null)
                                Text(
                                  stop.endTime == null
                                      ? stop.startTime!
                                      : '${stop.startTime} - ${stop.endTime}',
                                  style: muted,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
