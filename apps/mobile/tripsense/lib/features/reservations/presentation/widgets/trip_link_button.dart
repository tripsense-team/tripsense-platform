import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../core/network/gateway_client.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/snack.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../trips/data/trips_repository_impl.dart';
import '../../../trips/domain/trips.dart';

/// Attaches a booking to one of the traveler's trips, or detaches it.
///
/// [path] is the booking's own API path, e.g. `/api/rental-bookings/42`.
class TripLinkButton extends ConsumerStatefulWidget {
  const TripLinkButton({
    super.key,
    required this.path,
    required this.tripId,
    required this.onChanged,
  });

  final String path;
  final String? tripId;
  final VoidCallback onChanged;

  @override
  ConsumerState<TripLinkButton> createState() => _TripLinkButtonState();
}

class _TripLinkButtonState extends ConsumerState<TripLinkButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final Map<String, Object?> body;
      if (widget.tripId != null) {
        final ok = await confirmDialog(
          context,
          title: l10n.tripLinkRemoveTitle,
          confirmLabel: l10n.tripLinkRemove,
        );
        if (!ok) return;
        body = {'mode': 'UNLINK'};
      } else {
        final page = await ref.read(tripsRepositoryProvider).list(size: 50);
        if (!mounted) return;
        if (page.items.isEmpty) {
          showTextSnack(context, l10n.tripLinkNoTrips);
          return;
        }
        final trip = await showModalBottomSheet<Trip>(
          context: context,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheetContext) => ListView(
            shrinkWrap: true,
            children: [
              for (final t in page.items)
                ListTile(
                  leading: const Icon(AppIcons.mapTrifold),
                  title: Text(t.name),
                  subtitle: Text(t.destinationName),
                  onTap: () => Navigator.pop(sheetContext, t),
                ),
            ],
          ),
        );
        if (trip == null) return;
        body = {'mode': 'LINK', 'tripId': trip.id};
      }
      await guardApi(
        () => ref
            .read(gatewayClientProvider)
            .patch<Object?>('${widget.path}/trip', data: body),
      );
      widget.onChanged();
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final linked = widget.tripId != null;
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: _busy ? null : _tap,
        icon: Icon(
          linked ? AppIcons.checkCircle : AppIcons.plusCircle,
          size: 16,
          color: context.colors.brand,
        ),
        label: Text(linked ? l10n.tripLinkLinked : l10n.tripLinkAdd),
      ),
    );
  }
}
