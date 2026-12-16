import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/color_tiles.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/presentation/item_places.dart';
import '../domain/planner.dart';
import 'planner_controller.dart';
import 'planner_widgets.dart';

/// The proposed itinerary day by day, where stops can be left out before it is
/// saved. Pops `true` when the user wants to ask the assistant for changes.
class ItineraryPreviewScreen extends ConsumerStatefulWidget {
  const ItineraryPreviewScreen({super.key, required this.proposal});

  final TripProposal proposal;

  @override
  ConsumerState<ItineraryPreviewScreen> createState() =>
      _ItineraryPreviewScreenState();
}

class _ItineraryPreviewScreenState
    extends ConsumerState<ItineraryPreviewScreen> {
  int _day = 0;
  final _skipped = <String>{};
  bool _busy = false;

  /// The server only takes stops that carry a key.
  List<String> get _keys => [
    for (final day in widget.proposal.days)
      for (final a in day.activities)
        if (a.itemKey.isNotEmpty) a.itemKey,
  ];

  Future<void> _apply() async {
    final chosen = [
      for (final key in _keys)
        if (!_skipped.contains(key)) key,
    ];
    final done = await applyProposal(
      context,
      ref,
      widget.proposal,
      // Everything chosen is the server's default, so nothing is listed.
      selectedItemKeys: _skipped.isEmpty ? null : chosen,
      onStart: () => setState(() => _busy = true),
    );
    if (!done && mounted) setState(() => _busy = false);
  }

  void _openTrip(String tripId) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(Routes.trip(tripId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    // Follows the chat, so a saved proposal shows as saved.
    final proposal =
        ref.watch(
          plannerControllerProvider.select(
            (s) => s.messages
                .expand((m) => m.proposals)
                .where((p) => p.id == widget.proposal.id)
                .lastOrNull,
          ),
        ) ??
        widget.proposal;
    final linked = ref.watch(
      plannerControllerProvider.select((s) => s.tripId != null),
    );
    final applied = proposal.status != ProposalStatus.pending;
    // A revision replaces whole days, so stops are not picked one by one.
    final replacing = proposal.changedDays.isNotEmpty;
    final days = proposal.days;
    final day = days.isEmpty ? null : days[_day.clamp(0, days.length - 1)];
    final total = _keys.length;
    final selected = total - _skipped.length;

    return Scaffold(
      key: const Key('itinerary-preview'),
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          proposal.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                for (final (i, d) in days.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: AppChip(
                      key: Key('preview-day-${d.dayNumber}'),
                      label: Text(l10n.tripDayLabel(d.dayNumber)),
                      selected: i == _day,
                      onSelected: (_) => setState(() => _day = i),
                    ),
                  ),
              ],
            ),
          ),
          if (day != null && day.theme.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                0,
              ),
              child: Text(
                l10n.plannerDayTitle(day.dayNumber, day.theme),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Expanded(
            child: ListView(
              // A new day starts at its first stop.
              key: ValueKey(_day),
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                if (day != null)
                  for (final (i, a) in day.activities.indexed)
                    _Stop(
                      activity: a,
                      number: i + 1,
                      destination: proposal.destination,
                      included: !_skipped.contains(a.itemKey),
                      onChanged:
                          applied || replacing || _busy || a.itemKey.isEmpty
                          ? null
                          : (value) => setState(
                              () => value
                                  ? _skipped.remove(a.itemKey)
                                  : _skipped.add(a.itemKey),
                            ),
                    ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.card,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        applied
                            ? l10n.plannerProposalApplied
                            : replacing
                            ? l10n.plannerDraftNotSaved
                            : l10n.plannerPreviewSelected(selected, total),
                        key: const Key('preview-count'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    if (applied && proposal.appliedTripId != null)
                      FilledButton.tonalIcon(
                        key: const Key('preview-open'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => _openTrip(proposal.appliedTripId!),
                        icon: const Icon(AppIcons.checkCircle),
                        label: Text(l10n.plannerOpenTrip),
                      )
                    else
                      FilledButton(
                        key: const Key('preview-apply'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed:
                            applied || _busy || (!replacing && selected == 0)
                            ? null
                            : _apply,
                        child: _busy && !applied
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                replacing
                                    ? l10n.plannerSaveChanges
                                    : linked
                                    ? l10n.plannerProposalAdd
                                    : l10n.plannerProposalCreate,
                              ),
                      ),
                    TextButton.icon(
                      key: const Key('preview-ask'),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(AppIcons.chatCircleDots),
                      label: Text(l10n.plannerPreviewAsk),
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

class _Stop extends ConsumerWidget {
  const _Stop({
    required this.activity,
    required this.number,
    required this.destination,
    required this.included,
    required this.onChanged,
  });

  static const _size = 72.0;

  final ProposalActivity activity;
  final int number;
  final String destination;
  final bool included;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final photo = ref
        .watch(
          itemPlaceProvider((
            placeRef: activity.placeId,
            name: activity.title.trim(),
            destination: destination.trim(),
            lat: null,
            lng: null,
          )),
        )
        .value
        ?.photoUrl;
    final fallback = Center(
      child: IconBadge(activityIcon(activity.category), size: 44),
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.mutedForeground,
    );
    final facts = [?activity.timeSlot, ?activity.estimatedCost].join(', ');

    return Opacity(
      opacity: included ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Material(
          color: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(color: colors.border),
          ),
          child: InkWell(
            key: Key('preview-stop-${activity.itemKey}'),
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: onChanged == null ? null : () => onChanged!(!included),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        child: SizedBox.square(
                          dimension: _size,
                          child: photo == null
                              ? ColoredBox(
                                  color: colors.secondary,
                                  child: fallback,
                                )
                              : CachedNetworkImage(
                                  imageUrl: photo,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 256,
                                  placeholder: (_, _) => fallback,
                                  errorWidget: (_, _, _) => fallback,
                                ),
                        ),
                      ),
                      Positioned(
                        left: -6,
                        top: -6,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: colors.primary,
                          child: Text(
                            '$number',
                            // Primary is light in the dark theme.
                            style: TextStyle(
                              color: colors.primaryForeground,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (facts.isNotEmpty)
                          Text(
                            facts,
                            style: muted?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (activity.address != null)
                          Text(
                            activity.address!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        if (activity.description != null)
                          Text(
                            activity.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  if (onChanged != null)
                    AppCheckbox(
                      key: Key('preview-check-${activity.itemKey}'),
                      value: included,
                      semanticLabel: activity.title,
                      onChanged: (value) => onChanged!(value ?? false),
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
