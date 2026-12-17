import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/live_location.dart';

enum LocationAccess { granted, denied, deniedForever, serviceOff }

/// The device's position, behind an interface so tests never touch the platform.
abstract interface class PositionSource {
  /// Asks for "while in use" permission if needed. Never throws.
  Future<LocationAccess> ensureAccess();

  /// Opens the system page where [access] can be changed.
  Future<void> openSettings(LocationAccess access);

  /// Positions while subscribed (every ~3 m moved). Errors end the stream.
  Stream<PositionReport> watch();
}

class GeolocatorPositionSource implements PositionSource {
  const GeolocatorPositionSource();

  @override
  Future<LocationAccess> ensureAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceOff;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return switch (permission) {
        LocationPermission.deniedForever => LocationAccess.deniedForever,
        LocationPermission.denied => LocationAccess.denied,
        _ => LocationAccess.granted,
      };
    } on Object {
      return LocationAccess.denied;
    }
  }

  @override
  Future<void> openSettings(LocationAccess access) async {
    if (access == LocationAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Stream<PositionReport>
  watch() => Geolocator.getPositionStream(locationSettings: _settings).map(
    (p) => PositionReport(
      lat: p.latitude,
      lng: p.longitude,
      accuracyM: _inRange(p.accuracy, 0, 5000),
      speedMps: _inRange(p.speed, 0, 100),
      // Heading is meaningless while standing still; the platform reports 0 then.
      headingDeg: p.speed >= 0.5 ? _inRange(p.heading, 0, 360) : null,
    ),
  );

  /// On Android the Play Services client answers a subscription with a
  /// "Location Accuracy" dialog. The dialog pauses the app, resuming
  /// resubscribes, and "No thanks" brings it straight back, so the platform
  /// location manager is used instead.
  static LocationSettings get _settings =>
      defaultTargetPlatform == TargetPlatform.android
      ? AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3,
          forceLocationManager: true,
        )
      : const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3,
        );

  static double? _inRange(double value, double min, double max) =>
      value.isFinite && value >= min && value <= max ? value : null;
}

final positionSourceProvider = Provider<PositionSource>(
  (ref) => const GeolocatorPositionSource(),
);
