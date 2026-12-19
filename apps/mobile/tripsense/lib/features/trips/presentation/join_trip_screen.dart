import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/trips_repository_impl.dart';
import '../domain/trips.dart';
import 'trip_labels.dart';
import 'trips_controller.dart';

final _previewProvider = FutureProvider.autoDispose
    .family<TripInvitationPreview, String>(
      (ref, token) =>
          ref.read(tripsRepositoryProvider).previewInvitation(token),
      retry: (_, _) => null,
    );

/// `/trips/join?token=...`: preview an invitation link, then accept/decline.
class JoinTripScreen extends ConsumerStatefulWidget {
  const JoinTripScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<JoinTripScreen> createState() => _JoinTripScreenState();
}

class _JoinTripScreenState extends ConsumerState<JoinTripScreen> {
  bool _busy = false;

  Future<void> _respond({required bool accept}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(tripsRepositoryProvider)
          .respondInvitationByToken(widget.token, accept: accept);
      ref.invalidate(tripsControllerProvider);
      ref.invalidate(pendingInvitationsProvider);
      if (mounted) context.popOr(Routes.trips);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    final l10n = AppLocalizations.of(context);
    final preview = token.isEmpty ? null : ref.watch(_previewProvider(token));
    // A dead link still needs somewhere to go.
    final invalid = EmptyView(
      message: l10n.tripJoinInvalid,
      icon: AppIcons.linkBreak,
      actionLabel: l10n.tripJoinToTrips,
      onAction: () => context.go(Routes.trips),
    );

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.tripJoinTitle),
      ),
      body: preview == null
          ? invalid
          : preview.when(
              loading: () => const LoadingView(),
              error: (e, _) => invalid,
              data: (data) => Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      data.tripName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(roleLabel(l10n, data.role)),
                    const SizedBox(height: AppSpacing.xl),
                    if (data.status == TripInvitationStatus.pending) ...[
                      FilledButton(
                        key: const Key('join-accept'),
                        onPressed: _busy ? null : () => _respond(accept: true),
                        child: Text(l10n.tripInvitationAccept),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton(
                        key: const Key('join-decline'),
                        onPressed: _busy ? null : () => _respond(accept: false),
                        child: Text(l10n.tripInvitationDecline),
                      ),
                    ] else
                      Text(l10n.tripJoinInvalid),
                  ],
                ),
              ),
            ),
    );
  }
}
