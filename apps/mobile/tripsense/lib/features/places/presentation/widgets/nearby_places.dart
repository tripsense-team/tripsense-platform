import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../app/routes.dart';
import '../../../../core/network/gateway_client.dart';
import '../../../../core/ui/app_card.dart';
import '../../../../core/ui/review_rail.dart';
import '../../../../core/ui/state_views.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../data/place_json.dart';
import '../../domain/place.dart';
import 'place_card.dart';

/// Places within a few kilometres of [Place] (`/api/places/nearby`).
final nearbyPlacesProvider = FutureProvider.autoDispose
    .family<List<Place>, Place>((ref, place) async {
      final center = place.location;
      if (center == null) return const [];
      final response = await guardApi(
        () => ref
            .read(gatewayClientProvider)
            .get<Map<String, dynamic>>(
              '/api/places/nearby',
              queryParameters: {
                'lat': center.lat,
                'lng': center.lng,
                'radius': 3000,
                'limit': 10,
              },
            ),
      );
      return [
        for (final json in jsonList(response.data?['data']))
          if (placeFromJson(json) case final p when p.id != place.id) p,
      ];
    }, retry: (_, _) => null);

class NearbyPlaces extends ConsumerWidget {
  const NearbyPlaces({super.key, required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(nearbyPlacesProvider(place))
        .when(
          loading: () => const SizedBox(height: 80, child: LoadingView()),
          error: (_, _) => Text(l10n.placePickerEmpty),
          data: (items) => items.isEmpty
              ? Text(l10n.placePickerEmpty)
              : CardRail(
                  children: [
                    for (final item in items) _NearbyCard(place: item),
                  ],
                ),
        );
  }
}

class _NearbyCard extends StatelessWidget {
  const _NearbyCard({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return AppCard(
      key: Key('nearby-${place.id}'),
      onTap: () => context.push(Routes.place(place.id), extra: place),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) => PlaceImage(
                place: place,
                aspectRatio: box.maxWidth / box.maxHeight,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                if (place.hasRating) ...[
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RatingRow(place: place),
                  ),
                ],
                if (place.address != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    place.address!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
