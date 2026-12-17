import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip/core/ui/app_loader.dart';
import 'package:trip/features/auth/presentation/session_controller.dart';
import 'package:trip/features/startup/presentation/intro_controller.dart';
import 'package:trip/features/startup/presentation/splash_screen.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

class _Session extends SessionController {
  _Session(this.value);
  final SessionState value;

  @override
  SessionState build() => value;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  SessionState session = const SessionChecking(),
  bool reducedMotion = false,
}) async {
  final container = ProviderContainer(
    overrides: [
      sessionControllerProvider.overrideWith(() => _Session(session)),
      introProvider.overrideWith(
        () => IntroController(initial: IntroPhase.playing),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: const SplashScreen(),
      ),
    ),
  );
  // Image decoding runs outside the fake clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump();
  return container;
}

void main() {
  testWidgets('hands over only after the animation has played', (tester) async {
    final container = await _pump(tester);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(container.read(introProvider), IntroPhase.playing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(container.read(introProvider), IntroPhase.done);
  });

  testWidgets('a tap skips to the end', (tester) async {
    final container = await _pump(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(container.read(introProvider), IntroPhase.done);
  });

  testWidgets('reduced motion does not wait', (tester) async {
    final container = await _pump(tester, reducedMotion: true);
    expect(container.read(introProvider), IntroPhase.done);
  });

  testWidgets('the retry buttons wait for the animation to end', (
    tester,
  ) async {
    await _pump(tester, session: const SessionOffline());
    expect(find.byKey(const Key('startup-retry')), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.byKey(const Key('startup-retry')), findsOneWidget);
  });

  testWidgets('nothing loads under the name unless the wait is long', (
    tester,
  ) async {
    await _pump(tester, reducedMotion: true);
    await tester.pump();
    expect(find.byType(AppLoader), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(AppLoader), findsOneWidget);
  });

  test('only the very first cold start plays in full', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await IntroController.forColdStart();
    final second = await IntroController.forColdStart();
    expect(first.duration, IntroController.firstLaunchDuration);
    expect(second.duration, IntroController.laterLaunchDuration);
  });
}
