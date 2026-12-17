import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_buttons.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/snack.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/collections_controller.dart';
import '../../places/domain/place.dart';
import '../../trips/data/trips_repository_impl.dart';
import '../../trips/domain/item_places.dart';
import '../../trips/domain/trips.dart';
import '../../trips/presentation/item_places.dart';
import '../../trips/presentation/trip_labels.dart' show shortTime;
import '../../trips/presentation/trips_controller.dart';
import '../domain/address_search.dart';
import '../data/position_source.dart';
import '../domain/live_location.dart';
import '../domain/live_location_logic.dart';
import '../domain/trip_pins.dart';
import 'address_search_field.dart';
import 'live_location_controller.dart';
import 'live_map.dart';

const _durations = [15, 30, 60];

/// The trip's name, destination and plan, read once for the map's places.
final _mapPlanProvider = FutureProvider.autoDispose
    .family<(Trip, Itinerary), String>((ref, tripId) async {
      final repo = ref.watch(tripsRepositoryProvider);
      return (await repo.get(tripId), await repo.itinerary(tripId));
    }, retry: (_, _) => null);

/// Buttons inside a Row must not ask for infinite width (the theme's default).
final _compactButton = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
);

/// Where everyone in the trip is, with a flag to meet at.
class LiveLocationScreen extends ConsumerStatefulWidget {
  const LiveLocationScreen({super.key, required this.tripId, this.tripName});

  final String tripId;
  final String? tripName;

  @override
  ConsumerState<LiveLocationScreen> createState() => _LiveLocationScreenState();
}

class _LiveLocationScreenState extends ConsumerState<LiveLocationScreen>
    with WidgetsBindingObserver {
  bool _consent = false;
  int _minutes = 60;
  bool _picking = false;
  final _sheetController = DraggableScrollableController();
  GeoPoint? _picked;
  TravelMode _mode = TravelMode.moto;
  final _label = TextEditingController();
  bool _labelTouched = false;
  String? _pickedAddress;
  String? _selected;
  String? _follow;
  bool _wasSharing = false;
  int _fitNonce = 0;
  bool _showRoutes = true;

  /// Null until the traveler picks which days' places to see.
  String? _dayChoice;
  String? _openPin;
  LiveFocus? _focus;
  bool _busy = false;
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _label.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(liveLocationControllerProvider(widget.tripId).notifier)
        .setForeground(state == AppLifecycleState.resumed);
  }

  LiveLocationController get _controller =>
      ref.read(liveLocationControllerProvider(widget.tripId).notifier);

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) showTextSnack(context, success);
    } on Object catch (error) {
      if (mounted) showFailureSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final started = await _controller.startSharing(_minutes);
      if (!mounted) return;
      if (started) {
        setState(() => _consent = false);
        showTextSnack(context, l10n.liveSharingStarted);
      }
    } on Object catch (error) {
      if (mounted) showFailureSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _resetFlagForm() => setState(() {
    _picking = false;
    _picked = null;
    _label.clear();
    _labelTouched = false;
    _pickedAddress = null;
  });

  /// Raises the bottom panel so a form is visible, but keeps most of the map.
  void _expandSheet() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sheetController.isAttached) return;
      if (_sheetController.size < 0.6) {
        _sheetController.animateTo(
          0.62,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Choosing an address puts the flag exactly there and names it after the address.
  void _pickAddress(ResolvedAddress address) {
    setState(() {
      _picked = GeoPoint(address.lat, address.lng);
      _pickedAddress = address.address;
      if (!_labelTouched) _label.text = flagLabelFrom(address.title);
      _focus = LiveFocus(
        GeoPoint(address.lat, address.lng),
        DateTime.now().microsecondsSinceEpoch,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(liveLocationControllerProvider(widget.tripId));
    final selfId = ref.watch(signedInUserIdProvider);
    final collaboration = ref.watch(
      collaborationControllerProvider(widget.tripId),
    );
    final identities = [
      for (final m in collaboration.value?.members ?? const <TripMember>[])
        MemberIdentity(
          userId: m.userId,
          displayName: m.displayName,
          email: m.email,
          avatarUrl: m.avatarUrl,
        ),
    ];
    final snapshot = state.snapshot;
    final views = snapshot == null
        ? const <MemberView>[]
        : buildMemberViews(
            snapshot: snapshot,
            identities: identities,
            selfId: selfId,
            history: state.history,
            fallbackName: l10n.liveMemberFallback,
            routes: state.routes,
            selfPosition: state.selfPosition,
          );
    final meetup = snapshot?.meetup;
    final routeLines = buildRouteLines(
      routes: state.routes,
      members: views,
      meetup: meetup,
      selectedUserId: _selected,
      showAll: _showRoutes,
    );
    final self = views.where((v) => v.isSelf).firstOrNull;
    final plan = ref.watch(_mapPlanProvider(widget.tripId)).value;
    final dayChoice =
        _dayChoice ?? (plan == null ? noDays : defaultDayChoice(plan.$2, _now));
    final (pins, unplaced, pending) = _pins(plan, dayChoice);
    final openPin = pins.where((p) => p.itemId == _openPin).firstOrNull;
    if (state.sharing && !_wasSharing) {
      _follow = selfId;
    }
    _wasSharing = state.sharing;
    final recipients = math.max(0, identities.length - 1);

    String nameOf(String userId) {
      if (userId == selfId) return l10n.liveYou;
      for (final v in views) {
        if (v.userId == userId) return v.name;
      }
      for (final i in identities) {
        if (i.userId == userId) {
          return chosenName(i.displayName) ?? l10n.liveMemberFallback;
        }
      }
      return l10n.liveMemberFallback;
    }

    final minutesLeft = snapshot?.self.until == null
        ? 0
        : math.max(0, snapshot!.self.until!.difference(_now).inMinutes + 1);

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          widget.tripName == null || widget.tripName!.isEmpty
              ? l10n.liveTitle
              : '${l10n.liveTitle}, ${widget.tripName}',
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (state.announcement case final flag?)
              _Banner(
                key: const Key('live-banner'),
                icon: AppIcons.flag,
                color: context.colors.primary,
                text: flag.label == null
                    ? l10n.liveFlagBanner(nameOf(flag.setByUserId))
                    : l10n.liveFlagBannerNamed(
                        nameOf(flag.setByUserId),
                        flag.label!,
                      ),
                action: l10n.liveViewFlag,
                onAction: () {
                  setState(
                    () => _focus = LiveFocus(
                      GeoPoint(flag.lat, flag.lng),
                      DateTime.now().microsecondsSinceEpoch,
                    ),
                  );
                  _controller.dismissAnnouncement();
                },
                onClose: _controller.dismissAnnouncement,
              ),
            if (state.sharing)
              Container(
                key: const Key('live-sharing-bar'),
                margin: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.colors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Row(
                  children: [
                    Icon(
                      AppIcons.radioButtonFill,
                      size: 14,
                      color: context.colors.emerald,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.liveSharingBar(minutesLeft),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: context.colors.emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('live-stop'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _run(
                              _controller.stopSharing,
                              success: l10n.liveSharingStopped,
                            ),
                      child: Text(l10n.liveStop),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Listener(
                      onPointerMove: (event) {
                        if (_follow != null && event.delta.distance > 2) {
                          setState(() => _follow = null);
                        }
                      },
                      child: ref.watch(liveMapBuilderProvider)(
                        context,
                        LiveMapData(
                          members: views,
                          meetup: meetup,
                          routeLines: routeLines,
                          youLabel: l10n.liveYou,
                          selectedUserId: _selected,
                          followUserId: _follow,
                          fitNonce: _fitNonce,
                          places: pins,
                          // Wait for every lookup so the camera fits the whole day; on
                          // opening, not while it is already following someone.
                          placesFocusKey:
                              pending == 0 &&
                                  (_dayChoice != null || _follow == null)
                              ? dayChoice
                              : null,
                          onSelectPlace: (id) => setState(() {
                            _openPin = id;
                            _follow = null;
                          }),
                          pickMode: _picking,
                          pickedPoint: _picked,
                          focus: _focus,
                          onSelectMember: (id) => setState(() {
                            _selected = id;
                            _follow = id;
                          }),
                          onPick: (point) => setState(() {
                            _picked = point;
                            _pickedAddress = null;
                          }),
                        ),
                      ),
                    ),
                  ),
                  if (plan != null && plan.$2.days.isNotEmpty && !_picking)
                    Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      right: 64,
                      child: _DayPicker(
                        itinerary: plan.$2,
                        choice: dayChoice,
                        unplaced: unplaced,
                        openPin: openPin,
                        onChoose: (choice) => setState(() {
                          _dayChoice = choice;
                          _openPin = null;
                          _follow = null;
                        }),
                        onClosePin: () => setState(() => _openPin = null),
                      ),
                    ),
                  if (self != null)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: RoundIconButton(
                        key: const Key('live-follow'),
                        floating: true,
                        active: _follow == selfId,
                        tooltip: l10n.liveFollowMe,
                        onPressed: () => setState(() {
                          _follow = _follow == selfId ? null : selfId;
                          if (_follow != null) {
                            _focus = LiveFocus(
                              GeoPoint(self.lat, self.lng),
                              DateTime.now().microsecondsSinceEpoch,
                            );
                          }
                        }),
                        icon: const Icon(AppIcons.navigationArrow),
                      ),
                    ),
                  if (views.isNotEmpty || meetup != null)
                    Positioned(
                      top: AppSpacing.sm + (self == null ? 0 : 52),
                      right: AppSpacing.sm,
                      child: RoundIconButton(
                        key: const Key('live-fit-all'),
                        floating: true,
                        tooltip: l10n.liveFitAll,
                        onPressed: () => setState(() {
                          _follow = null;
                          _fitNonce++;
                        }),
                        icon: const Icon(AppIcons.users),
                      ),
                    ),
                  if (_picking)
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: const EdgeInsets.only(top: AppSpacing.sm),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          l10n.livePickHint,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  DraggableScrollableSheet(
                    controller: _sheetController,
                    initialChildSize: 0.3,
                    minChildSize: 0.13,
                    maxChildSize: 0.9,
                    snap: true,
                    snapSizes: const [0.3, 0.62],
                    builder: (context, scroll) => DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.xxl),
                        ),
                        boxShadow: const [
                          BoxShadow(blurRadius: 16, color: Color(0x33000000)),
                        ],
                      ),
                      child: ListView(
                        key: const Key('live-panel'),
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.sm,
                          AppSpacing.page,
                          AppSpacing.page,
                        ),
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.border,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          if (state.featureDisabled)
                            Text(l10n.liveDisabled)
                          else if (state.error != null && snapshot == null)
                            _LoadError(
                              message: l10n.liveLoadError,
                              retry: l10n.liveRetry,
                              onRetry: _controller.refresh,
                            )
                          else ...[
                            // A question waiting for you comes first, so it is
                            // seen without scrolling the panel.
                            if (meetup != null &&
                                selfId != null &&
                                meetup.answerOf(selfId) == FlagAnswer.pending)
                              _answerCard(
                                l10n,
                                meetup,
                                selfId,
                                nameOf,
                                sharing: state.sharing,
                              ),
                            if (_senderMessage(l10n, state.sender)
                                case final text?)
                              _Notice(
                                text: text,
                                action: switch (state.sender) {
                                  SenderStatus.deniedForever =>
                                    LocationAccess.deniedForever,
                                  SenderStatus.serviceOff =>
                                    LocationAccess.serviceOff,
                                  _ => null,
                                },
                                onAction: (access) => ref
                                    .read(positionSourceProvider)
                                    .openSettings(access),
                              ),
                            if (!state.sharing && !_consent)
                              FilledButton.icon(
                                key: const Key('live-share'),
                                icon: const Icon(AppIcons.navigationArrow),
                                label: Text(l10n.liveShare),
                                onPressed: () {
                                  setState(() => _consent = true);
                                  _expandSheet();
                                },
                              ),
                            if (!state.sharing && _consent) _consentCard(l10n),
                            if (meetup != null)
                              _flagCard(
                                l10n,
                                meetup,
                                nameOf,
                                // Only with a line of yours to hide.
                                hasOwnRoute:
                                    selfId != null &&
                                    meetup.answerOf(selfId) ==
                                        FlagAnswer.going &&
                                    state.routes.any(
                                      (r) => r.userId == selfId && r.isRoute,
                                    ),
                              ),
                            if (meetup != null &&
                                selfId != null &&
                                meetup.answerOf(selfId) != FlagAnswer.pending)
                              _answerCard(
                                l10n,
                                meetup,
                                selfId,
                                nameOf,
                                sharing: state.sharing,
                              ),
                            if (_unrouted(state.routes, views, nameOf)
                                case final names when names.isNotEmpty)
                              _Notice(text: l10n.liveRoutesPending(names)),
                            const SizedBox(height: AppSpacing.sm),
                            if (!_picking)
                              OutlinedButton.icon(
                                key: const Key('live-plant-flag'),
                                icon: const Icon(AppIcons.flag),
                                label: Text(l10n.livePlantFlag),
                                onPressed: () {
                                  setState(() => _picking = true);
                                  _expandSheet();
                                },
                              )
                            else
                              _flagForm(l10n, self, recipients),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              l10n.liveListTitle,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (views.isEmpty)
                              Text(
                                l10n.liveEmpty,
                                key: const Key('live-empty'),
                                style: TextStyle(
                                  color: context.colors.mutedForeground,
                                ),
                              )
                            else
                              for (final view in views)
                                _MemberRow(
                                  key: Key('live-member-${view.userId}'),
                                  view: view,
                                  selected: view.userId == _selected,
                                  onTap: () => setState(() {
                                    _selected = view.userId;
                                    _follow = view.userId;
                                  }),
                                ),
                          ],
                        ],
                      ),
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

  /// The places of the chosen days, how many of them have no position and how
  /// many are still being looked up.
  (List<TripPin>, int, int) _pins((Trip, Itinerary)? plan, String choice) {
    if (plan == null || choice == noDays) return (const [], 0, 0);
    final (trip, itinerary) = plan;
    final pins = <TripPin>[];
    var unplaced = 0;
    var pending = 0;
    for (final day in chosenDays(itinerary, choice)) {
      final numbers = placeNumbers(day.items);
      for (final item in day.items) {
        final order = numbers[item.id];
        if (order == null) continue;
        final found = ref.watch(
          itemPlaceProvider(itemPlaceQuery(item, trip.destinationName)),
        );
        if (found.isLoading) {
          pending++;
          continue;
        }
        final point = found.value?.location;
        if (point == null) {
          unplaced++;
          continue;
        }
        final time = shortTime(item.startTime);
        pins.add(
          TripPin(
            itemId: item.id,
            dayNumber: day.dayNumber,
            order: order,
            title: item.title,
            point: point,
            type: item.type,
            rating: found.value?.rating,
            isCafe: found.value?.isCafe ?? false,
            time: time.isEmpty ? null : time,
            photoUrl: found.value?.photoUrl,
          ),
        );
      }
    }
    return (pins, unplaced, pending);
  }

  /// People whose line is only a direction hint, not a road.
  String _unrouted(
    List<LiveRoute> routes,
    List<MemberView> views,
    String Function(String) nameOf,
  ) => [
    for (final route in routes)
      if (!route.isRoute &&
          views.any(
            (v) =>
                v.userId == route.userId &&
                !v.arrived &&
                v.answer == FlagAnswer.going,
          ))
        nameOf(route.userId),
  ].join(', ');

  String? _senderMessage(AppLocalizations l10n, SenderStatus status) =>
      switch (status) {
        SenderStatus.denied => l10n.livePermissionDenied,
        SenderStatus.deniedForever => l10n.livePermissionForever,
        SenderStatus.serviceOff => l10n.liveServiceOff,
        _ => null,
      };

  Widget _consentCard(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('live-consent'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          l10n.liveConsentTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final line in [
          l10n.liveConsentWho,
          l10n.liveConsentDuration,
          l10n.liveConsentNoHistory,
          l10n.liveConsentProvider,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('• $line', style: theme.textTheme.bodySmall),
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.liveDurationLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final minutes in _durations)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: AppChip(
                    key: Key('live-duration-$minutes'),
                    label: Text(l10n.liveDurationOption(minutes)),
                    selected: _minutes == minutes,
                    onSelected: (_) => setState(() => _minutes = minutes),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('live-consent-start'),
                onPressed: _busy ? null : _start,
                child: Text(l10n.liveStart),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              style: _compactButton,
              onPressed: () => setState(() => _consent = false),
              child: Text(l10n.commonCancel),
            ),
          ],
        ),
      ],
    );
  }

  Widget _flagCard(
    AppLocalizations l10n,
    LiveMeetup meetup,
    String Function(String) nameOf, {
    required bool hasOwnRoute,
  }) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return SectionCard(
      key: const Key('live-flag-card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(AppIcons.flag, size: 18, color: Colors.white),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meetup.label ?? l10n.liveFlagTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.liveFlagBy(nameOf(meetup.setByUserId))}, ${_modeLabel(l10n, meetup.travelMode)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('live-remove-flag'),
              tooltip: l10n.liveRemoveFlag,
              visualDensity: VisualDensity.compact,
              icon: Icon(AppIcons.trash, size: 20, color: colors.destructive),
              onPressed: _busy
                  ? null
                  : () => _run(
                      _controller.removeFlag,
                      success: l10n.liveFlagRemoved,
                    ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Stacked, so neither label is cut off on a narrow phone.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('live-view-flag'),
              style: _compactButton,
              icon: const Icon(AppIcons.mapPin, size: 18),
              label: Text(
                l10n.liveViewFlag,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: () => setState(
                () => _focus = LiveFocus(
                  GeoPoint(meetup.lat, meetup.lng),
                  DateTime.now().microsecondsSinceEpoch,
                ),
              ),
            ),
            if (hasOwnRoute) ...[
              const SizedBox(height: AppSpacing.sm),
              _routesButton(
                key: const Key('live-toggle-routes'),
                label: _showRoutes ? l10n.liveRoutesHide : l10n.liveRoutesShow,
                on: _showRoutes,
                onPressed: () => setState(() => _showRoutes = !_showRoutes),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Asks once whether you are coming; afterwards it lets you change your mind.
  Widget _answerCard(
    AppLocalizations l10n,
    LiveMeetup meetup,
    String selfId,
    String Function(String) nameOf, {
    required bool sharing,
  }) {
    final answer = meetup.answerOf(selfId);
    Future<void> say(bool going) async {
      // Without sharing there is no starting point for a route: offer it, the
      // user still has to agree.
      final needsSharing = going && !sharing;
      await _run(
        () => _controller.answerFlag(meetup.id, going: going),
        success: needsSharing
            ? l10n.liveAnswerShareToRoute
            : going
            ? l10n.liveAnswerGoing
            : l10n.liveAnswerDeclined,
      );
      if (needsSharing && mounted) {
        setState(() => _consent = true);
        _expandSheet();
      }
    }

    if (answer != FlagAnswer.pending) {
      // Nothing to change on a server that does not ask.
      if (meetup.going == null) return const SizedBox.shrink();
      final going = answer == FlagAnswer.going;
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('live-answer-change'),
          icon: Icon(going ? AppIcons.checkCircle : AppIcons.circle, size: 18),
          label: Text(going ? l10n.liveStopGoing : l10n.liveStartGoing),
          onPressed: _busy ? null : () => say(!going),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: SectionCard(
        key: const Key('live-answer-card'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            switch (meetup.label) {
              final place? => l10n.liveAskGoing(
                nameOf(meetup.setByUserId),
                place,
              ),
              null => l10n.liveAskGoingNoPlace(nameOf(meetup.setByUserId)),
            },
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('live-answer-no'),
                  onPressed: _busy ? null : () => say(false),
                  child: Text(l10n.liveAnswerNo),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  key: const Key('live-answer-yes'),
                  onPressed: _busy ? null : () => say(true),
                  child: Text(l10n.liveAnswerYes),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Filled while the routes are drawn, outlined while they are hidden.
  Widget _routesButton({
    required Key key,
    required String label,
    required bool on,
    required VoidCallback onPressed,
  }) {
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    const icon = Icon(AppIcons.navigationArrow, size: 18);
    return on
        ? FilledButton.icon(
            key: key,
            style: _compactButton,
            icon: icon,
            label: text,
            onPressed: onPressed,
          )
        : OutlinedButton.icon(
            key: key,
            style: _compactButton,
            icon: icon,
            label: text,
            onPressed: onPressed,
          );
  }

  Widget _flagForm(AppLocalizations l10n, MemberView? self, int recipients) {
    final theme = Theme.of(context);
    return SectionCard(
      key: const Key('live-flag-form'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AddressSearchField(
          near: self == null ? null : (lat: self.lat, lng: self.lng),
          onSelected: _pickAddress,
        ),
        if (_pickedAddress != null)
          Padding(
            key: const Key('live-address-picked'),
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.mapPin, size: 16, color: context.colors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.liveSearchPicked(_pickedAddress!),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.livePickHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        if (self != null)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('live-use-my-location'),
              style: _compactButton,
              icon: const Icon(AppIcons.mapPin, size: 18),
              label: Text(l10n.liveUseMyLocation),
              onPressed: () =>
                  setState(() => _picked = GeoPoint(self.lat, self.lng)),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('live-flag-label'),
          controller: _label,
          maxLength: 60,
          onChanged: (_) => _labelTouched = true,
          decoration: InputDecoration(hintText: l10n.liveFlagLabelHint),
        ),
        Text(l10n.liveTravelModeLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final mode in TravelMode.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: AppChip(
                    key: Key('live-mode-${mode.name}'),
                    label: Text(_modeLabel(l10n, mode)),
                    selected: _mode == mode,
                    onSelected: (_) => setState(() => _mode = mode),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('live-send-flag'),
                onPressed: _picked == null || _busy
                    ? null
                    : () async {
                        final point = _picked!;
                        await _run(
                          () => _controller.plantFlag(
                            lat: point.lat,
                            lng: point.lng,
                            mode: _mode,
                            label: _label.text,
                          ),
                          success: l10n.liveFlagSent,
                        );
                        if (mounted) _resetFlagForm();
                      },
                child: Text(l10n.liveSendFlag(recipients)),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              style: _compactButton,
              onPressed: _resetFlagForm,
              child: Text(l10n.commonCancel),
            ),
          ],
        ),
      ],
    );
  }
}

String _modeLabel(AppLocalizations l10n, TravelMode mode) => switch (mode) {
  TravelMode.walk => l10n.liveWalk,
  TravelMode.moto => l10n.liveMoto,
  TravelMode.car => l10n.liveCar,
};

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
    required this.action,
    required this.onAction,
    required this.onClose,
  });

  final IconData icon;
  final Color color;
  final String text;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        0,
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 8, 4, 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            key: const Key('live-banner-action'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
            ),
            onPressed: onAction,
            child: Text(action),
          ),
          IconButton(
            key: const Key('live-banner-close'),
            color: Colors.white,
            icon: const Icon(AppIcons.x, size: 18),
            onPressed: onClose,
          ),
        ],
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.action, this.onAction});

  final String text;

  /// Set when the fix is in the phone's settings.
  final LocationAccess? action;
  final void Function(LocationAccess)? onAction;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('live-notice'),
    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.amberSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: TextStyle(
            color: context.colors.amber,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (action case final access?)
          TextButton(
            key: const Key('live-open-settings'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              foregroundColor: context.colors.foreground,
            ),
            onPressed: () => onAction?.call(access),
            child: Text(AppLocalizations.of(context).liveOpenSettings),
          ),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.retry,
    required this.onRetry,
  });

  final String message;
  final String retry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(message),
      TextButton(
        key: const Key('live-retry'),
        onPressed: onRetry,
        child: Text(retry),
      ),
    ],
  );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    super.key,
    required this.view,
    required this.selected,
    required this.onTap,
  });

  final MemberView view;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final locale = Localizations.localeOf(context);
    final separator = NumberFormat.decimalPattern(
      locale.toString(),
    ).symbols.DECIMAL_SEP;

    final status = view.stale
        ? l10n.liveLostSignal
        : view.movement == Movement.moving
        ? l10n.liveMoving(((view.speedMps ?? 0) * 3.6).round())
        : l10n.liveStill;
    final age = !view.stale && view.ageSeconds < 120
        ? ', ${l10n.liveAgoSeconds(view.ageSeconds)}'
        : '';
    final reply = switch (view.answer) {
      null => null,
      FlagAnswer.going => l10n.liveMemberGoing,
      FlagAnswer.declined => l10n.liveMemberDeclined,
      FlagAnswer.pending => l10n.liveMemberPending,
    };

    return Material(
      color: selected ? colors.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(view.color),
                  child: Text(
                    view.initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            view.isSelf ? l10n.liveYou : view.name,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (view.arrived) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.emeraldSoft,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              l10n.liveArrived,
                              style: TextStyle(
                                color: colors.emerald,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '$status$age',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                    if (reply != null)
                      Text(
                        reply,
                        style: TextStyle(
                          color: view.answer == FlagAnswer.going
                              ? theme.colorScheme.primary
                              : colors.mutedForeground,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (view.trend == Trend.closer && !view.arrived)
                      Text(
                        l10n.liveCloser,
                        style: TextStyle(
                          color: colors.emerald,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    if (view.trend == Trend.farther)
                      Text(
                        l10n.liveFarther,
                        style: TextStyle(
                          color: colors.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              if (view.distanceM != null && !view.arrived) ...[
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (view.durationS != null)
                      Text(
                        formatDuration(
                          view.durationS!,
                          minUnit: l10n.liveMinUnit,
                          hourUnit: l10n.liveHourUnit,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      formatDistance(
                        view.distanceM!,
                        decimalSeparator: separator,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                    if (view.isRoute == false)
                      Text(
                        l10n.liveEstimate,
                        style: TextStyle(color: colors.amber, fontSize: 11),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Chips choosing which days' places the map shows, with the tapped place.
class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.itinerary,
    required this.choice,
    required this.unplaced,
    required this.openPin,
    required this.onChoose,
    required this.onClosePin,
  });

  final Itinerary itinerary;
  final String choice;
  final int unplaced;
  final TripPin? openPin;
  final ValueChanged<String> onChoose;
  final VoidCallback onClosePin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final options = [
      (allDays, l10n.liveDaysAll, null),
      for (final day in itinerary.days)
        (day.id, l10n.tripDayLabel(day.dayNumber), dayColor(day.dayNumber)),
      (noDays, l10n.liveDaysHidden, null),
    ];
    final pin = openPin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wraps instead of scrolling, so no day or "hide" chip is cut off.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (id, label, color) in options)
              AppChip(
                key: Key('live-day-$id'),
                avatar: color == null
                    ? null
                    : Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Color(color),
                            shape: BoxShape.circle,
                            // Ink dots need an edge on the dark theme.
                            border: Border.all(
                              color: context.colors.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                showCheckmark: false,
                label: Text(label),
                selected: choice == id,
                onSelected: (_) => onChoose(id),
              ),
          ],
        ),
        if (unplaced > 0)
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                l10n.liveNoPosition(unplaced),
                key: const Key('live-unplaced'),
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
        if (pin != null)
          Card(
            key: const Key('live-pin-card'),
            child: AppListTile(
              contentPadding: const EdgeInsets.only(left: AppSpacing.sm),
              leading: pin.photoUrl == null
                  ? CircleAvatar(
                      backgroundColor: Color(dayColor(pin.dayNumber)),
                      foregroundColor: Colors.white,
                      child: Text('${pin.order}'),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: CachedNetworkImage(
                        imageUrl: pin.photoUrl!,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => const Icon(AppIcons.mapPin),
                      ),
                    ),
              title: Text(
                pin.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [l10n.tripDayLabel(pin.dayNumber), ?pin.time].join(', '),
              ),
              trailing: IconButton(
                icon: const Icon(AppIcons.x, size: 18),
                onPressed: onClosePin,
              ),
            ),
          ),
      ],
    );
  }
}
