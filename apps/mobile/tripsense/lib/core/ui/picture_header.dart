import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/design/app_tokens.dart';

/// The header of a place, trip or restaurant page: an edge-to-edge picture that
/// collapses into a plain bar with the name. Status icons follow what is behind
/// them.
class PictureHeader extends StatelessWidget {
  const PictureHeader({
    super.key,
    required this.picture,
    required this.leading,
    this.title,
    this.actions = const [],
    this.lightOverPicture = true,
  });

  static const height = 260.0;

  final Widget picture;
  final Widget leading;

  /// Shown once the picture has scrolled away.
  final String? title;
  final List<Widget> actions;

  /// True when the top of the picture is dark enough for light status icons.
  final bool lightOverPicture;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final colors = context.colors;
      final collapsed = constraints.scrollOffset > height - kToolbarHeight - 24;
      final dark = Theme.of(context).brightness == Brightness.dark;
      final light = dark || (!collapsed && lightOverPicture);
      // A disc keeps the buttons readable on any picture.
      Widget disc(Widget child) => Padding(
        padding: const EdgeInsets.all(6),
        child: CircleAvatar(
          radius: 22,
          backgroundColor: colors.background.withValues(alpha: 0.9),
          foregroundColor: colors.foreground,
          child: child,
        ),
      );
      return SliverAppBar(
        pinned: true,
        expandedHeight: height,
        systemOverlayStyle: light
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        leading: disc(leading),
        title: collapsed && title != null ? Text(title!) : null,
        actions: [for (final action in actions) disc(action)],
        flexibleSpace: FlexibleSpaceBar(
          background: Stack(
            fit: StackFit.expand,
            children: [
              picture,
              // Top shade keeps the status bar legible on a photo.
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Color(0x66000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
