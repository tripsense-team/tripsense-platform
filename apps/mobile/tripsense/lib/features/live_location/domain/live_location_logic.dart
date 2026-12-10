/// Pure rules of group live location: colours, movement, trend, arrival and the
/// once-per-device flag announcement. Mirrors the web module so both clients agree.
library;

import 'dart:math' as math;

import 'live_location.dart';

/// One colour per member, the same on every device: members are ordered by user
/// id and take the palette in turn. The web uses the same list in the same order.
const memberColors = <int>[
  0xFFE8590C,
  0xFF1C7ED6,
  0xFF2F9E44,
  0xFFAE3EC9,
  0xFFF08C00,
  0xFF0CA678,
  0xFFD6336C,
  0xFF4263EB,
  0xFF9C5B21,
  0xFF1098AD,
  0xFFC92A2A,
  0xFF5F3DC4,
];

Map<String, int> assignMemberColors(Iterable<String> userIds) {
  final sorted = userIds.toSet().toList()..sort();
  return {
    for (var i = 0; i < sorted.length; i++)
      sorted[i]: memberColors[i % memberColors.length],
  };
}

/// First letter of [name], upper-cased; "?" when there is none.
String initialOf(String? name) {
  final trimmed = (name ?? '').trim();
  if (trimmed.isEmpty) return '?';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}

double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

bool isValidCoordinate(double lat, double lng) =>
    lat.isFinite && lng.isFinite && lat.abs() <= 90 && lng.abs() <= 180;

/// Metres below 1 km ("850 m"), kilometres with one decimal from 1 km ("1.5 km").
String formatDistance(double meters, {String decimalSeparator = '.'}) {
  if (!meters.isFinite || meters < 0) return '';
  if (meters < 1000) return '${meters.round()} m';
  final km = (meters / 1000)
      .toStringAsFixed(1)
      .replaceAll('.', decimalSeparator);
  return '$km km';
}

/// Whole minutes, at least 1 ("3 min"); "1 h 05" style from 60 minutes.
String formatDuration(
  double seconds, {
  String minUnit = 'min',
  String hourUnit = 'h',
}) {
  if (!seconds.isFinite || seconds < 0) return '';
  final minutes = math.max(1, (seconds / 60).round());
  if (minutes < 60) return '$minutes $minUnit';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0
      ? '$hours $hourUnit'
      : '$hours $hourUnit ${rest.toString().padLeft(2, '0')}';
}

/// At or above this a member counts as moving rather than standing still.
const movingSpeedMps = 0.7;
const _historyWindow = Duration(seconds: 60);
const _trendMinGap = Duration(seconds: 10);
const _trendSteadyMeters = 10.0;

/// Compass direction from the first point to the second, 0–360 clockwise from north.
double bearingDegrees(double lat1, double lng1, double lat2, double lng2) {
  double rad(double deg) => deg * math.pi / 180;
  final dLng = rad(lng2 - lng1);
  final y = math.sin(dLng) * math.cos(rad(lat2));
  final x =
      math.cos(rad(lat1)) * math.sin(rad(lat2)) -
      math.sin(rad(lat1)) * math.cos(rad(lat2)) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// A shorter step than this says nothing about direction: it is GPS noise.
const _headingMinMeters = 3.0;

class Sample {
  const Sample(this.at, this.lat, this.lng, [this.headingDeg]);

  final DateTime at;
  final double lat;
  final double lng;

  /// The way the member was last known to be heading.
  final double? headingDeg;
}

typedef History = Map<String, List<Sample>>;

/// Adds the latest positions to [history] and forgets samples past the window.
History recordSamples(
  History history,
  Iterable<LiveMember> members,
  DateTime now,
) {
  final next = <String, List<Sample>>{};
  for (final member in members) {
    final samples = [...?history[member.userId]];
    if (samples.isEmpty || samples.last.at != member.updatedAt) {
      samples.add(
        Sample(
          member.updatedAt,
          member.lat,
          member.lng,
          _headingAfter(samples.lastOrNull, member),
        ),
      );
    }
    next[member.userId] = [
      for (final s in samples)
        if (now.difference(s.at) <= _historyWindow) s,
    ];
  }
  return next;
}

/// The device's heading, else the direction of the last step, else what it was.
double? _headingAfter(Sample? previous, LiveMember member) {
  if (member.headingDeg != null) return member.headingDeg;
  if (previous == null) return null;
  final moved = haversineMeters(
    previous.lat,
    previous.lng,
    member.lat,
    member.lng,
  );
  return moved >= _headingMinMeters
      ? bearingDegrees(previous.lat, previous.lng, member.lat, member.lng)
      : previous.headingDeg;
}

enum Movement { moving, still }

class MovementInfo {
  const MovementInfo(this.state, this.speedMps);

  final Movement state;
  final double? speedMps;
}

/// The device's own speed wins; without it, speed comes from the two latest samples.
MovementInfo movementOf(LiveMember member, List<Sample> samples) {
  final reported = member.speedMps;
  if (reported != null) {
    return MovementInfo(
      reported >= movingSpeedMps ? Movement.moving : Movement.still,
      reported,
    );
  }
  if (samples.length >= 2) {
    final a = samples[samples.length - 2];
    final b = samples[samples.length - 1];
    final seconds = b.at.difference(a.at).inMilliseconds / 1000;
    if (seconds >= 1) {
      final speed = haversineMeters(a.lat, a.lng, b.lat, b.lng) / seconds;
      return MovementInfo(
        speed >= movingSpeedMps ? Movement.moving : Movement.still,
        speed,
      );
    }
  }
  return const MovementInfo(Movement.still, null);
}

enum Trend { closer, farther, steady, unknown }

class TrendInfo {
  const TrendInfo(this.trend, this.deltaMeters);

  final Trend trend;
  final double deltaMeters;
}

/// Compares the distance to the flag now with the latest sample at least 10 s back.
TrendInfo trendToFlag(List<Sample> samples, LiveMeetup? meetup) {
  if (meetup == null || samples.length < 2) {
    return const TrendInfo(Trend.unknown, 0);
  }
  final latest = samples.last;
  Sample? reference;
  for (final s in samples.reversed) {
    if (latest.at.difference(s.at) >= _trendMinGap) {
      reference = s;
      break;
    }
  }
  if (reference == null) return const TrendInfo(Trend.unknown, 0);
  final now = haversineMeters(latest.lat, latest.lng, meetup.lat, meetup.lng);
  final before = haversineMeters(
    reference.lat,
    reference.lng,
    meetup.lat,
    meetup.lng,
  );
  final delta = now - before;
  if (delta <= -_trendSteadyMeters) return TrendInfo(Trend.closer, delta);
  if (delta >= _trendSteadyMeters) return TrendInfo(Trend.farther, delta);
  return TrendInfo(Trend.steady, delta);
}

bool hasArrived(double lat, double lng, LiveMeetup? meetup) =>
    meetup != null &&
    haversineMeters(lat, lng, meetup.lat, meetup.lng) <= arrivedMeters;

/// Whether to announce the flag: it must be new on this device (different id from
/// the last one seen) and not planted by the viewer. The first look only records it.
bool shouldAnnounceMeetup({
  required LiveMeetup? meetup,
  required String? lastSeenId,
  required String? selfId,
  required bool isFirstLook,
}) {
  if (meetup == null || isFirstLook) return false;
  if (meetup.id == lastSeenId) return false;
  return meetup.setByUserId != selfId;
}

/// Who a member is, as far as the trip's member list knows.
class MemberIdentity {
  const MemberIdentity({
    required this.userId,
    this.displayName,
    this.email,
    this.avatarUrl,
  });

  final String userId;
  final String? displayName;
  final String? email;
  final String? avatarUrl;
}

class MemberView {
  const MemberView({
    required this.userId,
    required this.name,
    required this.initial,
    required this.color,
    required this.isSelf,
    required this.lat,
    required this.lng,
    required this.stale,
    required this.ageSeconds,
    required this.movement,
    required this.trend,
    required this.arrived,
    this.headingDeg,
    this.speedMps,
    this.distanceM,
    this.durationS,
    this.isRoute,
    this.answer,
  });

  /// Null when there is no flag.
  final FlagAnswer? answer;

  final String userId;
  final String name;
  final String initial;
  final int color;
  final bool isSelf;
  final double lat;
  final double lng;
  final double? headingDeg;
  final bool stale;

  /// Seconds since the last position, by the server's clock.
  final int ageSeconds;
  final Movement movement;
  final double? speedMps;
  final Trend trend;
  final bool arrived;
  final double? distanceM;
  final double? durationS;

  /// True road distance, false straight-line estimate, null when there is no flag.
  final bool? isRoute;
}

/// The name user-service invents for someone who has not entered one yet.
final _generatedName = RegExp(
  r'^TripSense traveler [0-9A-F]{8}$',
  caseSensitive: false,
);

/// The name a member typed in their profile, or null when they have none (or only a made-up one).
String? chosenName(String? displayName) {
  final name = displayName?.trim();
  if (name == null || name.isEmpty || _generatedName.hasMatch(name)) {
    return null;
  }
  return name;
}

String _nameOf(MemberIdentity? identity, String fallback, String userId) {
  final display = chosenName(identity?.displayName);
  if (display != null) return display;
  final local = identity?.email?.split('@').first.trim();
  if (local != null && local.isNotEmpty) return local;
  // Nothing typed and no email: use the account's generated name so people stay
  // tell-apart-able, else a short id.
  final generated = identity?.displayName?.trim();
  if (generated != null && generated.isNotEmpty) return generated;
  final compact = userId.replaceAll('-', '');
  return '$fallback ${compact.substring(0, compact.length < 4 ? compact.length : 4).toUpperCase()}'
      .trim();
}

/// Everything the list and the map need about each sharing member. Yourself comes
/// first. [identities] should list every trip member so colours stay stable.
List<MemberView> buildMemberViews({
  required LiveSnapshot snapshot,
  required List<MemberIdentity> identities,
  required String? selfId,
  required History history,
  required String fallbackName,

  /// Routes being drawn. A road route's distance and time replace the snapshot's
  /// figures for that member, so the list always agrees with the line on the map.
  List<LiveRoute> routes = const [],

  /// This device's latest fix: your own dot follows it without waiting for the
  /// server to echo it back.
  PositionReport? selfPosition,
}) {
  final byId = {for (final m in identities) m.userId: m};
  final drawn = {
    for (final r in routes)
      if (r.isRoute && r.path != null) r.userId: r,
  };
  final colors = assignMemberColors([
    ...identities.map((m) => m.userId),
    ...snapshot.members.map((m) => m.userId),
  ]);
  final travel = {
    for (final t in snapshot.travel?.members ?? const <TravelMemberInfo>[])
      t.userId: t,
  };
  final meetup = snapshot.meetup;

  final views = <MemberView>[];
  for (final member in snapshot.members) {
    final name = _nameOf(byId[member.userId], fallbackName, member.userId);
    final samples = history[member.userId] ?? const <Sample>[];
    final local = member.userId == selfId ? selfPosition : null;
    final lat = local?.lat ?? member.lat;
    final lng = local?.lng ?? member.lng;
    final localSpeed = local?.speedMps;
    final movement = localSpeed == null
        ? movementOf(member, samples)
        : MovementInfo(
            localSpeed >= movingSpeedMps ? Movement.moving : Movement.still,
            localSpeed,
          );
    final heading =
        local?.headingDeg ??
        samples.lastOrNull?.headingDeg ??
        member.headingDeg;
    final drawnRoute = drawn[member.userId];
    final route = travel[member.userId];
    final straight = meetup == null
        ? null
        : haversineMeters(lat, lng, meetup.lat, meetup.lng);
    // The route was computed earlier, so only what is still ahead counts.
    final left = drawnRoute == null
        ? 1.0
        : shareAhead(drawnRoute.path!, lat, lng);
    views.add(
      MemberView(
        userId: member.userId,
        name: name,
        initial: initialOf(name),
        color: colors[member.userId] ?? 0xFF868E96,
        isSelf: member.userId == selfId,
        lat: lat,
        lng: lng,
        headingDeg: heading,
        stale: member.stale,
        ageSeconds: math.max(
          0,
          snapshot.serverTime.difference(member.updatedAt).inSeconds,
        ),
        movement: movement.state,
        speedMps: movement.speedMps,
        answer: meetup?.answerOf(member.userId),
        trend: trendToFlag(samples, meetup).trend,
        arrived: hasArrived(lat, lng, meetup),
        // No distance or time for someone who is not coming.
        distanceM: meetup?.answerOf(member.userId) != FlagAnswer.going
            ? null
            : drawnRoute == null
            ? route?.distanceM ?? straight
            : drawnRoute.distanceM * left,
        durationS: meetup?.answerOf(member.userId) != FlagAnswer.going
            ? null
            : drawnRoute == null
            ? route?.durationS
            : drawnRoute.durationS * left,
        isRoute: meetup == null
            ? null
            : (drawnRoute != null || (route?.isRoute ?? false)),
      ),
    );
  }
  views.sort((a, b) => (b.isSelf ? 1 : 0) - (a.isSelf ? 1 : 0));
  return views;
}

// ---------------------------------------------------------------- route lines

/// One line to draw: a member's way to the flag.
class RouteLine {
  const RouteLine({
    required this.userId,
    required this.color,
    required this.points,
    required this.selected,
    required this.faded,
    this.isSelf = false,
    this.offset = 0,
  });

  final String userId;
  final int color;
  final bool isSelf;

  /// Pixels to the side of the road, so people sharing a road keep their own line.
  final double offset;
  final List<RoutePoint> points;
  final bool selected;

  /// Another member is picked, so this line is drawn faded.
  final bool faded;
}

({double x, double y}) _local(double lng, double lat, double refLat) {
  const perDegree = math.pi * 6371000 / 180;
  return (
    x: lng * perDegree * math.cos(refLat * math.pi / 180),
    y: lat * perDegree,
  );
}

/// The route from the member's current position onward. It is cut at the point of
/// the route nearest to the member; far from every segment it stays whole, because
/// cutting would draw a misleading stub.
List<RoutePoint> trimPathToPosition(
  List<RoutePoint> path,
  double lat,
  double lng, {
  double maxOffsetM = 150,
}) {
  if (path.length < 2) return List.of(path);
  final nearest = _nearestOnPath(path, lat, lng);
  if (nearest.meters > maxOffsetM) return List.of(path);
  final from = path[nearest.index];
  final to = path[nearest.index + 1];
  final start = (
    lat: from.lat + (to.lat - from.lat) * nearest.t,
    lng: from.lng + (to.lng - from.lng) * nearest.t,
  );
  return [start, ...path.sublist(nearest.index + 1)];
}

double _pathMeters(List<RoutePoint> path) {
  var total = 0.0;
  for (var i = 0; i + 1 < path.length; i++) {
    total += haversineMeters(
      path[i].lat,
      path[i].lng,
      path[i + 1].lat,
      path[i + 1].lng,
    );
  }
  return total;
}

/// How much of [path] is still ahead of a position, from 1 (all) down to 0.
double shareAhead(List<RoutePoint> path, double lat, double lng) {
  final whole = _pathMeters(path);
  if (whole <= 0) return 1;
  return (_pathMeters(trimPathToPosition(path, lat, lng)) / whole).clamp(0, 1);
}

/// Metres from a position to the closest point of [path].
double metersFromPath(List<RoutePoint> path, double lat, double lng) =>
    path.length < 2 ? double.infinity : _nearestOnPath(path, lat, lng).meters;

({int index, double t, double meters}) _nearestOnPath(
  List<RoutePoint> path,
  double lat,
  double lng,
) {
  final me = _local(lng, lat, lat);
  var bestIndex = 0;
  var bestT = 0.0;
  var bestDistance = double.infinity;
  for (var i = 0; i + 1 < path.length; i++) {
    final a = _local(path[i].lng, path[i].lat, lat);
    final b = _local(path[i + 1].lng, path[i + 1].lat, lat);
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : (((me.x - a.x) * dx + (me.y - a.y) * dy) / lengthSquared).clamp(
            0.0,
            1.0,
          );
    final distance = math.sqrt(
      math.pow(me.x - (a.x + t * dx), 2) + math.pow(me.y - (a.y + t * dy), 2),
    );
    if (distance < bestDistance) {
      bestDistance = distance;
      bestIndex = i;
      bestT = t;
    }
  }
  return (index: bestIndex, t: bestT, meters: bestDistance);
}

bool _validPath(List<RoutePoint>? path) =>
    path != null &&
    path.length >= 2 &&
    path.every(
      (p) =>
          p.lat.isFinite &&
          p.lng.isFinite &&
          p.lat.abs() <= 90 &&
          p.lng.abs() <= 180,
    );

/// Lines for the map: each road route in the member's colour. Without a road
/// route nothing is drawn. The picked member is drawn last, the others fade.
List<RouteLine> buildRouteLines({
  required List<LiveRoute> routes,
  required List<MemberView> members,
  required LiveMeetup? meetup,
  required String? selectedUserId,

  /// When false only your own line is hidden; everyone else's stays.
  required bool showAll,
}) {
  if (meetup == null) return const [];
  final byId = {for (final m in members) m.userId: m};
  final hasSelection =
      selectedUserId != null && byId.containsKey(selectedUserId);
  final lines = <RouteLine>[];
  for (final route in routes) {
    final member = byId[route.userId];
    if (member == null || member.arrived) continue;
    if (meetup.answerOf(member.userId) != FlagAnswer.going) continue;
    final selected = member.userId == selectedUserId;
    if (!showAll && member.isSelf) continue;
    // Only real roads are drawn: a straight line would cut through houses and
    // rivers.
    if (!route.isRoute || !_validPath(route.path)) continue;
    final points = trimPathToPosition(route.path!, member.lat, member.lng);
    if (points.length < 2) continue;
    lines.add(
      RouteLine(
        userId: member.userId,
        color: member.color,
        points: points,
        selected: selected,
        faded: hasSelection && !selected,
        isSelf: member.isSelf,
      ),
    );
  }
  _spreadSideBySide(lines);
  lines.sort((a, b) => (a.selected ? 1 : 0) - (b.selected ? 1 : 0));
  return lines;
}

const _lineStepPx = 6.0;
const _lineSpreadPx = 24.0;

/// Gives every line its own lane, in user id order so it keeps the same side.
void _spreadSideBySide(List<RouteLine> lines) {
  if (lines.length < 2) return;
  final order = [for (final line in lines) line.userId]..sort();
  final step = math.min(_lineStepPx, _lineSpreadPx / (lines.length - 1));
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    lines[i] = RouteLine(
      userId: line.userId,
      color: line.color,
      points: line.points,
      selected: line.selected,
      faded: line.faded,
      isSelf: line.isSelf,
      offset: (order.indexOf(line.userId) - (order.length - 1) / 2) * step,
    );
  }
}
