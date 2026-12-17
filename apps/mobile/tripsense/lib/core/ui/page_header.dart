import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';

/// What the shell lends to tab headers: the menu button that opens the side
/// panel, the brand that leads back to Explore and the notification bell.
/// Screens pumped on their own get nothing.
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.leading,
    this.brand,
    this.trailing,
    required super.child,
  });

  final Widget leading;

  /// Only the tabs have these; a pushed copy of a tab keeps its back button
  /// beside the title.
  final Widget? brand;
  final Widget? trailing;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      leading != oldWidget.leading ||
      brand != oldWidget.brand ||
      trailing != oldWidget.trailing;
}

/// Header of a tab screen. Inside the shell it is two rows: menu, brand and
/// bell, then the page's title with its own actions.
class TabHeader extends StatelessWidget {
  const TabHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shell = ShellScope.maybeOf(context);
    final actionRow = actions.isEmpty
        ? null
        : Row(mainAxisSize: MainAxisSize.min, children: actions);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shell?.brand != null) ...[
            SizedBox(
              height: 56,
              child: NavigationToolbar(
                leading: shell!.leading,
                middle: shell.brand,
                trailing: shell.trailing,
                middleSpacing: AppSpacing.sm,
              ),
            ),
            SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.page,
                  right: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    ?actionRow,
                  ],
                ),
              ),
            ),
          ] else
            SizedBox(
              height: 56,
              child: NavigationToolbar(
                leading: shell?.leading,
                middle: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
                trailing: actionRow,
                middleSpacing: AppSpacing.sm,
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
