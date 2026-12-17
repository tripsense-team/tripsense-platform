import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

/// The traveler's own support requests (created from booking screens).
class SupportCasesScreen extends ConsumerWidget {
  const SupportCasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(supportCasesProvider);
    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.supportCasesTitle),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(supportCasesProvider);
          await ref
              .read(supportCasesProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => ListView(
            children: [
              ErrorView(
                error: e,
                onRetry: () => ref.invalidate(supportCasesProvider),
              ),
            ],
          ),
          data: (items) => items.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: AppSpacing.xxl),
                    EmptyView(
                      message: l10n.supportCasesNone,
                      icon: AppIcons.headset,
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: [
                    for (final c in items)
                      ReservationCard(
                        key: Key('case-${c.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    supportCategoryText(l10n, c.category),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusPill(c.state),
                              ],
                            ),
                            Text(formatDate(context, c.createdAt)),
                            if (c.reason != null) Text(c.reason!),
                            if (c.resolutionNote != null)
                              Text(c.resolutionNote!),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
