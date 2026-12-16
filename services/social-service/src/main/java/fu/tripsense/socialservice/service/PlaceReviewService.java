package fu.tripsense.socialservice.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import fu.tripsense.socialservice.client.PlaceClient;
import fu.tripsense.socialservice.client.PublicProfileClientResponse;
import fu.tripsense.socialservice.client.UserPublicProfileClient;
import fu.tripsense.socialservice.dto.request.PlaceReviewMediaRequest;
import fu.tripsense.socialservice.dto.request.PlaceReviewRequest;
import fu.tripsense.socialservice.dto.response.*;
import fu.tripsense.socialservice.entity.PlaceReview;
import fu.tripsense.socialservice.entity.PlaceReviewMedia;
import fu.tripsense.socialservice.entity.ReviewCompanionType;
import fu.tripsense.socialservice.entity.ReviewHighlight;
import fu.tripsense.socialservice.entity.SocialReaction;
import fu.tripsense.socialservice.exception.SocialException;
import fu.tripsense.socialservice.repository.PlaceReviewMediaRepository;
import fu.tripsense.socialservice.repository.PlaceReviewRepository;
import fu.tripsense.socialservice.repository.SocialReactionRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.orm.ObjectOptimisticLockingFailureException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class PlaceReviewService {
  private static final String PUBLISHED = "PUBLISHED";
  private static final String REMOVED = "REMOVED";
  private static final String REACTION_TARGET_TYPE = "PLACE_REVIEW";
  private static final String REACTION_TYPE_HELPFUL = "HELPFUL";
  private static final int MAX_HIGHLIGHTS = 5;
  private static final int MAX_MEDIA = 4;

  private static final TypeReference<List<String>> STRING_LIST_TYPE = new TypeReference<>() {};

  private final PlaceReviewRepository reviews;
  private final PlaceReviewMediaRepository mediaRepository;
  private final SocialReactionRepository socialReactions;
  private final UserPublicProfileClient profiles;
  private final PlaceClient places;
  private final ObjectMapper objectMapper;

  @Value("${community-reviews.write-enabled:true}")
  private boolean writesEnabled;

  @Value("${cloudinary.cloud-name:}")
  private String cloudName;

  @Value("${cloudinary.folder-prefix:tripsense/social}")
  private String folderPrefix;

  @Transactional(readOnly = true)
  public PlaceReviewsResponse list(String placeRef, UUID currentUserId, int page, int size) {
    return list(placeRef, currentUserId, page, size, null, "RECENT");
  }

  @Transactional(readOnly = true)
  public PlaceReviewsResponse list(
      String placeRef, UUID currentUserId, int page, int size, Integer ratingFilter, String sort) {
    if (page < 0 || size < 1 || size > 50) {
      throw new SocialException(HttpStatus.BAD_REQUEST, "INVALID_PAGE", "Invalid pagination");
    }
    validatePlaceRefSyntax(placeRef);
    if (ratingFilter != null && (ratingFilter < 1 || ratingFilter > 5)) {
      throw new SocialException(
          HttpStatus.BAD_REQUEST, "INVALID_RATING_FILTER", "Rating filter must be between 1 and 5");
    }

    Pageable pageable = PageRequest.of(page, size, resolveSort(sort));
    Page<PlaceReview> result =
        ratingFilter != null
            ? reviews.findByPlaceRefAndStatusAndRatingAndDeletedAtIsNull(
                placeRef, PUBLISHED, ratingFilter.shortValue(), pageable)
            : reviews.findByPlaceRefAndStatusAndDeletedAtIsNull(placeRef, PUBLISHED, pageable);

    PlaceReview currentUserReview =
        currentUserId == null
            ? null
            : reviews
                .findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(currentUserId, placeRef)
                .filter(review -> PUBLISHED.equals(review.getStatus()))
                .orElse(null);

    List<PlaceReview> allHydratedReviews =
        Stream.concat(
                result.getContent().stream(),
                currentUserReview == null ? Stream.empty() : Stream.of(currentUserReview))
            .toList();

    List<UUID> authorIds =
        allHydratedReviews.stream().map(PlaceReview::getAuthorUserId).distinct().toList();
    Map<UUID, PublicProfileClientResponse> profileMap = profiles.fetchPublicProfiles(authorIds);

    List<UUID> reviewIds = allHydratedReviews.stream().map(PlaceReview::getId).distinct().toList();
    Map<UUID, List<PlaceReviewMedia>> mediaMap = fetchMediaByReviewIds(reviewIds);
    Set<UUID> helpfulIds = fetchHelpfulIds(currentUserId, reviewIds);

    List<Object[]> aggregateRows = reviews.summarize(placeRef);
    Object[] rawAggregate =
        aggregateRows == null || aggregateRows.isEmpty() ? null : aggregateRows.getFirst();
    Object[] aggregate =
        rawAggregate != null
                && rawAggregate.length == 1
                && rawAggregate[0] instanceof Object[] nested
            ? nested
            : rawAggregate;
    long count =
        aggregate == null || aggregate.length < 1 || aggregate[0] == null
            ? 0L
            : ((Number) aggregate[0]).longValue();
    double average =
        aggregate == null || aggregate.length < 2 || aggregate[1] == null
            ? 0.0
            : BigDecimal.valueOf(((Number) aggregate[1]).doubleValue())
                .setScale(1, RoundingMode.HALF_UP)
                .doubleValue();

    Map<Integer, Long> ratingCounts = buildRatingCounts(placeRef);

    return new PlaceReviewsResponse(
        placeRef,
        new PlaceReviewSummaryResponse(average, count, ratingCounts),
        page,
        size,
        result.getTotalElements(),
        result.getTotalPages(),
        result.getContent().stream()
            .map(
                review ->
                    toResponse(
                        review,
                        profileMap.get(review.getAuthorUserId()),
                        mediaMap.getOrDefault(review.getId(), List.of()),
                        helpfulIds.contains(review.getId()),
                        currentUserId))
            .toList(),
        currentUserReview == null
            ? null
            : toResponse(
                currentUserReview,
                profileMap.get(currentUserReview.getAuthorUserId()),
                mediaMap.getOrDefault(currentUserReview.getId(), List.of()),
                helpfulIds.contains(currentUserReview.getId()),
                currentUserId));
  }

  @Transactional
  public PlaceReviewItemResponse create(
      UUID authorId, String placeRef, PlaceReviewRequest request) {
    requireWritesEnabled();
    places.requireCanonical(placeRef);
    if (reviews.findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(authorId, placeRef).isPresent()) {
      throw new SocialException(
          HttpStatus.CONFLICT, "REVIEW_ALREADY_EXISTS", "You already reviewed this place");
    }

    String companionType = normalizeCompanionType(request.companionType());
    String highlightsJson = serializeHighlights(request.highlights());
    List<PlaceReviewMediaRequest> validatedMedia = validateMedia(authorId, request.media());

    Instant now = Instant.now();
    PlaceReview review =
        PlaceReview.builder()
            .id(UUID.randomUUID())
            .placeRef(placeRef)
            .authorUserId(authorId)
            .rating(request.rating().shortValue())
            .content(normalizeContent(request.content()))
            .companionType(companionType)
            .highlightsJson(highlightsJson)
            .helpfulCount(0)
            .status(PUBLISHED)
            .createdAt(now)
            .updatedAt(now)
            .build();
    try {
      PlaceReview saved = reviews.saveAndFlush(review);
      List<PlaceReviewMedia> savedMedia = saveReviewMedia(saved.getId(), validatedMedia, now);
      return toResponse(saved, fetchSingleProfile(authorId), savedMedia, false, authorId);
    } catch (DataIntegrityViolationException exception) {
      throw new SocialException(
          HttpStatus.CONFLICT, "REVIEW_ALREADY_EXISTS", "You already reviewed this place");
    }
  }

  @Transactional
  public PlaceReviewItemResponse update(UUID authorId, UUID reviewId, PlaceReviewRequest request) {
    requireWritesEnabled();
    PlaceReview review = requireOwned(authorId, reviewId);
    if (request.version() == null || !Objects.equals(request.version(), review.getVersion())) {
      throw new SocialException(
          HttpStatus.CONFLICT, "REVIEW_STALE", "Review changed; refresh and try again");
    }

    String companionType = normalizeCompanionType(request.companionType());
    String highlightsJson = serializeHighlights(request.highlights());
    List<PlaceReviewMediaRequest> validatedMedia = validateMedia(authorId, request.media());

    Instant now = Instant.now();
    review.setRating(request.rating().shortValue());
    review.setContent(normalizeContent(request.content()));
    review.setCompanionType(companionType);
    review.setHighlightsJson(highlightsJson);
    review.setUpdatedAt(now);

    try {
      PlaceReview saved = reviews.saveAndFlush(review);
      List<PlaceReviewMedia> savedMedia;
      if (request.media() != null) {
        mediaRepository.deleteByReviewId(saved.getId());
        mediaRepository.flush();
        savedMedia = saveReviewMedia(saved.getId(), validatedMedia, now);
      } else {
        savedMedia = mediaRepository.findByReviewIdInOrderBySortOrderAsc(List.of(saved.getId()));
      }
      boolean markedHelpful =
          socialReactions != null
              && socialReactions.existsByUserIdAndTargetTypeAndTargetId(
                  authorId, REACTION_TARGET_TYPE, saved.getId());
      return toResponse(saved, fetchSingleProfile(authorId), savedMedia, markedHelpful, authorId);
    } catch (ObjectOptimisticLockingFailureException exception) {
      throw new SocialException(
          HttpStatus.CONFLICT, "REVIEW_STALE", "Review changed; refresh and try again");
    }
  }

  @Transactional
  public void delete(UUID authorId, UUID reviewId) {
    requireWritesEnabled();
    PlaceReview review = requireOwned(authorId, reviewId);
    review.setStatus(REMOVED);
    review.setDeletedAt(Instant.now());
    review.setUpdatedAt(Instant.now());
    reviews.save(review);
  }

  @Transactional
  public PlaceReviewHelpfulResponse setHelpful(UUID actorId, UUID reviewId, boolean helpful) {
    PlaceReview review =
        reviews
            .lockById(reviewId)
            .filter(value -> value.getDeletedAt() == null && PUBLISHED.equals(value.getStatus()))
            .orElseThrow(
                () ->
                    new SocialException(
                        HttpStatus.NOT_FOUND, "REVIEW_NOT_FOUND", "Review not found"));

    if (actorId.equals(review.getAuthorUserId())) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY,
          "SELF_VOTE_NOT_ALLOWED",
          "You cannot mark your own review as helpful");
    }

    boolean exists =
        socialReactions.existsByUserIdAndTargetTypeAndTargetId(
            actorId, REACTION_TARGET_TYPE, reviewId);
    if (helpful && !exists) {
      socialReactions.save(
          SocialReaction.builder()
              .id(UUID.randomUUID())
              .targetType(REACTION_TARGET_TYPE)
              .targetId(reviewId)
              .userId(actorId)
              .reactionType(REACTION_TYPE_HELPFUL)
              .createdAt(Instant.now())
              .build());
      review.setHelpfulCount(review.getHelpfulCount() + 1);
      reviews.save(review);
    } else if (!helpful && exists) {
      socialReactions.deleteByUserIdAndTargetTypeAndTargetId(
          actorId, REACTION_TARGET_TYPE, reviewId);
      review.setHelpfulCount(Math.max(0, review.getHelpfulCount() - 1));
      reviews.save(review);
    }

    return new PlaceReviewHelpfulResponse(reviewId, review.getHelpfulCount(), helpful);
  }

  private PlaceReview requireOwned(UUID authorId, UUID reviewId) {
    PlaceReview review =
        reviews
            .lockById(reviewId)
            .filter(value -> value.getDeletedAt() == null && PUBLISHED.equals(value.getStatus()))
            .orElseThrow(
                () ->
                    new SocialException(
                        HttpStatus.NOT_FOUND, "REVIEW_NOT_FOUND", "Review not found"));
    if (!authorId.equals(review.getAuthorUserId())) {
      throw new SocialException(HttpStatus.NOT_FOUND, "REVIEW_NOT_FOUND", "Review not found");
    }
    return review;
  }

  private void requireWritesEnabled() {
    if (!writesEnabled) {
      throw new SocialException(
          HttpStatus.SERVICE_UNAVAILABLE,
          "REVIEW_WRITES_DISABLED",
          "Community review writing is temporarily unavailable");
    }
  }

  private void validatePlaceRefSyntax(String placeRef) {
    if (placeRef == null || !placeRef.matches("[A-Za-z0-9._:-]{1,200}")) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY, "PLACE_NOT_CANONICAL", "Place could not be resolved");
    }
  }

  private Sort resolveSort(String sort) {
    if (sort == null || sort.isBlank() || "RECENT".equalsIgnoreCase(sort)) {
      return Sort.by(Sort.Order.desc("createdAt"));
    }
    return switch (sort.trim().toUpperCase(Locale.ROOT)) {
      case "HIGHEST" -> Sort.by(Sort.Order.desc("rating"), Sort.Order.desc("createdAt"));
      case "LOWEST" -> Sort.by(Sort.Order.asc("rating"), Sort.Order.desc("createdAt"));
      case "HELPFUL" -> Sort.by(Sort.Order.desc("helpfulCount"), Sort.Order.desc("createdAt"));
      default ->
          throw new SocialException(
              HttpStatus.BAD_REQUEST, "INVALID_SORT", "Unsupported review sort option");
    };
  }

  private Map<Integer, Long> buildRatingCounts(String placeRef) {
    Map<Integer, Long> counts = new LinkedHashMap<>();
    for (int star = 5; star >= 1; star--) {
      counts.put(star, 0L);
    }
    List<Object[]> rows = reviews.countByRating(placeRef);
    if (rows != null) {
      for (Object[] row : rows) {
        if (row != null
            && row.length >= 2
            && row[0] instanceof Number star
            && row[1] instanceof Number cnt) {
          int starInt = star.intValue();
          if (starInt >= 1 && starInt <= 5) {
            counts.put(starInt, cnt.longValue());
          }
        }
      }
    }
    return counts;
  }

  private Map<UUID, List<PlaceReviewMedia>> fetchMediaByReviewIds(List<UUID> reviewIds) {
    if (reviewIds.isEmpty() || mediaRepository == null) {
      return Map.of();
    }
    return mediaRepository.findByReviewIdInOrderBySortOrderAsc(reviewIds).stream()
        .collect(Collectors.groupingBy(PlaceReviewMedia::getReviewId));
  }

  private Set<UUID> fetchHelpfulIds(UUID currentUserId, List<UUID> reviewIds) {
    if (currentUserId == null || reviewIds.isEmpty() || socialReactions == null) {
      return Set.of();
    }
    return socialReactions
        .findByUserIdAndTargetTypeAndTargetIdIn(currentUserId, REACTION_TARGET_TYPE, reviewIds)
        .stream()
        .map(SocialReaction::getTargetId)
        .collect(Collectors.toSet());
  }

  private PublicProfileClientResponse fetchSingleProfile(UUID userId) {
    return profiles.fetchPublicProfiles(List.of(userId)).get(userId);
  }

  private String normalizeContent(String value) {
    String content = value == null ? "" : value.trim().replace("\r\n", "\n");
    if (content.length() < 10 || content.length() > 2000 || containsControlCharacters(content)) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY, "INVALID_REVIEW", "Review content is invalid");
    }
    return content;
  }

  private boolean containsControlCharacters(String content) {
    for (int i = 0; i < content.length(); i++) {
      char ch = content.charAt(i);
      if (ch < 0x20 && ch != '\n') {
        return true;
      }
    }
    return false;
  }

  private String normalizeCompanionType(String raw) {
    try {
      ReviewCompanionType parsed = ReviewCompanionType.parseOptional(raw);
      return parsed == null ? null : parsed.name();
    } catch (IllegalArgumentException exception) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY, "INVALID_COMPANION_TYPE", "Companion type is invalid");
    }
  }

  private String serializeHighlights(List<String> rawHighlights) {
    if (rawHighlights == null || rawHighlights.isEmpty()) {
      return "[]";
    }
    Set<String> normalized = new LinkedHashSet<>();
    for (String raw : rawHighlights) {
      try {
        normalized.add(ReviewHighlight.parse(raw).name());
      } catch (IllegalArgumentException exception) {
        throw new SocialException(
            HttpStatus.UNPROCESSABLE_ENTITY,
            "INVALID_REVIEW_HIGHLIGHT",
            "Review highlight tag is invalid");
      }
    }
    if (normalized.size() > MAX_HIGHLIGHTS) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY,
          "TOO_MANY_HIGHLIGHTS",
          "At most 5 highlight tags are allowed");
    }
    try {
      return objectMapper.writeValueAsString(List.copyOf(normalized));
    } catch (Exception exception) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY,
          "INVALID_REVIEW_HIGHLIGHT",
          "Unable to serialize review highlights");
    }
  }

  private List<String> deserializeHighlights(String highlightsJson) {
    if (highlightsJson == null || highlightsJson.isBlank()) {
      return List.of();
    }
    try {
      List<String> parsed = objectMapper.readValue(highlightsJson, STRING_LIST_TYPE);
      return parsed == null ? List.of() : parsed;
    } catch (Exception exception) {
      return List.of();
    }
  }

  private List<PlaceReviewMediaRequest> validateMedia(
      UUID authorId, List<PlaceReviewMediaRequest> items) {
    if (items == null || items.isEmpty()) {
      return List.of();
    }
    if (items.size() > MAX_MEDIA) {
      throw new SocialException(
          HttpStatus.UNPROCESSABLE_ENTITY,
          "TOO_MANY_REVIEW_PHOTOS",
          "At most 4 photos are allowed per review");
    }
    String expectedFolderPrefix =
        (folderPrefix == null || folderPrefix.isBlank() ? "" : folderPrefix.trim() + "/")
            + authorId
            + "/";
    for (PlaceReviewMediaRequest item : items) {
      if (item == null || item.publicId() == null || item.secureUrl() == null) {
        throw invalidMedia();
      }
      String publicId = item.publicId().trim();
      String secureUrl = item.secureUrl().trim();
      if (publicId.isEmpty()
          || publicId.contains("..")
          || publicId.contains("\\")
          || containsControlCharacters(publicId)) {
        throw invalidMedia();
      }
      if (cloudName != null && !cloudName.isBlank() && !publicId.startsWith(expectedFolderPrefix)) {
        throw invalidMedia();
      }
      URI uri;
      try {
        uri = URI.create(secureUrl);
      } catch (IllegalArgumentException exception) {
        throw invalidMedia();
      }
      if (!"https".equalsIgnoreCase(uri.getScheme())
          || !"res.cloudinary.com".equalsIgnoreCase(uri.getHost())
          || uri.getPath() == null) {
        throw invalidMedia();
      }
      if (cloudName != null
          && !cloudName.isBlank()
          && !uri.getPath().startsWith("/" + cloudName.trim() + "/image/upload/")) {
        throw invalidMedia();
      }
      if (!uri.getPath().contains(publicId)) {
        throw invalidMedia();
      }
    }
    return items;
  }

  private SocialException invalidMedia() {
    return new SocialException(
        HttpStatus.UNPROCESSABLE_ENTITY,
        "INVALID_REVIEW_MEDIA",
        "Review photo URL or public ID is invalid");
  }

  private List<PlaceReviewMedia> saveReviewMedia(
      UUID reviewId, List<PlaceReviewMediaRequest> validatedMedia, Instant now) {
    if (validatedMedia.isEmpty()) {
      return List.of();
    }
    List<PlaceReviewMedia> entities = new ArrayList<>(validatedMedia.size());
    for (int i = 0; i < validatedMedia.size(); i++) {
      PlaceReviewMediaRequest req = validatedMedia.get(i);
      entities.add(
          PlaceReviewMedia.builder()
              .id(UUID.randomUUID())
              .reviewId(reviewId)
              .publicId(req.publicId().trim())
              .secureUrl(req.secureUrl().trim())
              .width(req.width())
              .height(req.height())
              .sortOrder((short) i)
              .createdAt(now)
              .build());
    }
    return mediaRepository.saveAll(entities);
  }

  private PlaceReviewItemResponse toResponse(
      PlaceReview review,
      PublicProfileClientResponse profile,
      List<PlaceReviewMedia> mediaList,
      boolean markedHelpfulByCurrentUser,
      UUID currentUserId) {
    String displayName =
        profile != null && profile.displayName() != null
            ? profile.displayName()
            : "TripSense traveler "
                + review.getAuthorUserId().toString().substring(0, 8).toUpperCase(Locale.ROOT);
    List<PlaceReviewMediaResponse> mediaResponses =
        mediaList == null
            ? List.of()
            : mediaList.stream()
                .map(
                    item ->
                        new PlaceReviewMediaResponse(
                            item.getId(),
                            item.getPublicId(),
                            item.getSecureUrl(),
                            item.getWidth(),
                            item.getHeight(),
                            item.getSortOrder()))
                .toList();
    return new PlaceReviewItemResponse(
        review.getId(),
        new PlaceReviewAuthorResponse(
            review.getAuthorUserId(), displayName, profile == null ? null : profile.avatarUrl()),
        review.getRating(),
        review.getContent(),
        review.getCompanionType(),
        deserializeHighlights(review.getHighlightsJson()),
        mediaResponses,
        review.getHelpfulCount(),
        markedHelpfulByCurrentUser,
        review.getCreatedAt(),
        review.getUpdatedAt(),
        review.getVersion() == null ? 0 : review.getVersion(),
        currentUserId != null && currentUserId.equals(review.getAuthorUserId()));
  }
}
