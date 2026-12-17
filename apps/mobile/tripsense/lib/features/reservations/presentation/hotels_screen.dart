import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/network/uuid.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../places/domain/destinations.dart';
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

/// Search rooms and hold one.
class HotelsScreen extends ConsumerStatefulWidget {
  const HotelsScreen({super.key});

  @override
  ConsumerState<HotelsScreen> createState() => _HotelsScreenState();
}

class _HotelsScreenState extends ConsumerState<HotelsScreen> {
  final _destination = TextEditingController(
    text: destinationPresets.first.name,
  );
  DateTimeRange _range = DateTimeRange(
    start: dateOnly(DateTime.now()).add(const Duration(days: 1)),
    end: dateOnly(DateTime.now()).add(const Duration(days: 2)),
  );
  int _guests = 2;
  int _rooms = 1;
  HotelSearch? _search;
  AsyncValue<List<HotelOffer>>? _offers;
  // One key per room, so a double tap or a retry cannot create two holds
  // while a different room from the same results is still a new request.
  final _holdKeys = <String, String>{};

  /// Room whose hold request is on its way.
  String? _booking;

  @override
  void dispose() {
    _destination.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: _range,
    );
    if (picked != null && picked.duration.inDays >= 1) {
      setState(() => _range = picked);
    }
  }

  Future<void> _find() async {
    final search = HotelSearch(
      destination: _destination.text,
      checkIn: _range.start,
      checkOut: _range.end,
      guests: _guests,
      rooms: _rooms,
    );
    setState(() {
      _search = search;
      _offers = const AsyncLoading();
      _holdKeys.clear();
    });
    final result = await AsyncValue.guard(
      () => ref.read(reservationsRepositoryProvider).searchHotels(search),
    );
    if (mounted && _search == search) setState(() => _offers = result);
  }

  Future<void> _book(HotelOffer offer) async {
    if (_booking != null) return;
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l10n.hotelsConfirmTitle,
      body: l10n.hotelsConfirmBody,
      confirmLabel: l10n.hotelsBook,
    );
    if (!ok || !mounted || _booking != null) return;
    setState(() => _booking = offer.roomTypeId);
    try {
      final booking = await ref
          .read(reservationsRepositoryProvider)
          .holdRoom(
            offer,
            _search!,
            _holdKeys.putIfAbsent(offer.roomTypeId, newUuid),
          );
      // Booking the same room again later is a new request.
      _holdKeys.remove(offer.roomTypeId);
      ref.invalidate(hotelBookingsProvider);
      if (!mounted) return;
      showTextSnack(context, l10n.hotelsHoldCreated);
      setState(() => _booking = null);
      await context.push(Routes.hotelBooking(booking.id));
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    } finally {
      if (mounted) setState(() => _booking = null);
    }
  }

  Widget _stepper(
    String label,
    int value,
    ValueChanged<int> onChanged, {
    int min = 1,
    int max = 10,
  }) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        tooltip: AppLocalizations.of(context).stepperDecrease(label),
        icon: const Icon(AppIcons.minusCircle),
        onPressed: value > min ? () => onChanged(value - 1) : null,
      ),
      SizedBox(width: 24, child: Center(child: Text('$value'))),
      IconButton(
        tooltip: AppLocalizations.of(context).stepperIncrease(label),
        icon: const Icon(AppIcons.plusCircle),
        onPressed: value < max ? () => onChanged(value + 1) : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = _offers;

    return Scaffold(
      appBar: AppBar(leading: linkBack(context), title: Text(l10n.hotelsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          PageBanner(
            art: EmptyArtKind.hotel,
            title: l10n.hotelsBannerTitle,
            body: l10n.hotelsBanner,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const Key('hotel-destination'),
            controller: _destination,
            decoration: InputDecoration(
              labelText: l10n.hotelsDestination,
              prefixIcon: const Icon(AppIcons.mapPin),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('hotel-dates'),
            style: pickerFieldStyle(context),
            onPressed: _pickDates,
            icon: const Icon(AppIcons.calendarCheck),
            label: Text(
              '${formatDateRange(context, _range.start, _range.end)}'
              ', ${l10n.hotelsNights(_range.duration.inDays)}',
            ),
          ),
          _stepper(
            l10n.hotelsGuests,
            _guests,
            (v) => setState(() => _guests = v),
            max: 20,
          ),
          _stepper(l10n.hotelsRooms, _rooms, (v) => setState(() => _rooms = v)),
          FilledButton(
            key: const Key('hotel-search'),
            onPressed: _find,
            child: Text(l10n.hotelsSearch),
          ),
          const SizedBox(height: AppSpacing.lg),
          switch (offers) {
            null => const SizedBox.shrink(),
            AsyncLoading() => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: LoadingView(),
            ),
            AsyncError(:final error) => ErrorView(error: error, onRetry: _find),
            AsyncData(:final value) when value.isEmpty => EmptyView(
              message: l10n.hotelsNone,
              icon: AppIcons.buildings,
            ),
            AsyncData(:final value) => Column(
              children: [
                for (final offer in value)
                  ReservationCard(
                    key: Key('offer-${offer.roomTypeId}'),
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.lg,
                            0,
                          ),
                          child: Text(
                            offer.hotelName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.lg,
                            0,
                          ),
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            children: [
                              AppChip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(AppIcons.bed, size: 16),
                                label: Text(offer.roomName),
                              ),
                              AppChip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(AppIcons.users, size: 16),
                                label: Text('${offer.capacity}'),
                              ),
                            ],
                          ),
                        ),
                        if (offer.address != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.xs,
                            ),
                            child: Text(
                              offer.address!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: context.colors.mutedForeground,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  formatVnd(context, offer.total),
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Text(l10n.hotelsRoomsLeft(offer.availableRooms)),
                              const SizedBox(width: AppSpacing.md),
                              FilledButton(
                                key: Key('book-${offer.roomTypeId}'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                onPressed: _booking == null
                                    ? () => _book(offer)
                                    : null,
                                child: _booking == offer.roomTypeId
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(l10n.hotelsBook),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          },
        ],
      ),
    );
  }
}
