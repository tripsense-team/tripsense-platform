import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/analytics/analytics_service.dart';
import 'core/network/gateway_client.dart';
import 'core/network/secure_cookie_storage.dart';
import 'features/startup/presentation/intro_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final cookieJar = PersistCookieJar(storage: SecureCookieStorage());
  final analyticsService = await initializeAnalyticsSafely();
  final intro = await IntroController.forColdStart();

  runApp(
    ProviderScope(
      overrides: [
        cookieJarProvider.overrideWithValue(cookieJar),
        analyticsServiceProvider.overrideWithValue(analyticsService),
        introProvider.overrideWith(() => intro),
      ],
      child: const TripSenseApp(),
    ),
  );
}
