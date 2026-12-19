import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/format/formatters.dart' show formatVnd;
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_buttons.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/color_tiles.dart';
import '../../../core/ui/destination_cover.dart';
import '../../../core/ui/picture_header.dart';
import '../../../core/ui/plain_text.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/trips_repository_impl.dart';
import '../domain/trips.dart';
import 'add_item_sheet.dart';
import 'create_trip_screen.dart';
import 'item_thumb.dart';
import 'trip_clone.dart';
import 'trip_labels.dart';
import 'trip_members_sheet.dart';
import 'trips_controller.dart';
import 'trips_screen.dart' show TripCard;

enum _TripAction {
  edit,
  tools,
  clone,
  share,
  community,
  confirm,
  cancel,
  delete,
}

/// Trip header + itinerary by day. [initial] paints the header immediately
/// while the fresh trip loads.
class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId, this.initial});

  final String tripId;
  final Trip? initial;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _TripAction action,
    Trip trip,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(tripsControllerProvider.notifier);
    if (action == _TripAction.edit) {
      final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(builder: (_) => CreateTripScreen(trip: trip)),
      );
      if (saved == true) {
        ref
          ..invalidate(tripProvider(trip.id))
          ..invalidate(itineraryControllerProvider(trip.id))
          ..invalidate(tripsControllerProvider);
      }
      return;
    }
    if (action == _TripAction.tools) {
      await context.push(Routes.tripTools(trip.id));
      return;
    }
    if (action == _TripAction.clone) {
      try {
        final copy = await cloneTrip(
          ref.read(tripsRepositoryProvider),
          trip,
          name: '${trip.name} (2)',
        );
        ref.invalidate(tripsControllerProvider);
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.tripCloneDone)));
        await context.push(Routes.trip(copy.id), extra: copy);
      } on Object catch (e) {
        if (context.mounted) showFailureSnack(context, e);
      }
      return;
    }
    if (action == _TripAction.community) {
      await context.push(Routes.communityCompose, extra: trip);
      return;
    }
    if (action == _TripAction.share) {
      final days = ref.read(itineraryControllerProvider(trip.id)).value?.days;
      final buffer = StringBuffer(
        '${trip.name}, ${trip.destinationName}\n'
        '${formatTripRange(context, trip)}',
      );
      for (final day in days ?? const <ItineraryDay>[]) {
        buffer.write(
          '\n\n${l10n.tripDayLabel(day.dayNumber)}, ${formatDate(context, day.date)}',
        );
        for (final item in day.items) {
          final time = shortTime(item.startTime);
          buffer.write('\n${time.isEmpty ? '•' : time}  ${item.title}');
        }
      }
      // An iPad shows the share sheet as a popover and needs an anchor.
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text: buffer.toString(),
          subject: trip.name,
          sharePositionOrigin: box == null || !box.hasSize
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      return;
    }
    try {
      switch (action) {
        case _TripAction.edit ||
            _TripAction.tools ||
            _TripAction.clone ||
            _TripAction.share ||
            _TripAction.community:
          return;
        case _TripAction.delete:
          final ok = await _confirm(
            context,
            l10n.tripDelete,
            l10n.tripDeleteHint,
            l10n.commonDelete,
          );
          if (ok != true) return;
          await ref.read(tripsRepositoryProvider).delete(trip.id);
          repo.remove(trip.id);
          // Opened from a link or after creation there may be nothing to pop.
          if (context.mounted) {
            context.canPop() ? context.pop() : context.go(Routes.trips);
          }
        case _TripAction.confirm || _TripAction.cancel:
          await ref
              .read(tripsRepositoryProvider)
              .update(
                trip.id,
                status: action == _TripAction.confirm
                    ? TripStatus.confirmed
                    : TripStatus.cancelled,
              );
          ref
            ..invalidate(tripProvider(trip.id))
            ..invalidate(tripsControllerProvider);
      }
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fresh = ref.watch(tripProvider(tripId));
    final trip = fresh.value ?? initial;
    final itinerary = ref.watch(itineraryControllerProvider(tripId));
    final canEdit = itinerary.value?.canEdit ?? false;
    final menu = [
      if (trip != null && itinerary.value?.canManageMembers == true)
        ActionMenuButton<_TripAction>(
          key: const Key('trip-menu'),
          onSelected: (a) => _onAction(context, ref, a, trip),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _TripAction.edit,
              child: MenuLabel(AppIcons.pencilSimple, l10n.tripEditTitle),
            ),
            PopupMenuItem(
              value: _TripAction.clone,
              child: MenuLabel(AppIcons.copy, l10n.tripDetailClone),
            ),
            PopupMenuItem(
              value: _TripAction.community,
              child: MenuLabel(
                AppIcons.chatsCircle,
                l10n.tripDetailShareCommunity,
              ),
            ),
            if (trip.status != TripStatus.confirmed)
              PopupMenuItem(
                value: _TripAction.confirm,
                child: MenuLabel(AppIcons.checkCircle, l10n.tripConfirmTrip),
              ),
            if (trip.status != TripStatus.cancelled)
              PopupMenuItem(
                value: _TripAction.cancel,
                child: MenuLabel(AppIcons.prohibit, l10n.tripCancelTrip),
              ),
            PopupMenuItem(
              value: _TripAction.delete,
              child: MenuLabel(AppIcons.trash, l10n.tripDelete),
            ),
          ],
        ),
    ];

    return Scaffold(
      // The loaded page has its own picture header.
      appBar: itinerary.hasValue
          ? null
          : AppBar(leading: linkBack(context), title: Text(trip?.name ?? '')),
      body: itinerary.when(
        loading: () => trip == null
            ? const LoadingView()
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  TripCard(trip: trip, onTap: () {}),
                  const SizedBox(height: AppSpacing.xl),
                  const LoadingView(),
                ],
              ),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: ref
              .read(itineraryControllerProvider(tripId).notifier)
              .refresh,
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tripProvider(tripId));
            await ref
                .read(itineraryControllerProvider(tripId).notifier)
                .refresh();
          },
          child: CustomScrollView(
            key: const Key('itinerary-list'),
            slivers: [
              PictureHeader(
                leading: linkBack(context) ?? const BackButton(),
                title: trip?.name,
                actions: menu,
                picture: trip == null
                    ? ColoredBox(color: context.colors.brandDeep)
                    : DestinationCover(
                        destination: trip.destinationName,
                        imageUrl: trip.coverImageUrl,
                        height: PictureHeader.height,
                        child: const SizedBox.shrink(),
                      ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.page,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    if (trip != null) ...[
                      _TripHero(
                        trip: trip,
                        onBudget: data.canManageMembers
                            ? () => _onAction(
                                context,
                                ref,
                                _TripAction.edit,
                                trip,
                              )
                            : null,
                        itemCount: data.days.fold(
                          0,
                          (n, d) => n + d.items.length,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SectionCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        children: [
                          ShortcutRow([
                            Shortcut(
                              id: 'members',
                              icon: AppIcons.usersThree,
                              label: l10n.tripDetailMembers,
                              onTap: () =>
                                  showTripMembersSheet(context, trip.id),
                            ),
                            Shortcut(
                              id: 'live',
                              icon: AppIcons.broadcast,
                              label: l10n.liveTitle,
                              onTap: () => context.push(
                                Routes.tripLive(trip.id),
                                extra: trip,
                              ),
                            ),
                            Shortcut(
                              id: 'expenses',
                              icon: AppIcons.wallet,
                              label: l10n.expShort,
                              onTap: () =>
                                  context.push(Routes.tripExpenses(trip.id)),
                            ),
                            if (data.canManageMembers) ...[
                              Shortcut(
                                id: 'tools',
                                icon: AppIcons.listChecks,
                                label: l10n.tripToolsShort,
                                onTap: () => _onAction(
                                  context,
                                  ref,
                                  _TripAction.tools,
                                  trip,
                                ),
                              ),
                              Shortcut(
                                id: 'share',
                                icon: AppIcons.shareNetwork,
                                label: l10n.tripShareShort,
                                onTap: () => _onAction(
                                  context,
                                  ref,
                                  _TripAction.share,
                                  trip,
                                ),
                              ),
                            ],
                          ]),
                        ],
                      ),
                    ],
                    if (!data.canEdit)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Text(
                          l10n.tripReadOnly,
                          style: TextStyle(
                            color: context.colors.mutedForeground,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.tripItinerary,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              for (final day in data.days)
                _DaySection(tripId: tripId, day: day, canEdit: canEdit),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.page),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> _confirm(
  BuildContext context,
  String title,
  String message,
  String action,
) {
  final l10n = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          key: const Key('confirm-action'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
}

class _DaySection extends ConsumerWidget {
  const _DaySection({
    required this.tripId,
    required this.day,
    required this.canEdit,
  });

  final String tripId;
  final ItineraryDay day;
  final bool canEdit;

  /// Drops an item at [newIndex] (Flutter already adjusts the index to the
  /// post-removal position) and persists the order.
  Future<void> _onReorder(
    BuildContext context,
    WidgetRef ref,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;
    final l10n = AppLocalizations.of(context);
    final ids = [for (final item in day.items) item.id];
    ids.insert(newIndex, ids.removeAt(oldIndex));
    try {
      await ref
          .read(itineraryControllerProvider(tripId).notifier)
          .reorder(day, ids);
    } on Object catch (e) {
      if (!context.mounted) return;
      if (e is AppFailure && e.type == AppFailureType.conflict) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.tripReorderConflict)));
      } else {
        showFailureSnack(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;

    final header = Row(
      children: [
        // The day number is the one orange mark of each day.
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.brandDeep,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Text(
              l10n.tripDayLabel(day.dayNumber),
              style: theme.textTheme.labelLarge?.copyWith(color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          // A date broken mid-number is unreadable: shrink it instead.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              formatDate(context, day.date),
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
        ),
        if (canEdit)
          PillButton(
            key: Key('add-item-${day.id}'),
            icon: AppIcons.plus,
            label: l10n.tripAddStop,
            onPressed: () => showAddItemSheet(context, tripId, day.id),
          ),
      ],
    );
    // The day's header stays pinned while its stops scroll under it.
    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        SliverPersistentHeader(
          pinned: true,
          delegate: _DayHeaderDelegate(
            key: Key('day-header-${day.id}'),
            // Grows with the system text size so large type is not clipped.
            height: MediaQuery.textScalerOf(context).scale(20) + 40,
            child: header,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (day.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      l10n.tripDayEmpty,
                      style: TextStyle(color: colors.mutedForeground),
                    ),
                  ),
                if (canEdit && day.items.length > 1)
                  ReorderableListView(
                    key: Key('reorder-${day.id}'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    proxyDecorator: (child, _, _) => Material(
                      color: Colors.transparent,
                      elevation: 0,
                      child: child,
                    ),
                    onReorderItem: (oldIndex, newIndex) =>
                        _onReorder(context, ref, oldIndex, newIndex),
                    children: [
                      for (var i = 0; i < day.items.length; i++)
                        _ItemTile(
                          key: ValueKey(day.items[i].id),
                          tripId: tripId,
                          item: day.items[i],
                          canEdit: canEdit,
                          dragIndex: i,
                        ),
                    ],
                  )
                else
                  for (final item in day.items)
                    _ItemTile(tripId: tripId, item: item, canEdit: canEdit),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _DayHeaderDelegate({
    required this.key,
    required this.height,
    required this.child,
  });

  final Key key;
  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final colors = context.colors;
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          bottom: BorderSide(
            color: overlaps ? colors.border : Colors.transparent,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Align(alignment: Alignment.centerLeft, child: child),
      ),
    );
  }

  @override
  bool shouldRebuild(_DayHeaderDelegate old) =>
      old.child != child || old.key != key || old.height != height;
}

enum _ItemAction { edit, done, planned, skip, delete }

class _ItemTile extends ConsumerWidget {
  const _ItemTile({
    super.key,
    required this.tripId,
    required this.item,
    required this.canEdit,
    this.dragIndex,
  });

  final String tripId;
  final ItineraryItem item;
  final bool canEdit;

  /// Position inside a reorderable day; null when dragging is off.
  final int? dragIndex;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _ItemAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(itineraryControllerProvider(tripId).notifier);
    try {
      switch (action) {
        case _ItemAction.edit:
          await showAddItemSheet(context, tripId, item.dayId, item: item);
        case _ItemAction.delete:
          final ok = await _confirm(
            context,
            l10n.tripItemDelete,
            l10n.tripItemDeleteHint,
            l10n.commonDelete,
          );
          if (ok == true) await notifier.deleteItem(item);
        case _ItemAction.done:
          await notifier.setStatus(item, ItineraryItemStatus.done);
        case _ItemAction.planned:
          await notifier.setStatus(item, ItineraryItemStatus.planned);
        case _ItemAction.skip:
          await notifier.setStatus(item, ItineraryItemStatus.skipped);
      }
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final inactive =
        item.status == ItineraryItemStatus.done ||
        item.status == ItineraryItemStatus.skipped ||
        item.status == ItineraryItemStatus.cancelled;
    final start = shortTime(item.startTime);
    final end = shortTime(item.endTime);
    final done = item.status == ItineraryItemStatus.done;

    final menu = ActionMenuButton<_ItemAction>(
      padding: EdgeInsets.zero,
      key: Key('item-menu-${item.id}'),
      onSelected: (a) => _onAction(context, ref, a),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _ItemAction.edit,
          child: MenuLabel(AppIcons.pencilSimple, l10n.tripItemEdit),
        ),
        if (item.status != ItineraryItemStatus.done)
          PopupMenuItem(
            value: _ItemAction.done,
            child: MenuLabel(AppIcons.checkCircle, l10n.tripItemMarkDone),
          ),
        if (item.status != ItineraryItemStatus.planned)
          PopupMenuItem(
            value: _ItemAction.planned,
            child: MenuLabel(AppIcons.clock, l10n.tripItemMarkPlanned),
          ),
        if (item.status != ItineraryItemStatus.skipped)
          PopupMenuItem(
            value: _ItemAction.skip,
            child: MenuLabel(AppIcons.prohibit, l10n.tripItemSkip),
          ),
        PopupMenuItem(
          value: _ItemAction.delete,
          child: MenuLabel(AppIcons.trash, l10n.tripItemDelete),
        ),
      ],
    );

    // Time on the left, a rail with one dot per stop, then the stop itself.
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            // Widens with the system font so "08:00" never breaks. Measured at the
            // label's own size: Android scales large sizes less than small ones.
            width: MediaQuery.textScalerOf(context).scale(14) / 14 * 48,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    start,
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (end.isNotEmpty)
                    Text(
                      end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 20,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned.fill(
                  child: Center(
                    child: Container(width: 2, color: colors.border),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md + 3),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? colors.emerald : colors.background,
                      border: Border.all(
                        color: done ? colors.emerald : colors.foreground,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemThumb(
                    item: item,
                    destination: ref
                        .watch(tripProvider(tripId))
                        .value
                        ?.destinationName,
                    fallback: IconBadge(itemTypeIcon(item.type)),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(
                          item.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: inactive ? colors.mutedForeground : null,
                            decoration: inactive
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (item.placeAddress != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              item.placeAddress!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        if (item.notes != null)
                          _ItemNotes(plainText(item.notes!)),
                      ],
                    ),
                  ),
                  if (canEdit) menu,
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final index = dragIndex;
    if (index == null) return row;
    // Press and hold anywhere on the stop to move it.
    return ReorderableDelayedDragStartListener(
      key: Key('drag-handle-${item.id}'),
      index: index,
      child: ColoredBox(color: colors.background, child: row),
    );
  }
}

/// Long notes stay two lines until the traveler asks for the rest.
class _ItemNotes extends StatefulWidget {
  const _ItemNotes(this.text);

  final String text;

  @override
  State<_ItemNotes> createState() => _ItemNotesState();
}

class _ItemNotesState extends State<_ItemNotes> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => setState(() => _open = !_open),
    child: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        widget.text,
        maxLines: _open ? null : 2,
        overflow: _open ? null : TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ),
  );
}

/// Destination photo, then the trip's key facts in plain text.
class _TripHero extends StatelessWidget {
  const _TripHero({
    required this.trip,
    required this.itemCount,
    required this.onBudget,
  });

  /// Opens the trip form to set the budget; null for people who cannot.
  final VoidCallback? onBudget;

  final Trip trip;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(trip.name, style: theme.textTheme.headlineMedium),
        Text(
          [
            trip.destinationName,
            formatTripRange(context, trip),
            l10n.tripDaysCount(trip.dayCount),
            l10n.tripStopsCount(itemCount),
          ].join(', '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TripChip(
          label: displayStatusLabel(l10n, trip.displayStatus),
          color: statusColor(colors, trip.displayStatus),
        ),
        _BudgetLine(trip: trip, onEdit: onBudget),
      ],
    );
  }
}

/// The trip's money at a glance: total and what that is per day and person.
class _BudgetLine extends StatelessWidget {
  const _BudgetLine({required this.trip, required this.onEdit});

  final Trip trip;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final budget = trip.budgetAmount;
    if (budget == null || budget <= 0) {
      if (onEdit == null) return const SizedBox.shrink();
      return TextButton.icon(
        key: const Key('budget-edit'),
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: onEdit,
        icon: const Icon(AppIcons.wallet, size: 18),
        label: Text(l10n.budgetAdd),
      );
    }
    final days = trip.dayCount < 1 ? 1 : trip.dayCount;
    final travelers = trip.travelerCount ?? 0;
    final parts = [
      '${l10n.budgetPerDay}: ${formatVnd(context, budget / days)}',
      if (travelers > 1)
        '${l10n.budgetPerPerson}: ${formatVnd(context, budget / travelers)}',
    ];
    return InkWell(
      key: const Key('budget-edit'),
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(AppIcons.wallet, size: 20, color: colors.mutedForeground),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatVnd(context, budget),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    parts.join('\n'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              Icon(
                AppIcons.pencilSimple,
                size: 18,
                color: colors.mutedForeground,
              ),
          ],
        ),
      ),
    );
  }
}
