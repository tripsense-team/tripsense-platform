class CommunityReview {
  const CommunityReview({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.content,
    required this.createdAt,
    this.authorId = '',
    this.authorAvatarUrl,
    this.version = 0,
    this.isMine = false,
    this.companionType,
    this.highlights = const [],
    this.photoUrls = const [],
    this.helpfulCount = 0,
    this.markedHelpful = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final int rating;
  final String content;
  final DateTime createdAt;
  final int version;
  final bool isMine;
  final String? companionType;
  final List<String> highlights;
  final List<String> photoUrls;
  final int helpfulCount;
  final bool markedHelpful;
}

class ReviewsPage {
  const ReviewsPage({
    required this.items,
    required this.averageRating,
    required this.reviewCount,
    this.mine,
    this.hasMore = false,
  });

  final List<CommunityReview> items;
  final double averageRating;
  final int reviewCount;
  final CommunityReview? mine;
  final bool hasMore;
}

abstract interface class ReviewsRepository {
  Future<ReviewsPage> list(String placeRef, {int size = 10});

  Future<void> create(
    String placeRef,
    int rating,
    String content, {
    String? companionType,
    List<String> highlights,
  });

  Future<void> setHelpful(String reviewId, bool helpful);

  Future<void> update(
    CommunityReview review,
    int rating,
    String content, {
    String? companionType,
    List<String> highlights,
  });

  Future<void> delete(String reviewId);
}
