import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';

/// What the shell lends to tab headers: the menu button that opens the side
/// panel and the notification bell. Screens pumped on their own get neither.
/// The logo is not here: only Explore, the home page, shows it.
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.leading,
    this.trailing,
    required super.child,
  });

  final Widget leading;
  final Widget? trailing;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      leading != oldWidget.leading || trailing != oldWidget.trailing;
}

/// Header of a tab screen, in one row: menu, the page's title, its own
/// actions and, unless [bell] is off, the notifications.
class TabHeader extends StatelessWidget {
  const TabHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.bell = true,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Off where the page is a workspace (the planner chat, the map).
  final bool bell;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shell = ShellScope.maybeOf(context);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: Row(
              children: [
                if (shell != null) ...[
                  shell.leading,
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                ...actions,
                if (bell) ?shell?.trailing,
              ],
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.colors.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}
