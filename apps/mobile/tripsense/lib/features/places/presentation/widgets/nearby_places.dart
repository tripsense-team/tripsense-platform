import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../app/routes.dart';
import '../../../../core/network/gateway_client.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_tiles.dart';
import '../../../../core/ui/state_views.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../data/place_json.dart';
import '../../domain/place.dart';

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
              : Column(
                  children: [
                    for (final item in items)
                      AppListTile(
                        key: Key('nearby-${item.id}'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          AppIcons.mapPin,
                          color: context.colors.mutedForeground,
                        ),
                        title: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: item.address == null
                            ? null
                            : Text(
                                item.address!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: () =>
                            context.push(Routes.place(item.id), extra: item),
                      ),
                  ],
                ),
        );
  }
}
