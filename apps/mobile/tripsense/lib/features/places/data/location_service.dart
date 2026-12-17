import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/place.dart';

/// Device position, behind an interface so screens stay testable.
abstract interface class LocationService {
  /// Current position, or null when location is off or permission denied.
  /// Never throws: callers just hide distance-related UI.
  ///
  /// With [prompt] false the OS permission dialog is never shown: only an
  /// already-granted permission is used (passive distance display).
  Future<GeoPoint?> current({bool prompt = true});
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<GeoPoint?> current({bool prompt = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && prompt) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        // The Play Services client asks to turn on "Location Accuracy", which
        // is too much for a distance label.
        locationSettings: defaultTargetPlatform == TargetPlatform.android
            ? AndroidSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: const Duration(seconds: 8),
                forceLocationManager: true,
              )
            : const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 8),
              ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on Object {
      return null;
    }
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

/// Opens [uri] in the external maps app; false when nothing could handle it.
typedef UriLauncher = Future<bool> Function(Uri uri);

final uriLauncherProvider = Provider<UriLauncher>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
