import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/design/app_tokens.dart';
import 'app_icons.dart';

class AppTab {
  const AppTab(this.label, {this.icon});

  final String label;
  final IconData? icon;
}

/// Scrollable row of segments bound to the surrounding [DefaultTabController].
/// The current one is filled black; it follows swipes on the page below.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({super.key, required this.tabs});

  final List<AppTab> tabs;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    final colors = context.colors;
    final theme = Theme.of(context);
    return SizedBox(
      height: 56,
      child: AnimatedBuilder(
        animation: controller.animation!,
        builder: (context, _) {
          final current = controller.animation!.value.round();
          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              8,
            ),
            children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Semantics(
                    button: true,
                    selected: i == current,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.animateTo(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == current ? colors.primary : colors.card,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: i == current
                                ? colors.primary
                                : colors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (tabs[i].icon != null) ...[
                              Icon(
                                tabs[i].icon,
                                size: 16,
                                color: i == current
                                    ? colors.primaryForeground
                                    : colors.foreground,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              tabs[i].label,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: i == current
                                    ? colors.primaryForeground
                                    : colors.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Two or more options side by side; exactly one is on.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          for (final (value, label) in segments)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(value);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected
                          ? colors.card
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: value == selected
                          ? Border.all(color: colors.border)
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: value == selected
                            ? colors.foreground
                            : colors.mutedForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Header row that opens to show [child].
class AppExpandable extends StatefulWidget {
  const AppExpandable({
    super.key,
    required this.title,
    required this.child,
    this.leading,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      0,
      AppSpacing.lg,
      AppSpacing.lg,
    ),
  });

  final Widget title;
  final Widget child;
  final Widget? leading;
  final EdgeInsets padding;

  @override
  State<AppExpandable> createState() => _AppExpandableState();
}

class _AppExpandableState extends State<AppExpandable> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(child: widget.title),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        AppIcons.caretDown,
                        size: 18,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(padding: widget.padding, child: widget.child)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
