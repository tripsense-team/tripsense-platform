import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/app_failure.dart';
import '../../collections/presentation/collections_controller.dart';
import '../data/live_location_repository_impl.dart';
import '../data/position_source.dart';
import '../domain/live_location.dart';
import '../domain/live_location_logic.dart';
import '../domain/live_location_repository.dart';

/// The group is asked for fresh positions this often while someone is moving,
/// and every [liveStillPollInterval] while everyone stands still.
const livePollInterval = Duration(seconds: 2);
const liveStillPollInterval = Duration(seconds: 5);

/// Routes to the flag are asked for this often (while moving, and while still).
/// Asking is cheap: the server only computes a route when one is out of date.
const liveMovingRoutesInterval = Duration(seconds: 6);
const liveRoutesInterval = Duration(seconds: 15);

/// This device's own position is sent at most this often. The server refuses
/// pings under 2 s apart, so the margin absorbs network jitter.
const liveSendInterval = Duration(milliseconds: 2200);
const liveStillSendInterval = Duration(seconds: 5);

/// Leaving your route by more than this, twice in a row with a fix at least this
/// precise, asks for a new route at once.
const offRouteMeters = 40.0;
const _offRouteAccuracyM = 50.0;
const _rerouteEvery = Duration(seconds: 6);

/// A still device sends its last position again after this long.
const _heartbeat = Duration(seconds: 10);

enum SenderStatus { idle, watching, denied, deniedForever, serviceOff }

class LiveLocationState {
  const LiveLocationState({
    this.snapshot,
    this.loading = true,
    this.error,
    this.history = const {},
    this.sender = SenderStatus.idle,
    this.announcement,
    this.routes = const [],
    this.selfPosition,
  });

  /// This device's latest fix while sharing.
  final PositionReport? selfPosition;

  final LiveSnapshot? snapshot;
  final bool loading;
  final AppFailure? error;
  final History history;
  final SenderStatus sender;

  /// A flag planted by someone else that has not been shown on this device yet.
  final LiveMeetup? announcement;

  /// The way of each sharing member to the current flag; empty without a flag.
  final List<LiveRoute> routes;

  bool get featureDisabled {
    final failure = error;
    return failure is LiveLocationFailure && failure.featureDisabled;
  }

  bool get sharing => snapshot?.self.sharing ?? false;

  LiveLocationState copyWith({
    LiveSnapshot? snapshot,
    bool? loading,
    AppFailure? error,
    bool clearError = false,
    History? history,
    SenderStatus? sender,
    LiveMeetup? announcement,
    bool clearAnnouncement = false,
    List<LiveRoute>? routes,
    PositionReport? selfPosition,
    bool clearSelfPosition = false,
  }) => LiveLocationState(
    snapshot: snapshot ?? this.snapshot,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    history: history ?? this.history,
    sender: sender ?? this.sender,
    announcement: clearAnnouncement
        ? null
        : (announcement ?? this.announcement),
    routes: routes ?? this.routes,
    selfPosition: clearSelfPosition
        ? null
        : (selfPosition ?? this.selfPosition),
  );
}

String _seenKey(String tripId) => 'live_meetup_seen_$tripId';

class LiveLocationController extends Notifier<LiveLocationState> {
  LiveLocationController(this.tripId);

  final String tripId;

  Timer? _poll;
  Timer? _beat;
  Timer? _trailing;
  int _ticks = 0;
  int _offRoute = 0;
  DateTime _reroutedAt = DateTime.fromMillisecondsSinceEpoch(0);
  PositionReport? _sentReport;
  StreamSubscription<PositionReport>? _positions;
  bool _foreground = true;
  bool _firstLook = true;
  bool _refreshing = false;
  DateTime _routesAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _routesGoing;
  String? _routesFor;
  DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);
  PositionReport? _lastReport;

  @override
  LiveLocationState build() {
    ref.watch(signedInUserIdProvider);
    ref.onDispose(() {
      _poll?.cancel();
      _beat?.cancel();
      _trailing?.cancel();
      _positions?.cancel();
    });
    _poll = Timer.periodic(const Duration(seconds: 1), (_) {
      final every = _someoneMoving ? livePollInterval : liveStillPollInterval;
      if (++_ticks < every.inSeconds) return;
      _ticks = 0;
      if (_foreground) unawaited(refresh());
    });
    scheduleMicrotask(refresh);
    return const LiveLocationState();
  }

  LiveLocationRepository get _repo => ref.read(liveLocationRepositoryProvider);

  bool get _someoneMoving {
    if ((state.selfPosition?.speedMps ?? 0) >= movingSpeedMps) return true;
    return state.snapshot?.members.any(
          (m) =>
              movementOf(m, state.history[m.userId] ?? const []).state ==
              Movement.moving,
        ) ??
        false;
  }

  /// Fetches the group's positions once and syncs sending with the answer.
  Future<void> refresh() async {
    if (_refreshing || !ref.mounted) return;
    _refreshing = true;
    try {
      final snapshot = await _repo.snapshot(tripId);
      // The screen can close while a request is in flight.
      if (!ref.mounted) return;
      state = state.copyWith(
        snapshot: snapshot,
        history: recordSamples(
          state.history,
          snapshot.members,
          snapshot.serverTime,
        ),
        loading: false,
        clearError: true,
      );
      _syncSender(snapshot.self.sharing && _foreground);
      unawaited(_syncRoutes(snapshot.meetup));
      await _announce(snapshot.meetup);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(error: failure, loading: false);
      if (failure is LiveLocationFailure && failure.featureDisabled) {
        _poll?.cancel();
      }
    } finally {
      _refreshing = false;
    }
  }

  /// Keeps the routes in step with the flag. A failure only means no lines for now:
  /// the map and the list work without them, so nothing here reaches the user.
  Future<void> _syncRoutes(LiveMeetup? meetup) async {
    if (meetup == null) {
      _routesFor = null;
      if (state.routes.isNotEmpty) state = state.copyWith(routes: const []);
      return;
    }
    final changed = meetup.id != _routesFor;
    // Someone saying yes or no changes whose lines exist, so ask right away.
    final coming = (meetup.going?.toList()?..sort())?.join(',');
    final regrouped = coming != _routesGoing;
    _routesGoing = coming;
    final every = _someoneMoving
        ? liveMovingRoutesInterval
        : liveRoutesInterval;
    final due = DateTime.now().difference(_routesAt) >= every;
    if (!changed && !regrouped && !due) return;
    _routesFor = meetup.id;
    _routesAt = DateTime.now();
    if (changed && state.routes.isNotEmpty) {
      state = state.copyWith(routes: const []);
    }
    try {
      final result = await _repo.routes(tripId);
      if (ref.mounted &&
          result.meetupId == meetup.id &&
          _routesFor == meetup.id) {
        state = state.copyWith(routes: result.routes);
      }
    } on Object {
      // Keep the lines we have; the next round tries again.
    }
  }

  /// Called by the screen when the app goes to the background and back.
  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (foreground) {
      unawaited(refresh());
    } else {
      _syncSender(false);
    }
  }

  /// True when sharing started; false when location access was refused.
  Future<bool> startSharing(int minutes) async {
    final access = await ref.read(positionSourceProvider).ensureAccess();
    if (!ref.mounted) return false;
    if (access != LocationAccess.granted) {
      state = state.copyWith(
        sender: switch (access) {
          LocationAccess.deniedForever => SenderStatus.deniedForever,
          LocationAccess.serviceOff => SenderStatus.serviceOff,
          _ => SenderStatus.denied,
        },
      );
      return false;
    }
    await _repo.startSharing(tripId, minutes);
    await refresh();
    return true;
  }

  Future<void> stopSharing() async {
    _syncSender(false);
    await _repo.stopSharing(tripId);
    await refresh();
  }

  Future<void> plantFlag({
    required double lat,
    required double lng,
    required TravelMode mode,
    String? label,
  }) async {
    await _repo.setMeetup(tripId, lat: lat, lng: lng, mode: mode, label: label);
    await refresh();
  }

  Future<void> answerFlag(String meetupId, {required bool going}) async {
    try {
      await _repo.answerMeetup(tripId, meetupId: meetupId, going: going);
    } finally {
      // Also after a refusal: the flag may have moved in the meantime.
      await refresh();
    }
  }

  Future<void> removeFlag() async {
    await _repo.clearMeetup(tripId);
    await refresh();
  }

  void dismissAnnouncement() => state = state.copyWith(clearAnnouncement: true);

  // ------------------------------------------------------------ sending

  void _syncSender(bool shouldSend) {
    if (shouldSend && _positions == null) {
      _startWatching();
    } else if (!shouldSend && _positions != null) {
      _stopWatching();
    }
  }

  void _startWatching() {
    _positions = ref
        .read(positionSourceProvider)
        .watch()
        .listen(
          _onPosition,
          onError: (Object _) {
            _stopWatching();
            state = state.copyWith(sender: SenderStatus.serviceOff);
          },
          cancelOnError: true,
        );
    _beat = Timer.periodic(_heartbeat ~/ 2, (_) {
      final last = _lastReport;
      if (last != null && DateTime.now().difference(_lastSent) >= _heartbeat) {
        unawaited(_send(last));
      }
    });
    state = state.copyWith(sender: SenderStatus.watching);
  }

  void _stopWatching() {
    _positions?.cancel();
    _positions = null;
    _beat?.cancel();
    _beat = null;
    _trailing?.cancel();
    _trailing = null;
    _lastReport = null;
    _sentReport = null;
    _offRoute = 0;
    state = state.copyWith(
      sender: state.sender == SenderStatus.watching ? SenderStatus.idle : null,
      clearSelfPosition: true,
    );
  }

  void _onPosition(PositionReport report) {
    _lastReport = report;
    state = state.copyWith(selfPosition: report);
    _sendWhenDue(report);
    _checkOffRoute(report);
  }

  /// Sends now, or once the interval is up, so the last fix before stopping is
  /// never left unsent.
  void _sendWhenDue(PositionReport report) {
    final sent = _sentReport;
    final moving =
        (report.speedMps ?? 0) >= movingSpeedMps ||
        (sent != null &&
            haversineMeters(sent.lat, sent.lng, report.lat, report.lng) >= 5);
    final every = moving ? liveSendInterval : liveStillSendInterval;
    final wait = every - DateTime.now().difference(_lastSent);
    _trailing?.cancel();
    if (wait <= Duration.zero) {
      unawaited(_send(report));
    } else {
      _trailing = Timer(wait, () {
        final last = _lastReport;
        if (last != null) unawaited(_send(last));
      });
    }
  }

  Future<void> _send(PositionReport report) async {
    _lastSent = DateTime.now();
    _sentReport = report;
    try {
      await _repo.sendPosition(tripId, report);
    } on Object catch (error) {
      // The session ran out on the server: re-read it so the screen says so.
      if (error is LiveLocationFailure && error.notSharing) {
        unawaited(refresh());
      }
      // Rate limits and short outages are ignored: the next position follows soon.
    }
  }

  /// Notices that this device left its own route, and asks for a new one.
  void _checkOffRoute(PositionReport report) {
    final selfId = ref.read(signedInUserIdProvider);
    final path = state.routes
        .where((r) => r.userId == selfId && r.isRoute)
        .firstOrNull
        ?.path;
    final precise = (report.accuracyM ?? 0) <= _offRouteAccuracyM;
    if (path == null || !precise) return;
    if (metersFromPath(path, report.lat, report.lng) <= offRouteMeters) {
      _offRoute = 0;
      return;
    }
    if (++_offRoute < 2) return;
    if (DateTime.now().difference(_reroutedAt) < _rerouteEvery) return;
    _reroutedAt = DateTime.now();
    unawaited(_reroute(report));
  }

  Future<void> _reroute(PositionReport report) async {
    // The server routes from the position it holds, so give it this one first.
    if (DateTime.now().difference(_lastSent) >= liveSendInterval) {
      await _send(report);
    }
    if (!ref.mounted) return;
    _routesAt = DateTime.fromMillisecondsSinceEpoch(0);
    await _syncRoutes(state.snapshot?.meetup);
  }

  // ------------------------------------------------------------ announcing

  Future<void> _announce(LiveMeetup? meetup) async {
    String? lastSeen;
    try {
      lastSeen = (await SharedPreferences.getInstance()).getString(
        _seenKey(tripId),
      );
    } on Object {
      // Storage unavailable: the flag is then announced once per screen visit.
    }
    if (!ref.mounted) return;
    final announce = shouldAnnounceMeetup(
      meetup: meetup,
      lastSeenId: lastSeen,
      selfId: ref.read(signedInUserIdProvider),
      isFirstLook: _firstLook,
    );
    _firstLook = false;
    if (meetup != null) {
      try {
        await (await SharedPreferences.getInstance()).setString(
          _seenKey(tripId),
          meetup.id,
        );
      } on Object {
        // ignore
      }
    }
    if (!ref.mounted) return;
    if (announce && meetup != null) {
      state = state.copyWith(announcement: meetup);
    } else if (meetup == null || state.announcement?.id != meetup.id) {
      state = state.copyWith(clearAnnouncement: true);
    }
  }
}

final liveLocationControllerProvider = NotifierProvider.autoDispose
    .family<LiveLocationController, LiveLocationState, String>(
      LiveLocationController.new,
    );
