import 'dart:io';

import '../../trips/domain/trips.dart';

class PostAuthor {
  const PostAuthor({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final bool isFollowing;
}

enum PostType {
  standard,
  tripShare,
  guidePromotion;

  static PostType parse(Object? raw) => switch (raw) {
    'TRIP_SHARE' => tripShare,
    'GUIDE_PROMOTION' => guidePromotion,
    _ => standard,
  };
}

/// Filter chips of the feed.
enum FeedFilter {
  all('ALL'),
  standard('STANDARD'),
  tripShare('TRIP_SHARE');

  const FeedFilter(this.apiValue);
  final String apiValue;
}

class SharedTrip {
  const SharedTrip({
    required this.name,
    required this.destinationName,
    this.coverImageUrl,
    this.dayCount,
    this.itemCount,
    this.highlights = const [],
  });

  final String name;
  final String destinationName;
  final String? coverImageUrl;
  final int? dayCount;
  final int? itemCount;
  final List<String> highlights;
}

class SocialPost {
  const SocialPost({
    required this.id,
    required this.type,
    required this.author,
    required this.content,
    required this.createdAt,
    this.mediaUrls = const [],
    this.trip,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  });

  final String id;
  final PostType type;
  final PostAuthor author;
  final String content;
  final DateTime createdAt;
  final List<String> mediaUrls;
  final SharedTrip? trip;
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final bool isSaved;

  SocialPost copyWith({
    int? likeCount,
    int? commentCount,
    bool? isLiked,
    bool? isSaved,
    String? content,
    PostAuthor? author,
  }) => SocialPost(
    id: id,
    type: type,
    author: author ?? this.author,
    content: content ?? this.content,
    createdAt: createdAt,
    mediaUrls: mediaUrls,
    trip: trip,
    likeCount: likeCount ?? this.likeCount,
    commentCount: commentCount ?? this.commentCount,
    isLiked: isLiked ?? this.isLiked,
    isSaved: isSaved ?? this.isSaved,
  );
}

class PostsPage {
  const PostsPage({
    required this.items,
    required this.page,
    required this.hasMore,
    this.nextCursor,
    this.total,
  });

  final int? total;
  final List<SocialPost> items;
  final int page;
  final bool hasMore;

  /// Cursor for the saved-posts list (page based lists leave it null).
  final String? nextCursor;
}

class PostComment {
  const PostComment({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
    this.parentId,
    this.likeCount = 0,
    this.isLiked = false,
    this.replyToName,
  });

  final String id;
  final String? parentId;
  final PostAuthor author;
  final String content;
  final DateTime createdAt;
  final int likeCount;
  final bool isLiked;
  final String? replyToName;

  PostComment copyWith({int? likeCount, bool? isLiked}) => PostComment(
    id: id,
    parentId: parentId,
    author: author,
    content: content,
    createdAt: createdAt,
    likeCount: likeCount ?? this.likeCount,
    isLiked: isLiked ?? this.isLiked,
    replyToName: replyToName,
  );
}

/// A comment and its replies, flattened to two levels for the UI.
class CommentThread {
  const CommentThread({required this.root, this.replies = const []});

  final PostComment root;
  final List<PostComment> replies;
}

/// Groups a flat comment list into root threads (oldest first).
List<CommentThread> buildCommentThreads(List<PostComment> comments) {
  final byId = {for (final c in comments) c.id: c};
  String rootOf(PostComment c) {
    var current = c;
    var guard = 0;
    while (current.parentId != null &&
        byId.containsKey(current.parentId) &&
        guard++ < 50) {
      current = byId[current.parentId]!;
    }
    return current.id;
  }

  final sorted = [...comments]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  final roots = <String, List<PostComment>>{};
  final order = <String>[];
  for (final c in sorted) {
    if (c.parentId == null || !byId.containsKey(c.parentId)) {
      order.add(c.id);
      roots.putIfAbsent(c.id, () => []);
    }
  }
  for (final c in sorted) {
    if (c.parentId != null && byId.containsKey(c.parentId)) {
      roots.putIfAbsent(rootOf(c), () => []).add(c);
    }
  }
  return [
    for (final id in order)
      CommentThread(root: byId[id]!, replies: roots[id] ?? const []),
  ];
}

class SuggestedCreator {
  const SuggestedCreator({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.niche,
    this.followerCount = 0,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final String? niche;
  final int followerCount;
  final bool isFollowing;
}

class TrendingDestination {
  const TrendingDestination({
    required this.id,
    required this.name,
    this.imageUrl,
    this.shareCount = 0,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final int shareCount;
}

class DestinationWeather {
  const DestinationWeather({
    required this.cityName,
    required this.temperature,
    required this.condition,
    this.humidity,
    this.tempRange,
  });

  final String cityName;
  final num temperature;
  final String condition;
  final int? humidity;
  final String? tempRange;
}

/// What a trip share has published.
class SharedItinerary {
  const SharedItinerary({this.days, this.sourceTripId});

  /// Null when the post only has a summary.
  final List<SharedTripDay>? days;

  /// The trip behind the post. The server tells only the author.
  final String? sourceTripId;
}

/// One day of a published itinerary. Private details never reach this.
class SharedTripDay {
  const SharedTripDay({required this.number, this.date, this.stops = const []});

  final int number;
  final DateTime? date;
  final List<SharedTripStop> stops;
}

class SharedTripStop {
  const SharedTripStop({
    required this.title,
    required this.type,
    this.startTime,
    this.endTime,
    this.placeName,
  });

  final String title;
  final ItineraryItemType type;

  /// `HH:mm`, or null when the author's times are hidden.
  final String? startTime;
  final String? endTime;
  final String? placeName;
}

class TripSharePreview {
  const TripSharePreview({
    required this.name,
    required this.destinationName,
    required this.dayCount,
    required this.itemCount,
    required this.fingerprint,
    this.warnings = const [],
    this.days = const [],
  });

  final List<SharedTripDay> days;
  final String name;
  final String destinationName;
  final int dayCount;
  final int itemCount;
  final String fingerprint;
  final List<String> warnings;
}

enum PostVisibility {
  publicPost('PUBLIC'),
  unlisted('UNLISTED'),
  private('PRIVATE');

  const PostVisibility(this.apiValue);
  final String apiValue;
}

class ImportedTrip {
  const ImportedTrip({required this.tripId, required this.name});

  final String tripId;
  final String name;
}

abstract interface class CommunityRepository {
  Future<PostsPage> feed({
    FeedFilter filter = FeedFilter.all,
    int page = 0,
    int size = 10,
    String? userId,
  });

  Future<SocialPost> post(String postId);

  /// Uploads [images] then creates the post. [idempotencyKey] makes retries safe.
  Future<SocialPost> createPost(
    String content,
    List<File> images,
    String idempotencyKey,
  );

  Future<void> deletePost(String postId);

  Future<SocialPost> updatePost(String postId, String content);

  /// Returns the new liked state and count.
  Future<({bool liked, int count})> setLike(
    String postId, {
    required bool like,
  });

  Future<void> setSaved(String postId, {required bool saved});

  Future<List<PostComment>> comments(String postId);

  Future<PostComment> addComment(
    String postId,
    String content, {
    String? parentId,
  });

  Future<({bool liked, int count})> setCommentLike(
    String postId,
    String commentId, {
    required bool like,
  });

  Future<PostsPage> savedTripShares({String? cursor});

  Future<List<SuggestedCreator>> suggestedCreators();

  Future<bool> setFollow(String userId, {required bool follow});

  Future<List<TrendingDestination>> trendingDestinations();

  Future<DestinationWeather?> weather(String cityId);

  Future<TripSharePreview> previewTripShare(String tripId);

  Future<SharedItinerary> sharedItinerary(String postId);

  /// Replaces the published itinerary with the previewed one. Author only.
  Future<void> republishItinerary(
    String postId,
    String fingerprint,
    String idempotencyKey,
  );

  Future<SocialPost> shareTrip({
    required String tripId,
    required String caption,
    required PostVisibility visibility,
    required String fingerprint,
    required String idempotencyKey,
  });

  Future<ImportedTrip> importTrip({
    required String postId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required String idempotencyKey,
  });

  Future<void> reportPost(String postId, String reason, {String? details});

  Future<void> reportComment(String postId, String commentId, String reason);

  Future<void> updateVisibility(String postId, PostVisibility visibility);
}
