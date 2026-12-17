import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../app/routes.dart';
import '../../../../core/ui/app_chip.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/destination_cover.dart';
import '../../../../core/ui/empty_art.dart';
import '../../../../core/ui/ink_icon.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../shell/main_shell.dart';
import '../../domain/destinations.dart';

/// Top of Explore: a photo with the menu, the brand and the bell over it, and
/// the question the page answers.
class ExploreBand extends StatelessWidget {
  const ExploreBand({
    super.key,
    required this.photoOf,
    required this.onBrandTap,
  });

  /// Destination whose bundled photo fills the band.
  final String photoOf;
  final VoidCallback onBrandTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final photo = destinationAsset(photoOf);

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
                  child: NavigationToolbar(
                    leading: const MenuButton(onBand: true),
                    middle: BrandHomeButton(onDark: true, onTap: onBrandTap),
                    trailing: const NotificationBell(onBand: true),
                    middleSpacing: AppSpacing.sm,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xxl,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.exploreHeroTitle,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.exploreHeroSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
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

/// The door to the AI planner chat, floating over Explore.
class ExploreChatbotButton extends StatelessWidget {
  const ExploreChatbotButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = l10n.exploreAskAi;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => context.go(Routes.aiPlanner),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          color: AppColors.light.brandDeep,
          boxShadow: const [
            BoxShadow(
              color: Color(0x4DC2410C),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('explore-chatbot'),
            customBorder: const StadiumBorder(),
            onTap: () => context.go(Routes.aiPlanner),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(extensions: const [AppColors.light]),
                      child: const InkIcon(InkIconKind.planner, size: 30),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: Colors.white),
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

/// Bookable services and the community, one tap from Explore. Drawn in the
/// same ink style as the empty states.
class ExploreServices extends StatelessWidget {
  const ExploreServices({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      ('hotels', EmptyArtKind.hotel, l10n.reservationsTabHotels, Routes.hotels),
      (
        'restaurants',
        EmptyArtKind.restaurant,
        l10n.reservationsTabRestaurants,
        Routes.restaurants,
      ),
      (
        'rentals',
        EmptyArtKind.rental,
        l10n.reservationsTabRentals,
        Routes.rentals,
      ),
      (
        'community',
        EmptyArtKind.community,
        l10n.navCommunity,
        Routes.community,
      ),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (id, art, label, route) in items)
          Expanded(
            child: InkWell(
              key: Key('shortcut-$id'),
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: () => context.push(route),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: EmptyArt(art, width: 80, stroke: 3.6),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.colors.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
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
