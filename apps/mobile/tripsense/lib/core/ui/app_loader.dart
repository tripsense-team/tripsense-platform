import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import '../../l10n/gen/app_localizations.dart';

/// The app's loading mark: a thin ring in the text colour. Holds still when
/// the system turns animations off.
class AppLoader extends StatelessWidget {
  const AppLoader({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: CircularProgressIndicator(
      value: MediaQuery.disableAnimationsOf(context) ? 0.7 : null,
      strokeWidth: 2.5,
      strokeCap: StrokeCap.round,
      color: context.colors.foreground,
      semanticsLabel: AppLocalizations.of(context).commonLoading,
    ),
  );
}

/// An [AppLoader] that stays away unless the wait turns out to be long.
class DelayedLoader extends StatefulWidget {
  const DelayedLoader({
    super.key,
    this.delay = const Duration(milliseconds: 2500),
  });

  final Duration delay;

  @override
  State<DelayedLoader> createState() => _DelayedLoaderState();
}

class _DelayedLoaderState extends State<DelayedLoader> {
  late final Timer _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () => setState(() => _show = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _show ? const AppLoader() : const SizedBox.shrink();
}
