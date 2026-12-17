import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_buttons.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/community.dart';
import 'community_controllers.dart';
import 'widgets/discovery_rail.dart';
import 'widgets/post_card.dart';

/// Community feed (opened from the avatar menu).
/// Posts read before the weather, destinations and creators break in.
const discoveryAfter = 4;

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  final _scroll = ScrollController();
  FeedFilter _filter = FeedFilter.all;

  FeedKey get _key => (filter: _filter, userId: null);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 500) {
        ref.read(feedControllerProvider(_key).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String _label(AppLocalizations l10n, FeedFilter f) => switch (f) {
    FeedFilter.all => l10n.communityFilterAll,
    FeedFilter.standard => l10n.communityFilterPosts,
    FeedFilter.tripShare => l10n.communityFilterTrips,
  };

  Future<void> _refresh() async {
    ref.invalidate(suggestedCreatorsProvider);
    ref.invalidate(trendingDestinationsProvider);
    await ref.read(feedControllerProvider(_key).notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(feedControllerProvider(_key));
    final notifier = ref.read(feedControllerProvider(_key).notifier);

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.communityTitle),
        actions: [
          IconButton(
            key: const Key('community-saved'),
            tooltip: l10n.communitySaved,
            icon: const Icon(AppIcons.bookmarkSimple),
            onPressed: () => context.push(Routes.communitySaved),
          ),
        ],
      ),
      floatingActionButton: AppFab(
        key: const Key('community-compose'),
        onPressed: () async {
          final created = await context.push<bool>(Routes.communityCompose);
          if (created == true) unawaited(notifier.refresh());
        },
        icon: const Icon(AppIcons.pencilSimple),
        label: Text(l10n.communityNewPost),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: feed.when(
          loading: () => const LoadingView(),
          error: (e, _) => ListView(
            children: [ErrorView(error: e, onRetry: notifier.refresh)],
          ),
          data: (state) => ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              96,
            ),
            children: [
              PageBanner(
                key: const Key('community-banner'),
                art: EmptyArtKind.community,
                title: l10n.communityBannerTitle,
                body: l10n.communityBannerBody,
                onTap: () async {
                  final created = await context.push<bool>(
                    Routes.communityCompose,
                  );
                  if (created == true) unawaited(notifier.refresh());
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _FilterBar(
                selected: _filter,
                label: (f) => _label(l10n, f),
                onSelected: (f) => setState(() => _filter = f),
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.items.isEmpty)
                EmptyView(
                  message: l10n.communityEmpty,
                  icon: AppIcons.chatsCircle,
                ),
              // Stories first; discovery comes after a few of them.
              for (final (i, post) in state.items.indexed) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: PostCard(
                    post: post,
                    onChanged: notifier.replace,
                    onDeleted: () {
                      notifier.remove(post.id);
                      showTextSnack(context, l10n.tripDetailDeleted);
                    },
                  ),
                ),
                if (i == discoveryAfter - 1) const DiscoveryRail(),
              ],
              if (state.items.length < discoveryAfter) const DiscoveryRail(),
              if (state.hasMore)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: LoadingView(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three feeds as one segmented control.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final FeedFilter selected;
  final String Function(FeedFilter) label;
  final ValueChanged<FeedFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          for (final f in FeedFilter.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: f == selected,
                child: InkWell(
                  key: Key('feed-filter-${f.name}'),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => onSelected(f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: f == selected
                          ? colors.card
                          : colors.card.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: f == selected ? AppShadows.float : null,
                    ),
                    child: Text(
                      label(f),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: f == selected
                            ? colors.brandText
                            : colors.mutedForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
