import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tabs.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';
import 'widgets/trip_link_button.dart';

/// Everything the traveler booked or requested, grouped by service type.
class ReservationsHubScreen extends ConsumerWidget {
  const ReservationsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: linkBack(context),
          title: Text(l10n.reservationsTitle),
          actions: [
            ActionMenuButton<String>(
              key: const Key('hub-discover'),
              icon: const Icon(AppIcons.plus),
              tooltip: l10n.reservationsDiscover,
              title: l10n.reservationsDiscover,
              onSelected: (path) => context.push(path),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: Routes.hotels,
                  child: MenuLabel(
                    AppIcons.buildings,
                    l10n.reservationsTabHotels,
                  ),
                ),
                PopupMenuItem(
                  value: Routes.restaurants,
                  child: MenuLabel(
                    AppIcons.forkKnife,
                    l10n.reservationsTabRestaurants,
                  ),
                ),
                PopupMenuItem(
                  value: Routes.guides,
                  child: MenuLabel(
                    AppIcons.personSimpleHike,
                    l10n.reservationsTabGuides,
                  ),
                ),
                PopupMenuItem(
                  value: Routes.rentals,
                  child: MenuLabel(
                    AppIcons.motorcycle,
                    l10n.reservationsTabRentals,
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: PageBanner(
                art: EmptyArtKind.ticket,
                title: l10n.reservationsBannerTitle,
                body: l10n.reservationsBannerBody,
              ),
            ),
            AppTabBar(
              tabs: [
                AppTab(l10n.reservationsTabHotels, icon: AppIcons.buildings),
                AppTab(
                  l10n.reservationsTabRestaurants,
                  icon: AppIcons.forkKnife,
                ),
                AppTab(
                  l10n.reservationsTabGuides,
                  icon: AppIcons.personSimpleHike,
                ),
                AppTab(l10n.reservationsTabRentals, icon: AppIcons.motorcycle),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _HotelsTab(),
                  _RestaurantsTab(),
                  _GuidesTab(),
                  _RentalsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared list scaffold: pull to refresh, loading / error / empty states.
class _AsyncList<T> extends ConsumerWidget {
  const _AsyncList({
    required this.provider,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.discover,
  });

  final IconData emptyIcon;
  final String discover;

  final FutureProvider<List<T>> provider;
  final Widget Function(BuildContext, WidgetRef, T) itemBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(provider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(provider);
        await ref.read(provider.future).catchError((_) => <T>[]);
      },
      child: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ListView(
          children: [
            ErrorView(error: e, onRetry: () => ref.invalidate(provider)),
          ],
        ),
        data: (items) => items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  const SizedBox(height: AppSpacing.xxl),
                  EmptyView(
                    icon: emptyIcon,
                    message: l10n.reservationsEmpty,
                    actionLabel: l10n.reservationsDiscover,
                    onAction: () => context.push(discover),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  for (final item in items) itemBuilder(context, ref, item),
                ],
              ),
      ),
    );
  }
}

Future<void> _run(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
  VoidCallback refresh,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirmDialog(
    context,
    title: l10n.reservationsCancelTitle,
    confirmLabel: l10n.reservationsCancel,
    dismissLabel: l10n.briefKeep,
  );
  if (!ok) return;
  try {
    await action();
    refresh();
    if (context.mounted) showTextSnack(context, l10n.reservationsCancelled);
  } on Object catch (e) {
    if (context.mounted) showFailureSnack(context, e);
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: context.colors.destructive),
      icon: const Icon(AppIcons.x, size: 16),
      label: Text(AppLocalizations.of(context).reservationsCancel),
      onPressed: onPressed,
    ),
  );
}

class _HotelsTab extends StatelessWidget {
  const _HotelsTab();

  @override
  Widget build(BuildContext context) => _AsyncList<HotelBooking>(
    provider: hotelBookingsProvider,
    emptyIcon: AppIcons.buildingsFill,
    discover: Routes.hotels,
    itemBuilder: (context, ref, b) {
      final l10n = AppLocalizations.of(context);
      return BookingCard(
        key: Key('hotel-booking-${b.id}'),
        icon: AppIcons.buildingsFill,
        title: b.hotelName,
        subtitle: b.roomName,
        status: b.status,
        onTap: () => context.push(Routes.hotelBooking(b.id)),
        children: [
          DateSpan(
            fromLabel: l10n.bookingFrom,
            from: formatDate(context, b.checkIn),
            toLabel: l10n.bookingTo,
            to: formatDate(context, b.checkOut),
          ),
          const SizedBox(height: AppSpacing.md),
          PriceText(formatVnd(context, b.total)),
          TripLinkButton(
            path: '/api/hotels/bookings/${Uri.encodeComponent(b.id)}',
            tripId: b.tripId,
            onChanged: () => ref.invalidate(hotelBookingsProvider),
          ),
          if (b.canCancel)
            _CancelButton(
              key: Key('cancel-hotel-${b.id}'),
              onPressed: () => _run(
                context,
                ref,
                () => ref
                    .read(reservationsRepositoryProvider)
                    .cancelHotelBooking(b),
                () => ref.invalidate(hotelBookingsProvider),
              ),
            ),
        ],
      );
    },
  );
}

class _RestaurantsTab extends StatelessWidget {
  const _RestaurantsTab();

  @override
  Widget build(BuildContext context) => _AsyncList<RestaurantRequest>(
    provider: myRestaurantRequestsProvider,
    emptyIcon: AppIcons.forkKnifeFill,
    discover: Routes.restaurants,
    itemBuilder: (context, ref, r) {
      final l10n = AppLocalizations.of(context);
      return BookingCard(
        key: Key('restaurant-request-${r.id}'),
        icon: AppIcons.forkKnifeFill,
        title: r.businessName,
        subtitle: l10n.restaurantParties(r.adults, r.children),
        status: r.state,
        children: [
          InfoLine(
            AppIcons.calendarDots,
            '${formatDate(context, r.startAt.toLocal())}, '
            '${TimeOfDay.fromDateTime(r.startAt.toLocal()).format(context)}',
          ),
          TripLinkButton(
            path:
                '/api/restaurant-reservation-requests/${Uri.encodeComponent(r.id)}',
            tripId: r.tripId,
            onChanged: () => ref.invalidate(myRestaurantRequestsProvider),
          ),
          if (r.decisionReason != null)
            InfoLine(AppIcons.chatCircleText, r.decisionReason!),
          if (r.canCancel)
            _CancelButton(
              key: Key('cancel-restaurant-${r.id}'),
              onPressed: () => _run(
                context,
                ref,
                () => ref
                    .read(reservationsRepositoryProvider)
                    .cancelRestaurantRequest(r),
                () => ref.invalidate(myRestaurantRequestsProvider),
              ),
            ),
        ],
      );
    },
  );
}

class _GuidesTab extends StatelessWidget {
  const _GuidesTab();

  @override
  Widget build(BuildContext context) => _AsyncList<GuideInquiry>(
    provider: myInquiriesProvider,
    emptyIcon: AppIcons.personSimpleHike,
    discover: Routes.guides,
    itemBuilder: (context, ref, i) => BookingCard(
      key: Key('inquiry-${i.id}'),
      icon: AppIcons.personSimpleHike,
      title: i.goals ?? AppLocalizations.of(context).inquiryDetailTitle,
      status: i.state,
      onTap: () => context.push(Routes.guideInquiry(i.id)),
      children: [
        InfoLine(AppIcons.calendarDots, formatDate(context, i.createdAt)),
      ],
    ),
  );
}

class _RentalsTab extends StatelessWidget {
  const _RentalsTab();

  @override
  Widget build(BuildContext context) => _AsyncList<RentalBooking>(
    provider: myRentalsProvider,
    emptyIcon: AppIcons.motorcycle,
    discover: Routes.rentals,
    itemBuilder: (context, ref, r) {
      final l10n = AppLocalizations.of(context);
      return BookingCard(
        key: Key('rental-${r.id}'),
        icon: AppIcons.motorcycle,
        title: '${r.itemName} × ${r.quantity}',
        subtitle: r.code,
        status: r.status,
        children: [
          DateSpan(
            fromLabel: l10n.bookingFrom,
            from: formatDate(context, r.pickupAt),
            toLabel: l10n.bookingTo,
            to: formatDate(context, r.returnAt),
          ),
          const SizedBox(height: AppSpacing.md),
          PriceText(formatVnd(context, r.total)),
          TripLinkButton(
            path: '/api/rental-bookings/${Uri.encodeComponent(r.id)}',
            tripId: r.tripId,
            onChanged: () => ref.invalidate(myRentalsProvider),
          ),
          if (r.canCancel)
            _CancelButton(
              key: Key('cancel-rental-${r.id}'),
              onPressed: () => _run(
                context,
                ref,
                () =>
                    ref.read(reservationsRepositoryProvider).cancelRental(r.id),
                () => ref.invalidate(myRentalsProvider),
              ),
            ),
        ],
      );
    },
  );
}
