import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

/// Booking detail. Hotels use request -> hotel confirms -> pay at the
/// property, the same flow as the web app (no online payment).
class HotelBookingScreen extends ConsumerStatefulWidget {
  const HotelBookingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<HotelBookingScreen> createState() => _HotelBookingScreenState();
}

class _HotelBookingScreenState extends ConsumerState<HotelBookingScreen> {
  Future<void> _cancel(HotelBooking booking) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l10n.reservationsCancelTitle,
      confirmLabel: l10n.reservationsCancel,
      dismissLabel: l10n.briefKeep,
    );
    if (!ok) return;
    try {
      await ref
          .read(reservationsRepositoryProvider)
          .cancelHotelBooking(booking);
      ref.invalidate(hotelBookingProvider(widget.bookingId));
      ref.invalidate(hotelBookingsProvider);
      if (mounted) showTextSnack(context, l10n.reservationsCancelled);
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(hotelBookingProvider(widget.bookingId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.hotelBookingTitle),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.explore),
        ),
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(hotelBookingProvider(widget.bookingId)),
        ),
        data: (status) {
          final b = status;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(hotelBookingProvider(widget.bookingId));
              await ref.read(hotelBookingProvider(widget.bookingId).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                ReservationCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.hotelName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          StatusPill(b.status),
                        ],
                      ),
                      Text(b.roomName),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${formatDateRange(context, b.checkIn, b.checkOut)}, '
                        '${l10n.hotelsNights(b.checkOut.difference(b.checkIn).inDays)}',
                      ),
                      Text(
                        '${l10n.hotelsGuests}: ${b.guests}, ${l10n.hotelsRooms}: ${b.quantity}',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${l10n.hotelBookingTotal}: ${formatVnd(context, b.total)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (b.isHeld && b.expiresAt != null)
                        Text(
                          l10n.hotelBookingHoldUntil(
                            '${TimeOfDay.fromDateTime(b.expiresAt!.toLocal()).format(context)}, '
                            '${formatDate(context, b.expiresAt!.toLocal())}',
                          ),
                        ),
                      if (b.freeCancellationUntil != null && b.canCancel)
                        Text(
                          l10n.hotelBookingFreeCancel(
                            formatDate(
                              context,
                              b.freeCancellationUntil!.toLocal(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (b.isHeld)
                  _VoucherTile(
                    booking: b,
                    onChanged: () =>
                        ref.invalidate(hotelBookingProvider(widget.bookingId)),
                  ),
                if (b.isHeld) InlineBanner(text: l10n.hotelBookingAwaiting),
                if (b.status == 'CONFIRMED')
                  InlineBanner(text: l10n.hotelBookingConfirmed),
                if (b.canCancel)
                  TextButton(
                    key: const Key('booking-cancel'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.destructive,
                    ),
                    onPressed: () => _cancel(b),
                    child: Text(l10n.reservationsCancel),
                  ),
                TextButton.icon(
                  key: const Key('booking-help'),
                  onPressed: () => showSupportCaseSheet(
                    context,
                    resourceType: 'HOTEL_BOOKING',
                    resourceId: b.id,
                  ),
                  icon: const Icon(AppIcons.headset),
                  label: Text(l10n.reservationsGetHelp),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class InlineBanner extends StatelessWidget {
  const InlineBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.emeraldSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Icon(AppIcons.checkCircle, color: colors.emerald),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Voucher row: shows the applied code or opens the list of available ones.
class _VoucherTile extends ConsumerWidget {
  const _VoucherTile({required this.booking, required this.onChanged});

  final HotelBooking booking;
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(reservationsRepositoryProvider);
    try {
      final vouchers = await repo.availableVouchers();
      if (!context.mounted) return;
      final code = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.voucherTitle,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              if (vouchers.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(l10n.voucherNone),
                ),
              for (final v in vouchers)
                AppListTile(
                  key: Key('voucher-${v.code}'),
                  leading: const Icon(AppIcons.tag),
                  title: Text('${v.code}: ${v.title}'),
                  subtitle: v.description == null ? null : Text(v.description!),
                  onTap: () => Navigator.pop(sheetContext, v.code),
                ),
            ],
          ),
        ),
      );
      if (code == null) return;
      await repo.applyVoucher(booking.id, code);
      onChanged();
      if (context.mounted) showTextSnack(context, l10n.voucherApplied);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(reservationsRepositoryProvider).removeVoucher(booking.id);
      onChanged();
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final applied = booking.voucherCode != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OutlinedButton.icon(
        key: const Key('booking-voucher'),
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          minimumSize: const Size.fromHeight(52),
        ),
        onPressed: () => applied ? _remove(context, ref) : _pick(context, ref),
        icon: Icon(applied ? AppIcons.x : AppIcons.tag),
        label: Text(
          applied
              ? '${booking.voucherCode}, ${l10n.voucherRemove}'
              : l10n.voucherAdd,
        ),
      ),
    );
  }
}
