import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the tab bar is shown over the planner. The planner is a chat and
/// keeps the whole height; a button beside its message box brings the tabs.
class TabReveal extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void hide() => state = false;
}

final tabRevealProvider = NotifierProvider<TabReveal, bool>(TabReveal.new);
