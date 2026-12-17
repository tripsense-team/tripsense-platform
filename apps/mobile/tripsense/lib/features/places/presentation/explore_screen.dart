import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/brand.dart';
import '../../../core/ui/page_header.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/widgets/save_button.dart';
import '../../map/presentation/places_map.dart';
import '../../shell/main_shell.dart';
import '../domain/destinations.dart';
import '../domain/place.dart';
import 'explore_controller.dart';
import 'widgets/explore_header.dart';
import 'widgets/place_card.dart';

String _tabLabel(AppLocalizations l10n, ExploreTab tab) => switch (tab) {
  ExploreTab.forYou => l10n.exploreTabForYou,
  ExploreTab.food => l10n.exploreTabFood,
  ExploreTab.cafes => l10n.exploreTabCafes,
  ExploreTab.stays => l10n.exploreTabStays,
  ExploreTab.attractions => l10n.exploreTabAttractions,
};

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _mapMode = false;
  bool _searchOpen = false;
  final _headerKey = GlobalKey();
  final _bandKey = GlobalKey();
  final _catsKey = GlobalKey();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    // `autofocus` is ignored while the tapped search box on the page still
    // holds focus, so ask for it once the layer is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _searchOpen) _focus.requestFocus();
    });
  }

  /// Leaves the search layer. Whatever was typed but not submitted is dropped;
  /// the box goes back to the query that is actually showing.
  void _closeSearch() {
    _focus.unfocus();
    ref.read(autocompleteControllerProvider.notifier).clear();
    final state = ref.read(exploreControllerProvider);
    _controller.text = state.isSearching ? state.query : '';
    setState(() => _searchOpen = false);
  }

  void _submit(String text) {
    _focus.unfocus();
    ref.read(autocompleteControllerProvider.notifier).clear();
    ref.read(exploreControllerProvider.notifier).search(text);
    setState(() => _searchOpen = false);
    // The results replace the feed, so they start from the top.
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// A suggestion already names a place, so it opens that place. Searching
  /// again by its title can come back empty.
  void _pickSuggestion(PlaceSuggestion s) {
    if (s.id.isEmpty) {
      _controller.text = s.title;
      return _submit(s.title);
    }
    _closeSearch();
    context.push(
      Routes.place(s.id),
      extra: Place(id: s.id, name: s.title, address: s.subtitle),
    );
  }

  void _clear() {
    _controller.clear();
    ref.read(autocompleteControllerProvider.notifier).clear();
    ref.read(exploreControllerProvider.notifier).clearSearch();
  }

  Future<void> _pickDestination() async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(exploreControllerProvider.notifier);
    final current = ref.read(exploreControllerProvider).destination;
    final picked = await showModalBottomSheet<DestinationPreset>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // Sheet titles are left-aligned throughout the app.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Text(
                l10n.exploreChooseDestination,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final d in destinationPresets)
              AppListTile(
                key: Key('destination-${d.id}'),
                title: Text(d.name),
                trailing: d.id == current.id
                    ? const Icon(AppIcons.check)
                    : null,
                onTap: () => Navigator.of(context).pop(d),
              ),
          ],
        ),
      ),
    );
    if (picked != null) controller.selectDestination(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(exploreControllerProvider);
    final suggestions = ref.watch(autocompleteControllerProvider).value ?? [];
    final controller = ref.read(exploreControllerProvider.notifier);
    // The box in the page only opens the search layer; typing happens there.
    final search = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: TextField(
        key: const Key('explore-search'),
        controller: _controller,
        readOnly: true,
        showCursor: false,
        onTap: _openSearch,
        decoration: InputDecoration(
          hintText: l10n.exploreSearchHint,
          prefixIcon: const Icon(AppIcons.magnifyingGlass),
          border: _pillBorder(Colors.transparent),
          enabledBorder: _pillBorder(Colors.transparent),
          focusedBorder: _pillBorder(Colors.transparent),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  key: const Key('explore-clear'),
                  tooltip: l10n.exploreClearSearch,
                  icon: const Icon(AppIcons.x),
                  onPressed: _clear,
                ),
        ),
      ),
    );
    final categories = KeyedSubtree(
      key: _catsKey,
      child: ExploreCategories(
        selected: state.tab,
        label: (tab) => _tabLabel(l10n, tab),
        onSelected: (tab) {
          _controller.clear();
          controller.selectTab(tab);
        },
      ),
    );

    // The map needs the room: the orange band steps aside.
    final compact = _mapMode;
    final header = KeyedSubtree(
      key: _headerKey,
      child: compact
          ? SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TabHeader(
                    title: l10n.appName,
                    leading: const BrandMark(size: 32),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.sm,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                  ),
                  search,
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    child: Row(
                      children: [
                        DestinationChip(
                          key: const Key('destination-pill'),
                          destination: state.destination.name,
                          onTap: _pickDestination,
                        ),
                        const Spacer(),
                        TextButton.icon(
                          key: const Key('map-toggle'),
                          onPressed: () => setState(() => _mapMode = !_mapMode),
                          icon: Icon(
                            _mapMode
                                ? AppIcons.listBullets
                                : AppIcons.mapTrifoldFill,
                            size: 18,
                          ),
                          label: Text(
                            _mapMode
                                ? l10n.exploreShowList
                                : l10n.exploreShowMap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  categories,
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExploreBand(
                  key: _bandKey,
                  destination: state.destination,
                  onPick: _pickDestination,
                  onSwitch: controller.selectDestination,
                  onMap: () => setState(() => _mapMode = true),
                  onSearch: _openSearch,
                ),
                search,
                if (!state.isSearching) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.sm,
                      0,
                    ),
                    child: ExploreServices(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.md,
                      AppSpacing.page,
                      0,
                    ),
                    child: ExplorePlanCard(destination: state.destination.name),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.xl,
                      AppSpacing.page,
                      AppSpacing.md,
                    ),
                    child: Text(
                      l10n.explorePlacesIn(state.destination.name),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ] else
                  const SizedBox(height: AppSpacing.md),
                // Search results are not a category: no chip stays selected.
                if (!state.isSearching) ...[
                  categories,
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
    );

    final Widget page = _mapMode
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              Expanded(child: _MapResults(state: state)),
            ],
          )
        : _CollapsingBar(
            bandKey: _bandKey,
            chipsKey: _catsKey,
            bar: (showChips) => _CompactBar(
              showChips: showChips,
              city: state.destination.name,
              onPick: _pickDestination,
              // Opens the search layer where the page is: no scrolling to the
              // top first, and closing returns to the same spot.
              onSearch: _openSearch,
              onMap: () => setState(() => _mapMode = true),
              categories: ExploreCategories(
                selected: state.tab,
                label: (tab) => _tabLabel(l10n, tab),
                onSelected: (tab) {
                  _controller.clear();
                  controller.selectTab(tab);
                },
              ),
            ),
            child: _Results(state: state, header: header, scroll: _scroll),
          );

    // Back closes the search layer, then the map, before it leaves the app.
    return PopScope(
      canPop: !_searchOpen && !_mapMode,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_searchOpen) {
          _closeSearch();
        } else {
          setState(() => _mapMode = false);
        }
      },
      child: Stack(
        children: [
          Positioned.fill(child: page),
          if (_searchOpen)
            Positioned.fill(
              child: _SearchLayer(
                controller: _controller,
                focus: _focus,
                suggestions: suggestions,
                onChanged: (value) {
                  setState(() {});
                  ref
                      .read(autocompleteControllerProvider.notifier)
                      .onQueryChanged(value, state.destination);
                },
                onSubmit: _submit,
                onPick: _pickSuggestion,
                onClose: _closeSearch,
              ),
            ),
        ],
      ),
    );
  }
}

/// Full-page search over Explore: back, a box that is already focused, and
/// suggestions below it. The page underneath keeps its scroll position.
class _SearchLayer extends StatelessWidget {
  const _SearchLayer({
    required this.controller,
    required this.focus,
    required this.suggestions,
    required this.onChanged,
    required this.onSubmit,
    required this.onPick,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final List<PlaceSuggestion> suggestions;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final ValueChanged<PlaceSuggestion> onPick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Material(
          key: const Key('search-layer'),
          color: colors.background,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xs,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: const Key('search-back'),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        icon: const Icon(AppIcons.arrowLeft),
                        onPressed: onClose,
                      ),
                      Expanded(
                        child: TextField(
                          key: const Key('explore-search-input'),
                          controller: controller,
                          focusNode: focus,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          onChanged: onChanged,
                          onSubmitted: onSubmit,
                          decoration: InputDecoration(
                            hintText: l10n.exploreSearchHint,
                            prefixIcon: const Icon(AppIcons.magnifyingGlass),
                            border: _pillBorder(Colors.transparent),
                            enabledBorder: _pillBorder(Colors.transparent),
                            focusedBorder: _pillBorder(colors.primary, 1.5),
                            suffixIcon: controller.text.isEmpty
                                ? null
                                : IconButton(
                                    key: const Key('search-clear-text'),
                                    tooltip: l10n.exploreClearSearch,
                                    icon: const Icon(AppIcons.x),
                                    onPressed: () {
                                      controller.clear();
                                      onChanged('');
                                    },
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: suggestions.isEmpty
                      ? (controller.text.trim().isEmpty
                            ? SingleChildScrollView(
                                child: EmptyView(
                                  icon: AppIcons.magnifyingGlass,
                                  message: l10n.exploreSearchEmpty,
                                ),
                              )
                            : const SizedBox.shrink())
                      : _Suggestions(suggestions: suggestions, onPick: onPick),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Explore draws under the status bar. Once the orange band has scrolled
/// past, a compact orange bar slides down in its place: city, search, map and
/// the category chips stay one tap away.
class _CollapsingBar extends StatefulWidget {
  const _CollapsingBar({
    required this.bandKey,
    required this.chipsKey,
    required this.bar,
    required this.child,
  });

  final GlobalKey bandKey;

  /// The category chips in the page: the bar repeats them only once they have
  /// scrolled out of sight, so they never show twice.
  final GlobalKey chipsKey;
  final Widget Function(bool showChips) bar;
  final Widget child;

  @override
  State<_CollapsingBar> createState() => _CollapsingBarState();
}

class _CollapsingBarState extends State<_CollapsingBar> {
  bool _shown = false;
  bool _chips = false;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final band = widget.bandKey.currentContext?.size?.height ?? 280;
    // Slide in as soon as the orange no longer reaches below the status bar
    // (28 is the band's white cap), so light icons never sit on white.
    final top = MediaQuery.paddingOf(context).top;
    final shown = n.metrics.pixels > band - top - 28;
    final box = widget.chipsKey.currentContext?.findRenderObject();
    var chips = shown;
    if (box is RenderBox && box.attached) {
      final y = box.localToGlobal(Offset.zero).dy;
      // The bar is the status inset + 56 tall; chips under it are covered.
      chips = shown && y < top + 56 + AppSpacing.sm;
    }
    if (shown != _shown || chips != _chips) {
      setState(() {
        _shown = shown;
        _chips = chips;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween(
                  begin: const Offset(0, -1),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
              child: _shown ? widget.bar(_chips) : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactBar extends StatelessWidget {
  const _CompactBar({
    required this.city,
    required this.onPick,
    required this.onSearch,
    required this.onMap,
    required this.categories,
    required this.showChips,
  });

  final bool showChips;
  final String city;
  final VoidCallback onPick;
  final VoidCallback onSearch;
  final VoidCallback onMap;
  final Widget categories;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      key: const Key('explore-compact-bar'),
      color: colors.background,
      elevation: 2,
      shadowColor: Colors.black26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.light.brand,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const MenuButton(onBand: true),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: onPick,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  city,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(AppIcons.caretDown, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.exploreSearchHint,
                      color: Colors.white,
                      icon: const Icon(AppIcons.magnifyingGlass),
                      onPressed: onSearch,
                    ),
                    IconButton(
                      tooltip: l10n.exploreShowMap,
                      color: Colors.white,
                      icon: const Icon(AppIcons.mapTrifold),
                      onPressed: onMap,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ),
              ),
            ),
          ),
          if (showChips)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: categories,
            ),
        ],
      ),
    );
  }
}

OutlineInputBorder _pillBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      borderSide: BorderSide(color: color, width: width),
    );

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.suggestions, required this.onPick});

  final List<PlaceSuggestion> suggestions;
  final ValueChanged<PlaceSuggestion> onPick;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      for (final s in suggestions)
        AppListTile(
          leading: const Icon(AppIcons.mapPin),
          title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: s.subtitle == null
              ? null
              : Text(s.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => onPick(s),
        ),
    ],
  );
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.state,
    required this.header,
    required this.scroll,
  });

  final ExploreState state;
  final Widget header;
  final ScrollController scroll;

  /// Header plus a state (loading, empty, error) under it. Scrolls, so a short
  /// screen never overflows while the header is this tall.
  Widget _fixed(Widget body) => CustomScrollView(
    controller: scroll,
    slivers: [
      SliverToBoxAdapter(child: header),
      SliverFillRemaining(hasScrollBody: false, child: body),
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(exploreControllerProvider.notifier);

    return state.places.when(
      loading: () => _fixed(const _Skeleton()),
      error: (error, _) =>
          _fixed(ErrorView(error: error, onRetry: controller.refresh)),
      data: (places) {
        if (places.isEmpty) {
          return _fixed(
            EmptyView(
              icon: AppIcons.magnifyingGlass,
              message: '${l10n.exploreEmptyTitle}\n${l10n.exploreEmptyHint}',
            ),
          );
        }
        final note = state.isSearching
            ? l10n.exploreSearchResults(state.query)
            : (state.usedFallback ? l10n.exploreFallbackNote : null);
        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView.builder(
            key: const Key('explore-list'),
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: AppSpacing.page),
            itemCount: places.length + (note == null ? 1 : 2) + 1,
            itemBuilder: (context, i) {
              if (i == 0) return header;
              if (note != null && i == 1) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: Text(
                    note,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.colors.mutedForeground,
                    ),
                  ),
                );
              }
              final offset = note == null ? 1 : 2;
              if (i == places.length + offset) {
                return _LoadMoreFooter(
                  visible: state.canLoadMore,
                  loading: state.loadingMore,
                  onPressed: controller.loadMore,
                );
              }
              final place = places[i - offset];
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.md,
                ),
                child: PlaceCard(
                  place: place,
                  trailing: SaveButton(place: place),
                  onTap: () =>
                      context.push(Routes.place(place.id), extra: place),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// "Load more" button; also fires when the user scrolls to it.
class _LoadMoreFooter extends StatefulWidget {
  const _LoadMoreFooter({
    required this.visible,
    required this.loading,
    required this.onPressed,
  });

  final bool visible;
  final bool loading;
  final VoidCallback onPressed;

  @override
  State<_LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<_LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    // Reaching the footer (lazy list) means the user scrolled to the end.
    if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.visible && !widget.loading) widget.onPressed();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && !widget.loading) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Center(
        child: widget.loading
            ? const SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            : OutlinedButton(
                key: const Key('explore-load-more'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: widget.onPressed,
                child: Text(AppLocalizations.of(context).exploreLoadMore),
              ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      key: const Key('explore-skeleton'),
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            Container(
              height: 240,
              decoration: BoxDecoration(
                color: colors.muted,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

/// Current results as pins; tapping a pin shows a compact card over the map.
class _MapResults extends ConsumerStatefulWidget {
  const _MapResults({required this.state});

  final ExploreState state;

  @override
  ConsumerState<_MapResults> createState() => _MapResultsState();
}

class _MapResultsState extends ConsumerState<_MapResults> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final controller = ref.read(exploreControllerProvider.notifier);

    return state.places.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(error: error, onRetry: controller.refresh),
      data: (places) {
        final located = [
          for (final p in places)
            if (p.location != null) p,
        ];
        Place? selected;
        for (final p in located) {
          if (p.id == _selectedId) selected = p;
        }
        final dest = state.destination;
        return Stack(
          children: [
            Positioned.fill(
              child: ref.watch(placesMapBuilderProvider)(
                context,
                PlacesMapData(
                  markers: [
                    for (final p in located)
                      MapMarker(id: p.id, point: p.location!),
                  ],
                  center: GeoPoint(dest.lat, dest.lng),
                  selectedId: selected?.id,
                  onSelect: (id) => setState(() => _selectedId = id),
                ),
              ),
            ),
            if (selected != null)
              Positioned(
                left: AppSpacing.page,
                right: AppSpacing.page,
                bottom: AppSpacing.page,
                child: PlaceMiniCard(
                  key: const Key('map-selected-card'),
                  place: selected,
                  trailing: SaveButton(place: selected),
                  onTap: () =>
                      context.push(Routes.place(selected!.id), extra: selected),
                ),
              ),
          ],
        );
      },
    );
  }
}
