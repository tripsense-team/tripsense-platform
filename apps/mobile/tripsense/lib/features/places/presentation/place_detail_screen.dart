import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/picture_header.dart';
import '../../../core/ui/review_rail.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/domain/collections.dart';
import '../../collections/presentation/collections_controller.dart';
import '../../collections/presentation/save_to_collection_sheet.dart';
import '../../collections/presentation/widgets/save_button.dart';
import '../../map/presentation/places_map.dart';
import '../../reviews/presentation/community_reviews_section.dart';
import '../data/places_repository_impl.dart';
import '../domain/opening_hours.dart';
import '../domain/place.dart';
import 'widgets/nearby_places.dart';
import 'widgets/place_actions.dart';
import 'widgets/place_card.dart';

/// Loads richer details; the list item stays visible as the fallback.
final placeDetailsProvider = FutureProvider.autoDispose.family<Place, Place>((
  ref,
  seed,
) async {
  final near = seed.location;
  try {
    final details = await ref
        .read(placesRepositoryProvider)
        .details(seed.id, name: seed.name, near: near);
    return seed.mergedWith(details);
  } on Object {
    return seed;
  }
});

class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(placeDetailsProvider(place)).value ?? place;
    return Scaffold(
      bottomNavigationBar: _ActionBar(place: shown),
      body: CustomScrollView(
        slivers: [
          PictureHeader(
            lightOverPicture:
                shown.photoUrls.isNotEmpty || PlaceArt.darkTop(shown),
            title: shown.name,
            leading: IconButton(
              key: const Key('place-back'),
              tooltip: AppLocalizations.of(context).placeBack,
              icon: const Icon(AppIcons.arrowLeft),
              onPressed: () => context.popOr(Routes.explore),
            ),
            actions: [SaveButton(place: shown)],
            picture: shown.photoUrls.isEmpty
                ? PlaceArt(place: shown)
                : PlaceGallery(
                    photos: shown.photoUrls,
                    fallback: PlaceArt(place: shown),
                  ),
          ),
          SliverToBoxAdapter(child: _Body(place: shown)),
        ],
      ),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              // With large text or a narrow phone the second button keeps only
              // its icon, so the main action is never cut off.
              if (MediaQuery.textScalerOf(context).scale(14) > 16 ||
                  MediaQuery.sizeOf(context).width < 400)
                IconButton.outlined(
                  key: const Key('place-directions'),
                  tooltip: l10n.placeDirections,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  icon: const Icon(AppIcons.navigationArrow, size: 20),
                  onPressed: () => openDirections(context, ref, place),
                )
              else
                OutlinedButton.icon(
                  key: const Key('place-directions'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  icon: const Icon(AppIcons.navigationArrow, size: 18),
                  label: Text(l10n.placeDirections),
                  onPressed: () => openDirections(context, ref, place),
                ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('place-add-to-trip'),
                  icon: const Icon(AppIcons.suitcaseRolling, size: 18),
                  label: Text(
                    l10n.placeAddToTrip,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => showAddToTripSheet(context, place),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final days = parseOpeningHours(place.openingHours);
    final todayLabel = todayOpeningHours(place.openingHours, DateTime.now());

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(place.name, style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RatingRow(place: place),
              if (placeCategoryName(l10n, place) case final category?)
                Text(
                  category,
                  key: const Key('place-category'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
            ],
          ),
          if (place.address != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _InfoLine(icon: AppIcons.mapPin, text: place.address!),
          ],
          PlaceDistance(place: place),
          _SavedIn(place: place),
          if (place.location != null)
            _Section(
              title: l10n.placeLocation,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.hero),
                child: SizedBox(
                  key: const Key('place-map'),
                  height: 200,
                  child: ref.watch(placesMapBuilderProvider)(
                    context,
                    PlacesMapData(
                      markers: [
                        MapMarker(id: place.id, point: place.location!),
                      ],
                      center: place.location!,
                      selectedId: place.id,
                      interactive: false,
                      zoom: 15,
                    ),
                  ),
                ),
              ),
            ),
          if (place.description != null)
            _Section(
              title: l10n.placeAbout,
              child: _ExpandableText(place.description!),
            ),
          if (days.isNotEmpty)
            _Section(
              title: l10n.placeHours,
              child: Column(
                children: [
                  for (final day in days)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              day.day,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: day.hours == todayLabel
                                    ? FontWeight.w700
                                    : null,
                              ),
                            ),
                          ),
                          Text(
                            day.hours,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (place.phone != null || place.website != null)
            _Section(
              title: l10n.placeContact,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (place.phone != null)
                    _InfoLine(icon: AppIcons.phone, text: place.phone!),
                  if (place.website != null)
                    _InfoLine(
                      icon: AppIcons.globeHemisphereEast,
                      text: place.website!,
                    ),
                ],
              ),
            ),
          _Section(
            title: l10n.placeCommunityReviews,
            child: CommunityReviewsSection(placeRef: place.id),
          ),
          if (place.reviews.isNotEmpty)
            _Section(
              title: l10n.placeReviews,
              child: CardRail(
                children: [
                  for (final review in place.reviews)
                    ReviewRailCard(
                      author: review.author,
                      rating: review.rating?.toStringAsFixed(1),
                      text: review.text,
                    ),
                ],
              ),
            ),
          if (place.location != null)
            _Section(
              title: l10n.placeNearby,
              child: NearbyPlaces(place: place),
            ),
        ],
      ),
    );
  }
}

/// Where this place is saved, by name, with the way to change it. Nothing
/// until it is in at least one collection.
class _SavedIn extends ConsumerWidget {
  const _SavedIn({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(savedStatusProvider.select((m) => m[place.id]));
    if (ids == null || ids.isEmpty) return const SizedBox.shrink();
    final names = [
      for (final c
          in ref.watch(collectionsControllerProvider).value ??
              const <PlaceCollection>[])
        if (ids.contains(c.id)) c.name,
    ];
    if (names.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Material(
        color: colors.brandSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('place-saved-in'),
          onTap: () => showSaveToCollectionSheet(context, place),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(AppIcons.heartFill, color: colors.brand),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.placeSavedIn, style: theme.textTheme.bodySmall),
                      Text(
                        names.join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(l10n.placeSavedChange, style: theme.textTheme.labelLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    ),
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.colors.mutedForeground),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

/// Long descriptions start folded so the facts below stay within reach.
class _ExpandableText extends StatefulWidget {
  const _ExpandableText(this.text);

  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final long = widget.text.length > 280;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _open || !long ? null : 5,
          overflow: _open || !long ? null : TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (long)
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => setState(() => _open = !_open),
            child: Text(_open ? l10n.placeShowLess : l10n.placeShowMore),
          ),
      ],
    );
  }
}
