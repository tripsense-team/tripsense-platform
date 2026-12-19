import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Android emulator -> API Gateway of the local docker compose stack, published
/// on host port 18080 by env/compose.local.yml (see README for iOS/device).
const defaultApiBaseUrl = 'http://10.0.2.2:18080';

class AppConfig {
  const AppConfig({
    this.apiBaseUrl = const String.fromEnvironment(
      'TRIPSENSE_API_BASE_URL',
      defaultValue: defaultApiBaseUrl,
    ),
    this.mapvinaApiKey = const String.fromEnvironment('MAPVINA_API_KEY'),
    this.googleServerClientId = const String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
    ),
    this.googleIosClientId = const String.fromEnvironment(
      'GOOGLE_IOS_CLIENT_ID',
    ),
  });

  /// Google OAuth *iOS* client ID (public). Without it, and the URL scheme the
  /// iOS build adds from it, Google's SDK throws on iOS, so the button stays off.
  final String googleIosClientId;

  /// Single entry point for all backend traffic. Never point at a service port.
  final String apiBaseUrl;

  /// MapVina tile key, injected at build time (`--dart-define-from-file`),
  /// never committed. Same key family the web uses (NEXT_PUBLIC_MAPVINA_API_KEY).
  final String mapvinaApiKey;

  /// Google OAuth *web* client ID (public, as on the web app). Google Sign-In
  /// puts it in the ID token so the backend accepts the token. Injected at
  /// build time; empty disables the Google button.
  final String googleServerClientId;

  /// MapVina vector style (as on the web), or null when no key is configured
  /// (the map then falls back to open raster tiles).
  String? get mapStyleUrl => mapvinaApiKey.isEmpty
      ? null
      : 'https://maps.mapvina.com/styles/v2/streets.json'
            '?key=${Uri.encodeQueryComponent(mapvinaApiKey)}';
}

final appConfigProvider = Provider<AppConfig>((ref) => const AppConfig());
