import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/design/app_tokens.dart';
import '../../app/routes.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/brand.dart';
import '../../core/ui/page_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/presentation/session_controller.dart';
import '../chat/presentation/chat_controller.dart';
import '../community/domain/community.dart';
import '../community/presentation/widgets/post_card.dart';
import '../notifications/presentation/notifications_controller.dart';
import 'push_drawer.dart';
import 'tab_reveal.dart';

/// Five tabs: Explore, chat, trips, the planner and saved places. Everything
/// else lives in the side panel behind the menu button, profile included.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  /// Index of the planner, a chat.
  static const plannerTab = 3;

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unreadChat = ref.watch(chatUnreadProvider).value?.messages ?? 0;

    final onPlanner = navigationShell.currentIndex == plannerTab;
    final revealed = ref.watch(tabRevealProvider);

    void go(int index) {
      HapticFeedback.selectionClick();
      ref.read(tabRevealProvider.notifier).hide();
      navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );
    }

    return _HideOnScroll(
      tab: navigationShell.currentIndex,
      builder: (context, navVisible) => PushDrawer(
        menu: const AppDrawer(),
        child: _BackToExplore(
          atHome: navigationShell.currentIndex == 0,
          onBack: () => navigationShell.goBranch(0),
          child: Scaffold(
            // Status icons follow the page; the Explore band sets light ones
            // over itself and paints under the status bar.
            body: AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: SafeArea(
                top: navigationShell.currentIndex != 0,
                bottom: false,
                child: Builder(
                  builder: (context) => ShellScope(
                    leading: const MenuButton(),
                    brand: const BrandHomeButton(),
                    trailing: const NotificationBell(),
                    child: navigationShell,
                  ),
                ),
              ),
            ),
            bottomNavigationBar: _Collapse(
              visible: onPlanner ? revealed : navVisible,
              // Folded away, it still keeps the message box off the system bar.
              floor: onPlanner ? MediaQuery.paddingOf(context).bottom : 0,
              child: _TabBar(
                current: navigationShell.currentIndex,
                onTap: go,
                items: [
                  _TabItem(
                    'explore',
                    AppIcons.compass,
                    AppIcons.compassFill,
                    l10n.navExplore,
                  ),
                  _TabItem(
                    'chat',
                    AppIcons.chatCircle,
                    AppIcons.chatCircleFill,
                    l10n.navChat,
                    badge: unreadChat,
                  ),
                  _TabItem(
                    'trips',
                    AppIcons.suitcaseRolling,
                    AppIcons.suitcaseRollingFill,
                    l10n.navTrips,
                  ),
                  _TabItem(
                    'planner',
                    AppIcons.robot,
                    AppIcons.robotFill,
                    l10n.navAiPlanner,
                  ),
                  _TabItem(
                    'saved',
                    AppIcons.heart,
                    AppIcons.heartFill,
                    l10n.navSaved,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// System back on another tab goes to Explore first; back on Explore leaves
/// the app. An open side panel takes the gesture for itself.
class _BackToExplore extends StatelessWidget {
  const _BackToExplore({
    required this.atHome,
    required this.onBack,
    required this.child,
  });

  final bool atHome;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: atHome,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop || (PushDrawer.maybeOf(context)?.isOpen ?? false)) return;
      onBack();
    },
    child: child,
  );
}

/// Scrolling down a tab's content hands the room to the content: the tab bar
/// folds away. Scrolling up, or switching tab, brings it back.
class _HideOnScroll extends StatefulWidget {
  const _HideOnScroll({required this.tab, required this.builder});

  final int tab;
  final Widget Function(BuildContext context, bool navVisible) builder;

  @override
  State<_HideOnScroll> createState() => _HideOnScrollState();
}

class _HideOnScrollState extends State<_HideOnScroll> {
  bool _visible = true;

  @override
  void didUpdateWidget(_HideOnScroll old) {
    super.didUpdateWidget(old);
    if (old.tab != widget.tab) _visible = true;
  }

  bool _onScroll(ScrollUpdateNotification n) {
    final delta = n.scrollDelta ?? 0;
    if (n.metrics.axis != Axis.vertical || n.dragDetails == null) return false;
    if (widget.tab == MainShell.plannerTab) return false;
    bool visible = _visible;
    if (n.metrics.pixels < 80 || delta < -4) {
      visible = true;
    } else if (delta > 4) {
      visible = false;
    }
    if (visible != _visible) setState(() => _visible = visible);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: widget.builder(context, _visible),
      );
}

/// Folds its child to zero height (from the top) so the body grows with it.
class _Collapse extends StatelessWidget {
  const _Collapse({required this.visible, required this.child, this.floor = 0});

  final bool visible;
  final double floor;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: visible ? 1 : 0),
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
    builder: (context, factor, child) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: floor),
      child: ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: factor,
          child: child,
        ),
      ),
    ),
    child: child,
  );
}

class _TabItem {
  const _TabItem(
    this.id,
    this.icon,
    this.selectedIcon,
    this.label, {
    this.badge = 0,
  });

  final String id;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badge;
}

/// Floating pill of five labelled tabs; the current one sits on a soft orange
/// capsule.
class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.items,
    required this.current,
    required this.onTap,
  });

  final List<_TabItem> items;
  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.background,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            0,
          ),
          child: DecoratedBox(
            key: const Key('tab-bar'),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: colors.border),
              boxShadow: AppShadows.float,
            ),
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _TabButton(
                        item: items[i],
                        selected: current == i,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _TabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: item.badge > 0 ? '${item.label} ${item.badge}' : item.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        key: Key('nav-${item.id}'),
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: 48,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? colors.brandSoft
                    : colors.brandSoft.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 24,
                    color: selected ? colors.brandText : colors.mutedForeground,
                  ),
                  if (item.badge > 0)
                    Positioned(
                      right: -10,
                      top: -6,
                      child: CountBadge(item.badge),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? colors.foreground
                          : colors.mutedForeground,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small orange count on an icon.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 18),
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.brandText,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: context.colors.background, width: 2),
    ),
    child: Text(
      count > 99 ? '99+' : '$count',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        height: 1,
      ),
    ),
  );
}

/// Logo and name in a page header; leads back to Explore.
class BrandHomeButton extends StatelessWidget {
  const BrandHomeButton({super.key, this.onDark = false, this.onTap});

  final bool onDark;

  /// Replaces the default "go to Explore" (Explore itself scrolls to the top).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('brand-home'),
    borderRadius: BorderRadius.circular(AppRadius.pill),
    onTap: onTap ?? () => context.go(Routes.explore),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: 30, onDark: onDark ? true : null),
            const SizedBox(width: AppSpacing.sm),
            Text(
              AppLocalizations.of(context).appName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: onDark ? Colors.white : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Round 44px button of the page headers.
class _HeaderDisc extends StatelessWidget {
  const _HeaderDisc({required this.icon, required this.onBand});

  final IconData icon;

  /// White disc over the Explore photo.
  final bool onBand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: onBand ? Colors.white : colors.card,
        shape: BoxShape.circle,
        border: onBand ? null : Border.all(color: colors.border),
      ),
      child: Icon(
        icon,
        size: 22,
        color: onBand ? AppColors.light.foreground : colors.foreground,
      ),
    );
  }
}

/// Opens the side panel.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, this.onBand = false});

  final bool onBand;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: MaterialLocalizations.of(context).openAppDrawerTooltip,
    child: InkResponse(
      key: const Key('menu-button'),
      radius: 28,
      onTap: () {
        HapticFeedback.selectionClick();
        PushDrawer.maybeOf(context)?.open();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Center(
          widthFactor: 1,
          child: _HeaderDisc(icon: AppIcons.list, onBand: onBand),
        ),
      ),
    ),
  );
}

/// Opens the notifications, with the unread count on it.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.onBand = false});

  final bool onBand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(notificationBadgeProvider);
    return Semantics(
      button: true,
      label: unread > 0 ? '${l10n.notifBell} $unread' : l10n.notifBell,
      child: InkResponse(
        key: const Key('header-notifications'),
        radius: 28,
        onTap: () {
          HapticFeedback.selectionClick();
          context.push(Routes.notifications);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Center(
            widthFactor: 1,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _HeaderDisc(icon: AppIcons.bell, onBand: onBand),
                if (unread > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: ExcludeSemantics(
                      child: CountBadge(
                        unread,
                        key: const Key('account-unread'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Side panel: the account up front, then everything that is not a tab, as one
/// list of actions.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final me = session is SessionAuthenticated ? session.user : null;

    void open(String route) {
      PushDrawer.maybeOf(context)?.close();
      GoRouter.of(context).push(route);
    }

    Widget row(
      String id,
      IconData icon,
      String label,
      VoidCallback onTap, {
      Color? color,
    }) => InkWell(
      key: Key('account-$id'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Widget group(List<Widget> rows) => Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              // Starts under the label, after the icon column.
              Divider(
                height: 1,
                indent: AppSpacing.lg + 22 + AppSpacing.md,
                color: colors.border,
              ),
            rows[i],
          ],
        ],
      ),
    );

    return Material(
      key: const Key('app-drawer'),
      color: colors.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            const BrandHeader(size: 36),
            const SizedBox(height: AppSpacing.lg),
            if (me != null) ...[
              InkWell(
                key: const Key('account-profile'),
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: () {
                  PushDrawer.maybeOf(context)?.close();
                  GoRouter.of(context).push(Routes.profile);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      UserAvatar(
                        author: PostAuthor(
                          id: me.id,
                          name: me.displayName,
                          avatarUrl: me.avatarUrl,
                        ),
                        radius: 22,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          me.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            group([
              row(
                'reservations',
                AppIcons.receipt,
                l10n.reservationsTitle,
                () => open(Routes.reservations),
              ),
              row(
                'community',
                AppIcons.chatsCircle,
                l10n.navCommunity,
                () => open(Routes.community),
              ),
              row(
                'calendar',
                AppIcons.calendarDots,
                l10n.calendarTitle,
                () => open(Routes.calendar),
              ),
            ]),
            const SizedBox(height: AppSpacing.md),
            group([
              row(
                'settings',
                AppIcons.gearSix,
                l10n.navSettings,
                () => open(Routes.settings),
              ),
              row(
                'support',
                AppIcons.headset,
                l10n.settingsSupport,
                () => open(Routes.support),
              ),
              row(
                'logout',
                AppIcons.signOut,
                l10n.commonLogout,
                () async {
                  final session = ref.read(sessionControllerProvider.notifier);
                  final drawer = PushDrawer.maybeOf(context);
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AppDialog(
                      title: Text(l10n.logoutConfirmTitle),
                      content: Text(l10n.logoutConfirmBody),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(l10n.commonCancel),
                        ),
                        FilledButton(
                          key: const Key('logout-confirm'),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(l10n.commonLogout),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  drawer?.close();
                  unawaited(session.logout());
                },
                color: colors.destructive,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
