import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum IntroPhase {
  /// No opening animation in this run (the default, and what tests get).
  off,

  /// The splash screen is animating; the router stays on it.
  playing,

  /// The animation has finished and handed over to the app.
  done,
}

class IntroController extends Notifier<IntroPhase> {
  IntroController({
    this.initial = IntroPhase.off,
    this.duration = firstLaunchDuration,
  });

  static const firstLaunchDuration = Duration(milliseconds: 2600);
  static const laterLaunchDuration = Duration(milliseconds: 1500);
  static const _seenKey = 'tripsense:intro-seen';

  final IntroPhase initial;
  final Duration duration;

  /// The controller for a real cold start: full length the first time the app
  /// is opened, shorter after that.
  static Future<IntroController> forColdStart() async {
    var seen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(_seenKey) ?? false;
      if (!seen) await prefs.setBool(_seenKey, true);
    } on Object {
      // Without storage it simply plays in full again.
    }
    return IntroController(
      initial: IntroPhase.playing,
      duration: seen ? laterLaunchDuration : firstLaunchDuration,
    );
  }

  @override
  IntroPhase build() => initial;

  void finish() {
    if (state == IntroPhase.playing) state = IntroPhase.done;
  }
}

final introProvider = NotifierProvider<IntroController, IntroPhase>(
  IntroController.new,
);
