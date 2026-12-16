import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../app/routes.dart';
import '../../../../core/ui/app_chip.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/brand.dart';
import '../../../../core/ui/color_tiles.dart';
import '../../../../core/ui/destination_cover.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../planner/presentation/planner_controller.dart';
import '../../../planner/presentation/planner_start.dart';
import '../../../shell/main_shell.dart';
import '../../domain/destinations.dart';

/// "Where": the destination chip that opens the city sheet.
class DestinationChip extends StatelessWidget {
  const DestinationChip({
    super.key,
    required this.destination,
    required this.onTap,
  });

  final String destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(AppRadius.md),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.mapPinFill, size: 18, color: context.colors.brand),
          const SizedBox(width: 6),
          Text(destination, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 4),
          const Icon(AppIcons.caretDown, size: 16),
        ],
      ),
    ),
  );
}

/// Top of Explore: an orange band with the city being explored, quick switches
/// to the other cities and the map. White text sits only at large sizes (the
/// band is 3.6:1 at its lightest); small labels live in dark or white pills.
class ExploreBand extends StatelessWidget {
  const ExploreBand({
    super.key,
    required this.destination,
    required this.onPick,
    required this.onSwitch,
    required this.onMap,
    required this.onSearch,
  });

  final DestinationPreset destination;
  final VoidCallback onPick;
  final ValueChanged<DestinationPreset> onSwitch;
  final VoidCallback onMap;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final photo = destinationAsset(destination.name);
    final others = [
      for (final d in destinationPresets)
        if (d.id != destination.id) d,
    ];

    // A city with a bundled photo shows it across the whole band, under a
    // shade that keeps the white text readable; others keep the plain orange.
    // Light theme's brand at the top in both themes: the dark theme's brand is
    // a pale orange that white text cannot sit on.
    final shade = photo == null
        ? [AppColors.light.brand, colors.brandDeep]
        : [
            const Color(0x66000000),
            colors.brandDeep.withValues(alpha: 0.5),
            colors.brandDeep.withValues(alpha: 0.88),
          ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        key: const Key('explore-band'),
        decoration: BoxDecoration(
          color: colors.brandDeep,
          image: photo == null
              ? null
              : DecorationImage(
                  image: AssetImage(photo),
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.3),
                ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: shade,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  MediaQuery.paddingOf(context).top + AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                ),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 60,
                        child: MenuButton(onBand: true),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // A white edge: the orange mark sits on the orange band.
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const BrandMark(size: 28),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              l10n.appName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 60,
                        child: IconButton(
                          key: const Key('band-search'),
                          tooltip: l10n.exploreSearchHint,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.light.foreground,
                            fixedSize: const Size(44, 44),
                          ),
                          icon: const Icon(AppIcons.magnifyingGlass, size: 22),
                          onPressed: onSearch,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            button: true,
                            label:
                                '${l10n.exploreChooseDestination}: '
                                '${destination.name}',
                            child: InkWell(
                              key: const Key('destination-pill'),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              onTap: onPick,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        destination.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.displayLarge
                                            ?.copyWith(color: Colors.white),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      AppIcons.caretDown,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              _BandPill(
                                key: const Key('map-toggle'),
                                icon: AppIcons.mapTrifold,
                                label: l10n.exploreShowMap,
                                light: true,
                                onTap: onMap,
                              ),
                              for (final d in others)
                                _BandPill(
                                  key: Key('destination-quick-${d.id}'),
                                  label: d.name,
                                  onTap: () => onSwitch(d),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // The white sheet that the rest of Explore sits on.
              Container(
                height: AppRadius.xxl,
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xxl),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill on the orange band: white for the map, dark glass for other cities.
class _BandPill extends StatelessWidget {
  const _BandPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.light = false,
  });

  final String label;
  final IconData? icon;
  final bool light;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = light ? const Color(0xFF0A0A0A) : Colors.white;
    return Material(
      color: light ? Colors.white : Colors.black.withValues(alpha: 0.2),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entry to the planner tab, the app's main job, for the city on screen.
class ExplorePlanCard extends ConsumerWidget {
  const ExplorePlanCard({super.key, required this.destination});

  final String destination;

  /// Opens the planner's start page with this city already chosen. A reply
  /// still streaming is left alone.
  void _open(BuildContext context, WidgetRef ref) {
    final planner = ref.read(plannerControllerProvider);
    if (!planner.sending) {
      if (!planner.isEmpty) {
        ref.read(plannerControllerProvider.notifier).startNew();
      }
      ref.read(plannerDestinationProvider.notifier).select(destination);
    }
    context.go(Routes.aiPlanner);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    return Material(
      color: colors.primary,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      child: InkWell(
        key: const Key('explore-plan'),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        onTap: () => _open(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.pathBold,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.explorePlanTitle(destination),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.primaryForeground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.explorePlanBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.primaryForeground.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.caretRight,
                size: 18,
                color: colors.primaryForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bookable services and the community, one tap from Explore.
class ExploreServices extends StatelessWidget {
  const ExploreServices({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShortcutRow([
      Shortcut(
        id: 'hotels',
        icon: AppIcons.bed,
        label: l10n.reservationsTabHotels,
        onTap: () => context.push(Routes.hotels),
      ),
      Shortcut(
        id: 'restaurants',
        icon: AppIcons.forkKnife,
        label: l10n.reservationsTabRestaurants,
        onTap: () => context.push(Routes.restaurants),
      ),
      Shortcut(
        id: 'guides',
        icon: AppIcons.personSimpleHike,
        label: l10n.reservationsTabGuides,
        onTap: () => context.push(Routes.guides),
      ),
      Shortcut(
        id: 'rentals',
        icon: AppIcons.motorcycle,
        label: l10n.reservationsTabRentals,
        onTap: () => context.push(Routes.rentals),
      ),
      Shortcut(
        id: 'community',
        icon: AppIcons.chatsCircle,
        label: l10n.navCommunity,
        onTap: () => context.push(Routes.community),
      ),
    ]);
  }
}

/// Category filter chips.
class ExploreCategories extends StatelessWidget {
  const ExploreCategories({
    super.key,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final ExploreTab selected;
  final String Function(ExploreTab) label;
  final ValueChanged<ExploreTab> onSelected;

  static IconData _icon(ExploreTab tab) => switch (tab) {
    ExploreTab.forYou => AppIcons.compass,
    ExploreTab.food => AppIcons.forkKnife,
    ExploreTab.cafes => AppIcons.coffee,
    ExploreTab.stays => AppIcons.buildings,
    ExploreTab.attractions => AppIcons.umbrellaFill,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (final tab in ExploreTab.values)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: AppChip(
                key: Key('tab-${tab.name}'),
                avatar: Icon(
                  _icon(tab),
                  size: 16,
                  color: tab == selected
                      ? colors.primaryForeground
                      : colors.foreground,
                ),
                label: Text(label(tab)),
                selected: tab == selected,
                onSelected: (_) => onSelected(tab),
              ),
            ),
        ],
      ),
    );
  }
}
