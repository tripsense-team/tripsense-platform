import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/snack.dart' show confirmDialog;
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../profile/presentation/profile_controller.dart';
import '../data/trips_repository_impl.dart';
import '../domain/trips.dart';
import 'trip_labels.dart';
import 'trips_controller.dart';

Future<void> showTripMembersSheet(BuildContext context, String tripId) =>
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        // Own messenger so snackbars show above the sheet, not behind it.
        builder: (_, controller) => ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: TripMembersSheet(
              tripId: tripId,
              scrollController: controller,
            ),
          ),
        ),
      ),
    );

/// Members, pending invitations and the invite form of one trip.
class TripMembersSheet extends ConsumerStatefulWidget {
  const TripMembersSheet({
    super.key,
    required this.tripId,
    this.scrollController,
  });

  final String tripId;
  final ScrollController? scrollController;

  @override
  ConsumerState<TripMembersSheet> createState() => _TripMembersSheetState();
}

class _TripMembersSheetState extends ConsumerState<TripMembersSheet> {
  final _email = TextEditingController();
  TripMemberRole _role = TripMemberRole.editor;
  bool _inviting = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _invite() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _inviting = true);
    try {
      await ref
          .read(collaborationControllerProvider(widget.tripId).notifier)
          .invite(email, _role);
      if (!mounted) return;
      _email.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.tripInviteSent)));
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    } finally {
      if (mounted) setState(() => _inviting = false);
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.tripLeave),
        content: Text(l10n.tripLeaveHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            key: const Key('confirm-leave'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.tripLeave),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _guard(() async {
      await ref.read(tripsRepositoryProvider).leave(widget.tripId);
      ref.invalidate(tripsControllerProvider);
      if (!mounted) return;
      // Close the sheet, then the trip screen the user can no longer open.
      Navigator.pop(context);
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(collaborationControllerProvider(widget.tripId));
    final notifier = ref.read(
      collaborationControllerProvider(widget.tripId).notifier,
    );

    return state.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () =>
            ref.invalidate(collaborationControllerProvider(widget.tripId)),
      ),
      data: (data) => ListView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.page,
        ),
        children: [
          Text(
            l10n.tripMembers,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final member in data.members)
            Builder(
              builder: (context) {
                final me = ref.watch(profileProvider).value;
                final isUuid = member.label == member.userId;
                final name = me != null && member.userId == me.userId
                    ? (me.displayName ?? me.email)
                    : isUuid
                    ? roleLabel(l10n, member.role)
                    : member.label;
                return AppListTile(
                  key: Key('member-${member.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: context.colors.muted,
                    foregroundColor: context.colors.foreground,
                    child: Text(name.characters.first.toUpperCase()),
                  ),
                  title: Text(name),
                  subtitle: Text(roleLabel(l10n, member.role)),
                  trailing: data.isOwner && member.role != TripMemberRole.owner
                      ? ActionMenuButton<Object>(
                          key: Key('member-menu-${member.id}'),
                          onSelected: (value) async {
                            if (value is TripMemberRole) {
                              return _guard(
                                () => notifier.changeRole(member, value),
                              );
                            }
                            final ok = await confirmDialog(
                              context,
                              title: l10n.tripMemberRemoveTitle(name),
                              body: l10n.tripMemberRemoveBody,
                              confirmLabel: l10n.tripMemberRemove,
                            );
                            if (!ok || !mounted) return;
                            await _guard(() => notifier.remove(member));
                          },
                          itemBuilder: (_) => [
                            for (final role in const [
                              TripMemberRole.editor,
                              TripMemberRole.viewer,
                            ])
                              if (role != member.role)
                                PopupMenuItem<Object>(
                                  value: role,
                                  child: Text(roleLabel(l10n, role)),
                                ),
                            PopupMenuItem<Object>(
                              value: 'remove',
                              child: Text(l10n.tripMemberRemove),
                            ),
                          ],
                        )
                      : null,
                );
              },
            ),
          if (data.pendingInvitations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.tripPendingInvites,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final invitation in data.pendingInvitations)
              AppListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(AppIcons.envelopeSimple),
                title: Text(invitation.inviteeEmail),
                subtitle: Text(roleLabel(l10n, invitation.role)),
              ),
          ],
          if (data.isOwner) ...[
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: const Key('invite-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l10n.tripInviteEmail),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final role in const [
                  TripMemberRole.editor,
                  TripMemberRole.viewer,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: AppChip(
                      key: Key('invite-role-${role.name}'),
                      label: Text(roleLabel(l10n, role)),
                      showCheckmark: false,
                      selected: _role == role,
                      onSelected: (_) => setState(() => _role = role),
                    ),
                  ),
                const Spacer(),
                FilledButton(
                  key: const Key('invite-submit'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _inviting ? null : _invite,
                  child: Text(l10n.tripInvite),
                ),
              ],
            ),
          ] else if (data.currentUserRole != null) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('leave-trip'),
              onPressed: _leave,
              child: Text(l10n.tripLeave),
            ),
          ],
        ],
      ),
    );
  }
}
