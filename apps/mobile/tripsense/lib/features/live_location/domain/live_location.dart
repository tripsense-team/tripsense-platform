/// Group live location of one trip (trip-service `/api/trips/{id}/live-location`).
library;

import '../../../core/errors/app_failure.dart';

enum TravelMode {
  walk,
  moto,
  car;

  String get wire => name;
}

TravelMode parseTravelMode(Object? value) => switch (value) {
  'walk' => TravelMode.walk,
  'car' => TravelMode.car,
  _ => TravelMode.moto,
};

/// How far a position may be from the flag to count as "arrived".
const arrivedMeters = 50.0;

class LiveMember {
  const LiveMember({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.updatedAt,
    required this.sharingUntil,
    this.accuracyM,
    this.speedMps,
    this.headingDeg,
    this.stale = false,
  });

  final String userId;
  final double lat;
  final double lng;
  final double? accuracyM;
  final double? speedMps;
  final double? headingDeg;
  final DateTime updatedAt;
  final DateTime sharingUntil;
  final bool stale;
}

/// A member's answer to "are you coming to this flag?".
enum FlagAnswer { going, declined, pending }

class LiveMeetup {
  const LiveMeetup({
    required this.id,
    required this.lat,
    required this.lng,
    required this.travelMode,
    required this.setByUserId,
    required this.setAt,
    required this.expiresAt,
    this.label,
    this.going,
    this.declined = const {},
  });

  /// Who said they are coming; null from a server that does not ask.
  final Set<String>? going;
  final Set<String> declined;

  FlagAnswer answerOf(String userId) {
    final coming = going;
    if (coming == null || coming.contains(userId)) return FlagAnswer.going;
    return declined.contains(userId) ? FlagAnswer.declined : FlagAnswer.pending;
  }

  final String id;
  final double lat;
  final double lng;
  final String? label;
  final TravelMode travelMode;
  final String setByUserId;
  final DateTime setAt;
  final DateTime expiresAt;
}

class TravelMemberInfo {
  const TravelMemberInfo({
    required this.userId,
    required this.distanceM,
    required this.durationS,
    required this.isRoute,
  });

  final String userId;
  final double distanceM;
  final double durationS;

  /// True for a road distance, false for a straight-line estimate.
  final bool isRoute;
}

class LiveTravel {
  const LiveTravel({
    required this.mode,
    required this.computedAt,
    required this.members,
  });

  final TravelMode mode;
  final DateTime computedAt;
  final List<TravelMemberInfo> members;
}

/// One member's route to the flag. [path] is null for a straight-line estimate.
class LiveRoute {
  const LiveRoute({
    required this.userId,
    required this.isRoute,
    required this.distanceM,
    required this.durationS,
    required this.computedAt,
    this.path,
  });

  final String userId;

  /// True for a road route (with a [path]), false for a straight-line estimate.
  final bool isRoute;
  final double distanceM;
  final double durationS;
  final DateTime computedAt;

  /// The road, from where the member was to the flag, as (lat, lng) pairs.
  final List<RoutePoint>? path;
}

/// A latitude and longitude on a route.
typedef RoutePoint = ({double lat, double lng});

/// The routes of everyone sharing to the current flag.
class LiveRoutes {
  const LiveRoutes({this.meetupId, this.mode, this.routes = const []});

  final String? meetupId;
  final TravelMode? mode;
  final List<LiveRoute> routes;
}

class SelfSharing {
  const SelfSharing({required this.sharing, this.until});

  final bool sharing;
  final DateTime? until;
}

class LiveSnapshot {
  const LiveSnapshot({
    required this.serverTime,
    required this.members,
    required this.self,
    this.meetup,
    this.travel,
  });

  final DateTime serverTime;
  final List<LiveMember> members;
  final SelfSharing self;
  final LiveMeetup? meetup;
  final LiveTravel? travel;
}

class SharingGrant {
  const SharingGrant({required this.expiresAt, required this.serverTime});

  final DateTime expiresAt;
  final DateTime serverTime;
}

/// One position of this device, as sent to the server.
class PositionReport {
  const PositionReport({
    required this.lat,
    required this.lng,
    this.accuracyM,
    this.speedMps,
    this.headingDeg,
  });

  final double lat;
  final double lng;
  final double? accuracyM;
  final double? speedMps;
  final double? headingDeg;
}

/// An API failure that also carries the server's error code, when it sent one.
class LiveLocationFailure extends AppFailure {
  const LiveLocationFailure({
    required super.type,
    super.statusCode,
    super.serverMessage,
    super.incidentId,
    this.code,
  });

  final String? code;

  bool get featureDisabled => code == 'FEATURE_DISABLED';
  bool get notSharing => code == 'LIVE_LOCATION_NOT_SHARING';
}
