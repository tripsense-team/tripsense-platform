import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/network/uuid.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/bottom_action.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/picture_header.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/widgets/place_card.dart';
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

class RestaurantsScreen extends ConsumerStatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  ConsumerState<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends ConsumerState<RestaurantsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(restaurantsProvider(_query));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.restaurantsTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: TextField(
              key: const Key('restaurant-search'),
              controller: _search,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: l10n.restaurantsSearch,
                prefixIcon: const Icon(AppIcons.magnifyingGlass),
              ),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(restaurantsProvider(_query)),
              ),
              data: (items) => items.isEmpty
                  ? EmptyView(
                      message: l10n.restaurantsNone,
                      icon: AppIcons.forkKnife,
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        try {
                          ref.invalidate(restaurantsProvider(_query));
                          await ref.read(restaurantsProvider(_query).future);
                        } on Object {
                          /* the list shows the error */
                        }
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.page,
                        ),
                        children: [
                          for (final r in items)
                            ReservationCard(
                              key: Key('restaurant-${r.id}'),
                              padding: EdgeInsets.zero,
                              onTap: () =>
                                  context.push(Routes.restaurant(r.id)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PlaceImage(
                                    place: Place(
                                      id: r.id,
                                      name: r.name,
                                      categories: const ['restaurant'],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        if (r.address != null)
                                          Text(
                                            r.address!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        if (r.cuisine.isNotEmpty)
                                          Text(
                                            r.cuisine.join(', '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: context
                                                      .colors
                                                      .mutedForeground,
                                                ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class RestaurantDetailScreen extends ConsumerStatefulWidget {
  const RestaurantDetailScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  ConsumerState<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState
    extends ConsumerState<RestaurantDetailScreen> {
  DateTime _date = dateOnly(DateTime.now()).add(const Duration(days: 1));
  int _adults = 2;
  int _children = 0;
  DateTime? _slot;
  final _notes = TextEditingController();
  AsyncValue<List<RestaurantSlot>>? _slots;
  bool _sending = false;
  // One key per distinct request: a retry reuses it, another time slot or
  // party size gets its own.
  final _keys = <(DateTime, int, int, String), String>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadSlots);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    setState(() {
      _slots = const AsyncLoading();
      _slot = null;
    });
    final result = await AsyncValue.guard(
      () => ref
          .read(reservationsRepositoryProvider)
          .restaurantSlots(widget.restaurantId, _date, _adults + _children),
    );
    if (mounted) setState(() => _slots = result);
  }

  Future<void> _pickDate() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      initialDate: _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _date = picked);
      await _loadSlots();
    }
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final slot = _slot;
    if (slot == null) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(reservationsRepositoryProvider)
          .requestTable(
            businessId: widget.restaurantId,
            startAt: slot,
            adults: _adults,
            children: _children,
            notes: _notes.text,
            idempotencyKey: _keys.putIfAbsent((
              slot,
              _adults,
              _children,
              _notes.text.trim(),
            ), newUuid),
          );
      ref.invalidate(myRestaurantRequestsProvider);
      if (!mounted) return;
      showTextSnack(context, l10n.restaurantSent);
      context.popOr(Routes.restaurants);
    } on Object catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showFailureSnack(context, e);
      }
    }
  }

  Widget _stepper(
    String label,
    int value,
    ValueChanged<int> onChanged, {
    int min = 0,
    int max = 20,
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
    final theme = Theme.of(context);
    final colors = context.colors;
    final async = ref.watch(restaurantProvider(widget.restaurantId));
    final slots = _slots;

    return Scaffold(
      // Loading and errors have no picture to sit under.
      appBar: async.hasValue ? null : AppBar(leading: linkBack(context)),
      bottomNavigationBar: async.hasValue
          ? BottomAction(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_slot == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        l10n.restaurantNeedTime,
                        key: const Key('restaurant-need-time'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  FilledButton(
                    key: const Key('restaurant-send'),
                    onPressed: _slot == null || _sending ? null : _send,
                    child: Text(l10n.restaurantSend),
                  ),
                ],
              ),
            )
          : null,
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () =>
              ref.invalidate(restaurantProvider(widget.restaurantId)),
        ),
        data: (r) => CustomScrollView(
          slivers: [
            PictureHeader(
              leading: linkBack(context) ?? const BackButton(),
              title: r.name,
              lightOverPicture: false,
              picture: PlaceArt(
                place: Place(
                  id: r.id,
                  name: r.name,
                  categories: const ['restaurant'],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.page),
              sliver: SliverList.list(
                children: [
                  Text(r.name, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (r.address != null) InfoLine(AppIcons.mapPin, r.address!),
                  if (r.openingHours != null)
                    InfoLine(
                      AppIcons.clock,
                      '${l10n.restaurantHours}: ${r.openingHours}',
                    ),
                  if (r.cuisine.isNotEmpty)
                    InfoLine(AppIcons.forkKnife, r.cuisine.join(', ')),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    l10n.restaurantReserve,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    key: const Key('restaurant-date'),
                    style: pickerFieldStyle(context),
                    onPressed: _pickDate,
                    icon: const Icon(AppIcons.calendarCheck),
                    label: Text(
                      '${l10n.restaurantDate}: ${formatDate(context, _date)}',
                    ),
                  ),
                  _stepper(l10n.inquiryAdults, _adults, (v) {
                    setState(() => _adults = v);
                    _loadSlots();
                  }, min: 1),
                  _stepper(l10n.inquiryChildren, _children, (v) {
                    setState(() => _children = v);
                    _loadSlots();
                  }),
                  Text(
                    l10n.restaurantPickSlot,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  switch (slots) {
                    null || AsyncLoading() => const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: LoadingView(),
                    ),
                    AsyncError(:final error) => ErrorView(
                      error: error,
                      onRetry: _loadSlots,
                    ),
                    AsyncData(:final value)
                        when !value.any((s) => s.available) =>
                      Text(l10n.restaurantNoSlots),
                    AsyncData(:final value) => Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final s in value)
                          AppChip(
                            key: Key('slot-${s.startsAt.toIso8601String()}'),
                            label: Text(
                              TimeOfDay.fromDateTime(
                                s.startsAt.toLocal(),
                              ).format(context),
                            ),
                            selected: _slot == s.startsAt,
                            onSelected: s.available
                                ? (_) => setState(() => _slot = s.startsAt)
                                : null,
                          ),
                      ],
                    ),
                  },
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    key: const Key('restaurant-notes'),
                    controller: _notes,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: l10n.restaurantNotes,
                    ),
                  ),
                  if (r.menu.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.restaurantMenu,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final item in r.menu)
                      AppListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.name),
                        subtitle: item.description == null
                            ? null
                            : Text(item.description!),
                        trailing: Text(
                          formatVnd(context, item.price),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.foreground,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
