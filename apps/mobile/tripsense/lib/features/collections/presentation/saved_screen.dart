import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/page_header.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../places/domain/place_tools.dart';
import '../../places/presentation/widgets/place_card.dart';
import '../domain/collections.dart';
import 'collection_actions.dart';
import 'collections_controller.dart';
import 'widgets/save_button.dart';

/// Saved places list (optionally for one collection), with pull to refresh
/// and infinite scroll.
class SavedPlacesList extends ConsumerWidget {
  const SavedPlacesList({
    super.key,
    this.collectionId,
    this.header,
    this.query = '',
  });

  final String? collectionId;
  final Widget? header;

  /// Client-side filter over the loaded places (diacritic-insensitive).
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = savedPlacesProvider(collectionId);
    final saved = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    // Loading, error and empty keep the header and centre in what is left.
    Widget state(Widget child) => RefreshIndicator(
      onRefresh: notifier.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverSafeArea(
            bottom: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                0,
              ),
              sliver: SliverToBoxAdapter(child: header),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(top: false, child: child),
          ),
        ],
      ),
    );

    return saved.when(
      loading: () => state(const LoadingView()),
      error: (e, _) => state(ErrorView(error: e, onRetry: notifier.refresh)),
      data: (list) {
        final items = filterSaved(list.items, query);
        if (items.isEmpty) {
          final searching = list.items.isNotEmpty;
          final title = collectionId == null
              ? l10n.savedEmptyTitle
              : l10n.savedCollectionEmptyTitle;
          final hint = collectionId == null
              ? l10n.savedEmptyHint
              : l10n.savedCollectionEmptyHint;
          return state(
            EmptyView(
              icon: AppIcons.bookmarkSimple,
              message: searching ? l10n.savedSearchEmpty : '$title\n$hint',
              actionLabel: searching ? null : l10n.savedExploreAction,
              onAction: searching ? null : () => context.go(Routes.explore),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: notifier.refresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 600) notifier.loadMore();
              return false;
            },
            child: ListView.separated(
              key: const Key('saved-list'),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                header == null ? AppSpacing.page : AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.page,
              ),
              itemCount: items.length + (header == null ? 0 : 1),
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
              itemBuilder: (context, i) {
                if (header != null && i == 0) return header!;
                final item = items[i - (header == null ? 0 : 1)];
                return PlaceCard(
                  place: item.place,
                  trailing: SaveButton(place: item.place),
                  onTap: () => context.push(
                    Routes.place(item.place.id),
                    extra: item.place,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Path segment of the page that lists every saved place.
const allSavedId = 'all';

/// "Saved" bottom tab: the collections as tiles, each opening its own page.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final collections = ref.watch(collectionsControllerProvider);
    final all = ref.watch(savedPlacesProvider(null));

    Future<void> refresh() async {
      ref.invalidate(savedPlacesProvider);
      await ref.read(collectionsControllerProvider.notifier).refresh();
    }

    final items = collections.value ?? const <PlaceCollection>[];
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return RefreshIndicator(
      onRefresh: refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth - AppSpacing.page * 2;
          final columns = (width / 240).ceil().clamp(2, 5);
          final tile = (width - AppSpacing.md * (columns - 1)) / columns;
          return CustomScrollView(
            key: const Key('saved-grid'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverSafeArea(
                bottom: false,
                sliver: SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TabHeader(title: l10n.savedTitle),
                  ),
                ),
              ),
              if (collections.isLoading && !collections.hasValue)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingView(),
                )
              else if (collections.hasError && !collections.hasValue)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(error: collections.error!, onRetry: refresh),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisSpacing: AppSpacing.lg,
                      mainAxisExtent: tile + 8 + 48 * textScale,
                    ),
                    delegate: SliverChildListDelegate([
                      _CollectionTile(
                        key: const Key('saved-tile-all'),
                        collectionId: null,
                        name: l10n.savedAllPlaces,
                        count: all.value?.total ?? all.value?.items.length,
                      ),
                      for (final c in items)
                        _CollectionTile(
                          key: Key('saved-tile-${c.id}'),
                          collectionId: c.id,
                          name: c.name,
                          count: c.placeCount,
                          menu: ActionMenuButton<String>(
                            key: Key('collection-menu-${c.id}'),
                            onSelected: (v) => v == 'edit'
                                ? editCollection(context, ref, c)
                                : deleteCollection(context, ref, c),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: MenuLabel(
                                  AppIcons.pencilSimple,
                                  l10n.collectionRename,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: MenuLabel(
                                  AppIcons.trash,
                                  l10n.collectionDelete,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  sliver: SliverToBoxAdapter(
                    child: OutlinedButton.icon(
                      key: const Key('collection-new'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        textStyle: theme.textTheme.labelLarge,
                      ),
                      icon: const Icon(AppIcons.plus, size: 20),
                      label: Text(l10n.collectionCreate),
                      onPressed: () async {
                        final created = await editCollection(context, ref);
                        if (created != null && context.mounted) {
                          unawaited(
                            context.push(Routes.collectionDetail(created.id)),
                          );
                        }
                      },
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Square cover (the first saved place in it), then name and size. A
/// collection's own actions sit on its cover.
class _CollectionTile extends ConsumerWidget {
  const _CollectionTile({
    super.key,
    required this.collectionId,
    required this.name,
    required this.count,
    this.menu,
  });

  final String? collectionId;
  final String name;
  final int? count;
  final Widget? menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final first = ref
        .watch(savedPlacesProvider(collectionId))
        .value
        ?.items
        .firstOrNull;
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push(
                Routes.collectionDetail(collectionId ?? allSavedId),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: first == null
                          ? ColoredBox(
                              color: colors.brandSoft,
                              child: Center(
                                child: Icon(
                                  AppIcons.heart,
                                  size: 32,
                                  color: colors.foreground,
                                ),
                              ),
                            )
                          : PlaceImage(
                              place: first.place,
                              aspectRatio: 1,
                              compact: true,
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (count != null)
                    Text(
                      l10n.collectionPlacesCount(count!),
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (menu != null)
          Positioned(
            top: 6,
            right: 6,
            child: Material(
              color: colors.background.withValues(alpha: 0.92),
              shape: const CircleBorder(),
              child: menu,
            ),
          ),
      ],
    );
  }
}

/// The places of one collection ([allSavedId] for all of them), with rename
/// and delete in the app bar.
class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final collectionId = widget.id == allSavedId ? null : widget.id;
    final current = ref
        .watch(collectionsControllerProvider)
        .value
        ?.where((c) => c.id == collectionId)
        .firstOrNull;

    final query = _search.text;
    // Nothing to search until the list has something in it.
    final searchable =
        query.isNotEmpty ||
        (ref
                .watch(savedPlacesProvider(collectionId))
                .value
                ?.items
                .isNotEmpty ??
            false);

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          collectionId == null ? l10n.savedAllPlaces : current?.name ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (current != null) ...[
            IconButton(
              key: const Key('collection-rename'),
              tooltip: l10n.collectionRename,
              icon: const Icon(AppIcons.pencilSimple),
              onPressed: () => editCollection(context, ref, current),
            ),
            IconButton(
              key: const Key('collection-delete'),
              tooltip: l10n.collectionDelete,
              icon: const Icon(AppIcons.trash),
              onPressed: () async {
                if (await deleteCollection(context, ref, current) &&
                    context.mounted) {
                  context.popOr(Routes.saved);
                }
              },
            ),
          ],
        ],
      ),
      body: SavedPlacesList(
        collectionId: collectionId,
        query: query,
        header: !searchable
            ? null
            : TextField(
                key: const Key('saved-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l10n.savedSearchHint,
                  prefixIcon: const Icon(AppIcons.magnifyingGlass),
                ),
              ),
      ),
    );
  }
}
