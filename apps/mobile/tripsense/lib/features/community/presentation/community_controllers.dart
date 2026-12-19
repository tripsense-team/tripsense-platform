import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../collections/presentation/collections_controller.dart'
    show signedInUserIdProvider;
import '../data/community_repository_impl.dart';
import '../domain/community.dart';

CommunityRepository _repo(Ref ref) => ref.read(communityRepositoryProvider);

typedef FeedKey = ({FeedFilter filter, String? userId});

class FeedState {
  const FeedState({
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.total,
  });

  final int? total;
  final List<SocialPost> items;
  final int page;
  final bool hasMore;
}

/// Paged feed of posts (everyone's, or one user's when `userId` is set).
class FeedController extends AsyncNotifier<FeedState> {
  FeedController(this.key);

  final FeedKey key;
  static const pageSize = 10;
  bool _loadingMore = false;

  @override
  Future<FeedState> build() async {
    if (ref.watch(signedInUserIdProvider) == null) return const FeedState();
    final page = await _repo(
      ref,
    ).feed(filter: key.filter, userId: key.userId, size: pageSize);
    return FeedState(
      items: page.items,
      page: page.page,
      hasMore: page.hasMore,
      total: page.total,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    try {
      final next = await _repo(ref).feed(
        filter: key.filter,
        userId: key.userId,
        page: current.page + 1,
        size: pageSize,
      );
      if (!ref.mounted) return;
      final known = {for (final p in current.items) p.id};
      state = AsyncData(
        FeedState(
          items: [
            ...current.items,
            for (final p in next.items)
              if (!known.contains(p.id)) p,
          ],
          page: next.page,
          hasMore: next.hasMore,
          total: next.total,
        ),
      );
    } on Object {
      // Keep what is shown; scrolling again retries.
    } finally {
      _loadingMore = false;
    }
  }

  void replace(SocialPost post) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      FeedState(
        items: [for (final p in current.items) p.id == post.id ? post : p],
        page: current.page,
        hasMore: current.hasMore,
        total: current.total,
      ),
    );
  }

  void remove(String postId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      FeedState(
        items: [
          for (final p in current.items)
            if (p.id != postId) p,
        ],
        page: current.page,
        hasMore: current.hasMore,
        total: current.total == null ? null : current.total! - 1,
      ),
    );
  }
}

final feedControllerProvider = AsyncNotifierProvider.autoDispose
    .family<FeedController, FeedState, FeedKey>(
      FeedController.new,
      retry: (_, _) => null,
    );

final postProvider = FutureProvider.autoDispose.family<SocialPost, String>(
  (ref, id) => _repo(ref).post(id),
  retry: (_, _) => null,
);

final commentsProvider = FutureProvider.autoDispose
    .family<List<PostComment>, String>(
      (ref, postId) => _repo(ref).comments(postId),
      retry: (_, _) => null,
    );

final suggestedCreatorsProvider =
    FutureProvider.autoDispose<List<SuggestedCreator>>(
      (ref) => _repo(ref).suggestedCreators(),
      retry: (_, _) => null,
    );

final trendingDestinationsProvider =
    FutureProvider.autoDispose<List<TrendingDestination>>(
      (ref) => _repo(ref).trendingDestinations(),
      retry: (_, _) => null,
    );

/// Weather of a destination (`danang`, `hue`, `hoian`); null when unavailable.
final destinationWeatherProvider = FutureProvider.autoDispose
    .family<DestinationWeather?, String>(
      (ref, cityId) => _repo(ref).weather(cityId),
      retry: (_, _) => null,
    );

class SavedPostsState {
  const SavedPostsState({this.items = const [], this.nextCursor});

  final List<SocialPost> items;
  final String? nextCursor;
}

class SavedPostsController extends AsyncNotifier<SavedPostsState> {
  bool _loadingMore = false;

  @override
  Future<SavedPostsState> build() async {
    if (ref.watch(signedInUserIdProvider) == null) {
      return const SavedPostsState();
    }
    final page = await _repo(ref).savedTripShares();
    return SavedPostsState(items: page.items, nextCursor: page.nextCursor);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  void replace(SocialPost post) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      SavedPostsState(
        items: [for (final p in current.items) p.id == post.id ? post : p],
        nextCursor: current.nextCursor,
      ),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.nextCursor == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final next = await _repo(ref).savedTripShares(cursor: current.nextCursor);
      if (!ref.mounted) return;
      state = AsyncData(
        SavedPostsState(
          items: [...current.items, ...next.items],
          nextCursor: next.nextCursor,
        ),
      );
    } on Object {
      // Ignored; the next scroll retries.
    } finally {
      _loadingMore = false;
    }
  }
}

final savedPostsControllerProvider =
    AsyncNotifierProvider.autoDispose<SavedPostsController, SavedPostsState>(
      SavedPostsController.new,
      retry: (_, _) => null,
    );

/// Optimistic like / save helpers shared by every screen showing a post.
/// They return the updated post, or throw (callers then keep the old one).
class PostActions {
  const PostActions(this._repository);

  final CommunityRepository _repository;

  Future<SocialPost> toggleLike(SocialPost post) async {
    final result = await _repository.setLike(post.id, like: !post.isLiked);
    return post.copyWith(
      isLiked: result.liked,
      likeCount: result.count > 0 || !result.liked
          ? result.count
          : post.likeCount + 1,
    );
  }

  Future<SocialPost> toggleSave(SocialPost post) async {
    await _repository.setSaved(post.id, saved: !post.isSaved);
    return post.copyWith(isSaved: !post.isSaved);
  }
}

final postActionsProvider = Provider<PostActions>(
  (ref) => PostActions(ref.watch(communityRepositoryProvider)),
);

final sharedItineraryProvider = FutureProvider.autoDispose
    .family<SharedItinerary, String>(
      (ref, postId) =>
          ref.watch(communityRepositoryProvider).sharedItinerary(postId),
      retry: (_, _) => null,
    );
