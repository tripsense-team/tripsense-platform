import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/failure_message.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/notifications.dart';
import 'notifications_controller.dart';

enum _Filter { all, trips, hotels, chat }

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _Filter _filter = _Filter.all;

  bool _matches(AppNotification n) => switch (_filter) {
    _Filter.all => true,
    _Filter.trips => n.kind == NotificationKind.tripInvitation,
    _Filter.hotels => n.kind == NotificationKind.hotel,
    _Filter.chat => n.kind == NotificationKind.chat,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(notificationsControllerProvider);
    final notifier = ref.read(notificationsControllerProvider.notifier);

    String label(_Filter f) => switch (f) {
      _Filter.all => l10n.notifAll,
      _Filter.trips => l10n.notifFilterTrips,
      _Filter.hotels => l10n.notifFilterHotels,
      _Filter.chat => l10n.notifFilterChat,
    };

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.notifTitle),
        actions: [
          IconButton(
            key: const Key('notif-mark-all'),
            tooltip: l10n.notifMarkAllRead,
            onPressed: notifier.markAllRead,
            icon: const Icon(AppIcons.checks),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              // 6px leaves the chips their full 44dp touch height.
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: 6,
              ),
              children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: AppChip(
                      key: Key('notif-filter-${f.name}'),
                      label: Text(label(f)),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: state.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e, onRetry: notifier.refresh),
              data: (items) {
                final visible = items.where(_matches).toList();
                return RefreshIndicator(
                  onRefresh: notifier.refresh,
                  child: visible.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: AppSpacing.xxl),
                            EmptyView(
                              icon: AppIcons.bell,
                              message: l10n.notifEmpty,
                            ),
                          ],
                        )
                      : ListView.separated(
                          key: const Key('notifications-list'),
                          padding: const EdgeInsets.all(AppSpacing.page),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (_, i) =>
                              _NotificationCard(notification: visible[i]),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends ConsumerStatefulWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  ConsumerState<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<_NotificationCard> {
  bool _busy = false;

  Future<void> _respond(bool accept) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(notificationsControllerProvider.notifier)
          .respondInvitation(widget.notification, accept: accept);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? l10n.notifInvitationAccepted
                : l10n.notifInvitationDeclined,
          ),
        ),
      );
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is AppFailure
                ? failureMessage(l10n, error)
                : l10n.notifOpenFailed,
          ),
        ),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open() {
    final n = widget.notification;
    switch (n.kind) {
      case NotificationKind.tripInvitation:
        break; // Actions are on the card.
      case NotificationKind.chat:
        context.go(Routes.chat);
      case NotificationKind.hotel:
        ref.read(notificationsControllerProvider.notifier).markRead(n);
        if (n.bookingId case final id?) context.push(Routes.hotelBooking(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final n = widget.notification;

    final (IconData icon, String title, String body) = switch (n.kind) {
      NotificationKind.tripInvitation => (
        AppIcons.userPlus,
        l10n.notifTripInvitationTitle,
        l10n.notifTripInvitationBody(
          n.inviterName ?? l10n.notifSomeone,
          n.tripName ?? l10n.notifNewTrip,
        ),
      ),
      NotificationKind.chat => (
        AppIcons.chatCircle,
        l10n.notifChatTitle,
        l10n.notifChatBody(n.unreadConversations, n.unreadMessages),
      ),
      NotificationKind.hotel => (
        AppIcons.buildings,
        _hotelTitle(l10n, n.eventType),
        n.message ?? l10n.notifHotelDetails,
      ),
    };

    return Material(
      color: n.read ? colors.card : colors.accent.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        key: Key('notification-${n.id}'),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: _open,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: n.read
                                ? FontWeight.w600
                                : FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(body, style: theme.textTheme.bodyMedium),
                        if (n.createdAt != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              DateFormat.yMMMd(
                                Localizations.localeOf(context).toString(),
                              ).add_Hm().format(n.createdAt!),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!n.read)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              if (n.kind == NotificationKind.tripInvitation) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: Key('invite-accept-${n.invitationId}'),
                        onPressed: _busy ? null : () => _respond(true),
                        child: Text(l10n.chatAccept),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: OutlinedButton(
                        key: Key('invite-decline-${n.invitationId}'),
                        onPressed: _busy ? null : () => _respond(false),
                        child: Text(l10n.chatDecline),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _hotelTitle(AppLocalizations l10n, String? event) =>
      switch (event) {
        'BOOKING_CONFIRMED' => l10n.notifHotelConfirmed,
        'BOOKING_CANCELLED' => l10n.notifHotelCancelled,
        'BOOKING_EXPIRED' => l10n.notifHotelExpired,
        'BOOKING_CHECKED_IN' => l10n.notifHotelCheckedIn,
        'BOOKING_CHECKED_OUT' => l10n.notifHotelCheckedOut,
        _ => l10n.notifHotelDefault,
      };
}
