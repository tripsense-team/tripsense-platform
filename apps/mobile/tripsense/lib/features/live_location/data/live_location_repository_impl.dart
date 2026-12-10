import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_sanitizer.dart';
import '../../../core/network/gateway_client.dart';
import '../domain/live_location.dart';
import '../domain/live_location_repository.dart';

final liveLocationRepositoryProvider = Provider<LiveLocationRepository>(
  (ref) => LiveLocationRepositoryImpl(ref.watch(gatewayClientProvider)),
);

String _base(String tripId) =>
    '/api/trips/${Uri.encodeComponent(tripId)}/live-location';

double? _num(Object? value) {
  if (value is! num) return null;
  final v = value.toDouble();
  return v.isFinite ? v : null;
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

LiveMember? _memberFromJson(Object? json) {
  if (json is! Map) return null;
  final id = _text(json['userId']);
  final lat = _num(json['lat']);
  final lng = _num(json['lng']);
  final updatedAt = _time(json['updatedAt']);
  final until = _time(json['sharingUntil']);
  if (id == null ||
      lat == null ||
      lng == null ||
      updatedAt == null ||
      until == null) {
    return null;
  }
  return LiveMember(
    userId: id,
    lat: lat,
    lng: lng,
    accuracyM: _num(json['accuracyM']),
    speedMps: _num(json['speedMps']),
    headingDeg: _num(json['headingDeg']),
    updatedAt: updatedAt,
    sharingUntil: until,
    stale: json['stale'] == true,
  );
}

LiveMeetup? meetupFromJson(Object? json) {
  if (json is! Map) return null;
  final id = _text(json['id']);
  final lat = _num(json['lat']);
  final lng = _num(json['lng']);
  final by = _text(json['setByUserId']);
  final setAt = _time(json['setAt']);
  final expires = _time(json['expiresAt']);
  if (id == null ||
      lat == null ||
      lng == null ||
      by == null ||
      setAt == null ||
      expires == null) {
    return null;
  }
  return LiveMeetup(
    id: id,
    lat: lat,
    lng: lng,
    label: _text(json['label']),
    travelMode: parseTravelMode(json['travelMode']),
    setByUserId: by,
    setAt: setAt,
    expiresAt: expires,
    going: _ids(json['goingUserIds']),
    declined: _ids(json['declinedUserIds']) ?? const {},
  );
}

Set<String>? _ids(Object? json) =>
    json is List ? {for (final id in json) ?_text(id)} : null;

LiveTravel? _travelFromJson(Object? json) {
  if (json is! Map) return null;
  final computedAt = _time(json['computedAt']);
  final raw = json['members'];
  if (computedAt == null || raw is! List) return null;
  final members = <TravelMemberInfo>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final id = _text(item['userId']);
    final distance = _num(item['distanceM']);
    final duration = _num(item['durationS']);
    if (id == null || distance == null || duration == null) continue;
    members.add(
      TravelMemberInfo(
        userId: id,
        distanceM: distance,
        durationS: duration,
        isRoute: item['source'] == 'ROUTE',
      ),
    );
  }
  return LiveTravel(
    mode: parseTravelMode(json['mode']),
    computedAt: computedAt,
    members: members,
  );
}

LiveSnapshot snapshotFromJson(Map<String, dynamic> json) {
  final self = json['self'];
  return LiveSnapshot(
    serverTime: _time(json['serverTime']) ?? DateTime.now().toUtc(),
    members: [
      for (final raw
          in (json['members'] is List ? json['members'] as List : []))
        ?_memberFromJson(raw),
    ],
    self: self is Map
        ? SelfSharing(
            sharing: self['sharing'] == true,
            until: _time(self['sharingUntil']),
          )
        : const SelfSharing(sharing: false),
    meetup: meetupFromJson(json['meetup']),
    travel: _travelFromJson(json['travel']),
  );
}

LiveRoute? _routeFromJson(Object? json) {
  if (json is! Map) return null;
  final id = _text(json['userId']);
  final distance = _num(json['distanceM']);
  final duration = _num(json['durationS']);
  final computedAt = _time(json['computedAt']);
  if (id == null ||
      distance == null ||
      duration == null ||
      computedAt == null) {
    return null;
  }
  List<RoutePoint>? path;
  final raw = json['path'];
  if (raw is List) {
    final points = <RoutePoint>[];
    for (final item in raw) {
      if (item is! List || item.length < 2) continue;
      final lng = _num(item[0]);
      final lat = _num(item[1]);
      if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
        continue;
      }
      points.add((lat: lat, lng: lng));
    }
    if (points.length >= 2) path = points;
  }
  return LiveRoute(
    userId: id,
    isRoute: json['source'] == 'ROUTE' && path != null,
    distanceM: distance,
    durationS: duration,
    computedAt: computedAt,
    path: path,
  );
}

LiveRoutes routesFromJson(Map<String, dynamic> json) => LiveRoutes(
  meetupId: _text(json['meetupId']),
  mode: json['mode'] == null ? null : parseTravelMode(json['mode']),
  routes: [
    for (final raw in (json['routes'] is List ? json['routes'] as List : []))
      ?_routeFromJson(raw),
  ],
);

class LiveLocationRepositoryImpl implements LiveLocationRepository {
  LiveLocationRepositoryImpl(this._dio);

  final Dio _dio;

  /// Like [guardApi], but keeps the server's error code (e.g. FEATURE_DISABLED).
  Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      final failure = normalizeDioFailure(error);
      final data = error.response?.data;
      throw LiveLocationFailure(
        type: failure.type,
        statusCode: failure.statusCode,
        serverMessage: failure.serverMessage,
        incidentId: failure.incidentId,
        code: data is Map ? _text(data['code']) : null,
      );
    } on TypeError {
      throw AppFailure(
        type: AppFailureType.unknown,
        incidentId: createIncidentReference(),
      );
    }
  }

  Map<String, dynamic> _data(Response<dynamic> response) {
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! Map<String, dynamic>) {
      throw const AppFailure(type: AppFailureType.unknown);
    }
    return data;
  }

  @override
  Future<LiveSnapshot> snapshot(String tripId) => _call(() async {
    final response = await _dio.get<dynamic>(_base(tripId));
    return snapshotFromJson(_data(response));
  });

  @override
  Future<LiveRoutes> routes(String tripId) => _call(() async {
    final response = await _dio.get<dynamic>('${_base(tripId)}/routes');
    return routesFromJson(_data(response));
  });

  @override
  Future<SharingGrant> startSharing(String tripId, int minutes) => _call(
    () async {
      final response = await _dio.put<dynamic>(
        '${_base(tripId)}/sharing',
        data: {'durationMinutes': minutes},
      );
      final data = _data(response);
      final expires = _time(data['expiresAt']);
      if (expires == null) throw const AppFailure(type: AppFailureType.unknown);
      return SharingGrant(
        expiresAt: expires,
        serverTime: _time(data['serverTime']) ?? DateTime.now().toUtc(),
      );
    },
  );

  @override
  Future<void> stopSharing(String tripId) => _call(() async {
    await _dio.delete<dynamic>('${_base(tripId)}/sharing');
  });

  @override
  Future<void> sendPosition(String tripId, PositionReport report) =>
      _call(() async {
        await _dio.put<dynamic>(
          _base(tripId),
          data: {
            'lat': report.lat,
            'lng': report.lng,
            'accuracyM': ?report.accuracyM,
            'speedMps': ?report.speedMps,
            'headingDeg': ?report.headingDeg,
          },
        );
      });

  @override
  Future<LiveMeetup> setMeetup(
    String tripId, {
    required double lat,
    required double lng,
    required TravelMode mode,
    String? label,
  }) => _call(() async {
    final response = await _dio.put<dynamic>(
      '${_base(tripId)}/meetup',
      data: {
        'lat': lat,
        'lng': lng,
        'travelMode': mode.wire,
        if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
      },
    );
    final meetup = meetupFromJson(_data(response));
    if (meetup == null) throw const AppFailure(type: AppFailureType.unknown);
    return meetup;
  });

  @override
  Future<void> answerMeetup(
    String tripId, {
    required String meetupId,
    required bool going,
  }) => _call(() async {
    await _dio.put<dynamic>(
      '${_base(tripId)}/meetup/response',
      data: {'meetupId': meetupId, 'going': going},
    );
  });

  @override
  Future<void> clearMeetup(String tripId) => _call(() async {
    await _dio.delete<dynamic>('${_base(tripId)}/meetup');
  });
}
