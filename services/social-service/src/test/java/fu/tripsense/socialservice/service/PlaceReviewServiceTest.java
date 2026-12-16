package fu.tripsense.socialservice.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.fasterxml.jackson.databind.ObjectMapper;
import fu.tripsense.socialservice.client.PlaceClient;
import fu.tripsense.socialservice.client.UserPublicProfileClient;
import fu.tripsense.socialservice.dto.request.PlaceReviewMediaRequest;
import fu.tripsense.socialservice.dto.request.PlaceReviewRequest;
import fu.tripsense.socialservice.entity.PlaceReview;
import fu.tripsense.socialservice.entity.SocialReaction;
import fu.tripsense.socialservice.exception.SocialException;
import fu.tripsense.socialservice.repository.PlaceReviewMediaRepository;
import fu.tripsense.socialservice.repository.PlaceReviewRepository;
import fu.tripsense.socialservice.repository.SocialReactionRepository;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;

class PlaceReviewServiceTest {
  @Mock private PlaceReviewRepository reviews;
  @Mock private PlaceReviewMediaRepository mediaRepository;
  @Mock private SocialReactionRepository socialReactions;
  @Mock private UserPublicProfileClient profiles;
  @Mock private PlaceClient places;

  private PlaceReviewService service;

  @BeforeEach
  void setUp() {
    MockitoAnnotations.openMocks(this);
    service =
        new PlaceReviewService(
            reviews, mediaRepository, socialReactions, profiles, places, new ObjectMapper());
    ReflectionTestUtils.setField(service, "writesEnabled", true);
    ReflectionTestUtils.setField(service, "cloudName", "demo-cloud");
    ReflectionTestUtils.setField(service, "folderPrefix", "tripsense/social");
  }

  @Test
  void returnsCurrentUsersReviewAndBreakdownWithoutCallingPlaceClientOnRead() {
    UUID currentUserId = UUID.randomUUID();
    PlaceReview pageReview = review(UUID.randomUUID(), UUID.randomUUID(), "place-1", 5);
    PlaceReview ownReview = review(UUID.randomUUID(), currentUserId, "place-1", 4);
    when(reviews.findByPlaceRefAndStatusAndDeletedAtIsNull(
            eq("place-1"), eq("PUBLISHED"), any(Pageable.class)))
        .thenReturn(new PageImpl<>(List.of(pageReview)));
    when(reviews.findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(currentUserId, "place-1"))
        .thenReturn(Optional.of(ownReview));
    when(reviews.summarize("place-1")).thenReturn(List.<Object[]>of(new Object[] {2L, 4.5d}));
    when(reviews.countByRating("place-1"))
        .thenReturn(List.of(new Object[] {(short) 5, 1L}, new Object[] {(short) 4, 1L}));
    when(profiles.fetchPublicProfiles(anyList())).thenReturn(Map.of());
    when(mediaRepository.findByReviewIdInOrderBySortOrderAsc(anyList())).thenReturn(List.of());
    when(socialReactions.findByUserIdAndTargetTypeAndTargetIdIn(
            eq(currentUserId), eq("PLACE_REVIEW"), anyList()))
        .thenReturn(
            List.of(
                SocialReaction.builder()
                    .id(UUID.randomUUID())
                    .targetType("PLACE_REVIEW")
                    .targetId(pageReview.getId())
                    .userId(currentUserId)
                    .reactionType("HELPFUL")
                    .createdAt(Instant.now())
                    .build()));

    var response = service.list("place-1", currentUserId, 0, 10, null, "HELPFUL");

    verifyNoInteractions(places);
    assertThat(response.items()).extracting(item -> item.id()).containsExactly(pageReview.getId());
    assertThat(response.items().getFirst().markedHelpfulByCurrentUser()).isTrue();
    assertThat(response.currentUserReview()).isNotNull();
    assertThat(response.currentUserReview().id()).isEqualTo(ownReview.getId());
    assertThat(response.currentUserReview().ownedByCurrentUser()).isTrue();
    assertThat(response.summary().ratingCounts())
        .containsEntry(5, 1L)
        .containsEntry(4, 1L)
        .containsEntry(1, 0L);
  }

  @Test
  void filtersByRatingWhenRequested() {
    PlaceReview fiveStar = review(UUID.randomUUID(), UUID.randomUUID(), "place-1", 5);
    when(reviews.findByPlaceRefAndStatusAndRatingAndDeletedAtIsNull(
            eq("place-1"), eq("PUBLISHED"), eq((short) 5), any(Pageable.class)))
        .thenReturn(new PageImpl<>(List.of(fiveStar)));
    when(reviews.summarize("place-1")).thenReturn(List.<Object[]>of(new Object[] {1L, 5.0d}));
    when(reviews.countByRating("place-1"))
        .thenReturn(List.<Object[]>of(new Object[] {(short) 5, 1L}));
    when(profiles.fetchPublicProfiles(anyList())).thenReturn(Map.of());
    when(mediaRepository.findByReviewIdInOrderBySortOrderAsc(anyList())).thenReturn(List.of());

    var response = service.list("place-1", null, 0, 10, 5, "HIGHEST");

    assertThat(response.items()).hasSize(1);
    assertThat(response.items().getFirst().rating()).isEqualTo(5);
  }

  @Test
  void createsReviewWithCompanionHighlightsAndCloudinaryMedia() {
    UUID authorId = UUID.randomUUID();
    String publicId = "tripsense/social/" + authorId + "/pic1";
    String secureUrl = "https://res.cloudinary.com/demo-cloud/image/upload/v1/" + publicId + ".jpg";
    when(reviews.findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(authorId, "place-1"))
        .thenReturn(Optional.empty());
    when(reviews.saveAndFlush(any(PlaceReview.class)))
        .thenAnswer(invocation -> invocation.getArgument(0));
    when(mediaRepository.saveAll(anyList())).thenAnswer(invocation -> invocation.getArgument(0));
    when(profiles.fetchPublicProfiles(anyList())).thenReturn(Map.of());

    var created =
        service.create(
            authorId,
            "place-1",
            new PlaceReviewRequest(
                5,
                "Tuyệt vời, không gian sạch sẽ và nhân viên rất thân thiện.",
                "couple",
                List.of("clean", "scenic"),
                List.of(new PlaceReviewMediaRequest(publicId, secureUrl, 1200, 900)),
                null));

    verify(places).requireCanonical("place-1");
    assertThat(created.companionType()).isEqualTo("COUPLE");
    assertThat(created.highlights()).containsExactly("CLEAN", "SCENIC");
    assertThat(created.media())
        .hasSize(1)
        .first()
        .extracting(m -> m.secureUrl())
        .isEqualTo(secureUrl);
  }

  @Test
  void rejectsUntrustedExternalPhotoUrlOnCreate() {
    UUID authorId = UUID.randomUUID();
    when(reviews.findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(authorId, "place-1"))
        .thenReturn(Optional.empty());

    assertThatThrownBy(
            () ->
                service.create(
                    authorId,
                    "place-1",
                    new PlaceReviewRequest(
                        5,
                        "Nội dung đủ dài để kiểm tra xác thực ảnh đính kèm.",
                        null,
                        null,
                        List.of(
                            new PlaceReviewMediaRequest(
                                "tripsense/social/" + authorId + "/pic1",
                                "https://evil.example.com/payload.jpg",
                                800,
                                600)),
                        null)))
        .isInstanceOf(SocialException.class)
        .extracting(ex -> ((SocialException) ex).code())
        .isEqualTo("INVALID_REVIEW_MEDIA");
  }

  @Test
  void marksAndUnmarksHelpfulWhileForbiddingSelfVote() {
    UUID authorId = UUID.randomUUID();
    UUID viewerId = UUID.randomUUID();
    UUID reviewId = UUID.randomUUID();
    PlaceReview existing = review(reviewId, authorId, "place-1", 5);
    when(reviews.lockById(reviewId)).thenReturn(Optional.of(existing));

    assertThatThrownBy(() -> service.setHelpful(authorId, reviewId, true))
        .isInstanceOf(SocialException.class)
        .satisfies(
            ex -> {
              SocialException se = (SocialException) ex;
              assertThat(se.status()).isEqualTo(HttpStatus.UNPROCESSABLE_ENTITY);
              assertThat(se.code()).isEqualTo("SELF_VOTE_NOT_ALLOWED");
            });

    when(socialReactions.existsByUserIdAndTargetTypeAndTargetId(viewerId, "PLACE_REVIEW", reviewId))
        .thenReturn(false);
    var marked = service.setHelpful(viewerId, reviewId, true);
    assertThat(marked.helpfulCount()).isEqualTo(1);
    assertThat(marked.markedHelpfulByCurrentUser()).isTrue();
    verify(socialReactions).save(any(SocialReaction.class));

    when(socialReactions.existsByUserIdAndTargetTypeAndTargetId(viewerId, "PLACE_REVIEW", reviewId))
        .thenReturn(true);
    var unmarked = service.setHelpful(viewerId, reviewId, false);
    assertThat(unmarked.helpfulCount()).isEqualTo(0);
    assertThat(unmarked.markedHelpfulByCurrentUser()).isFalse();
    verify(socialReactions)
        .deleteByUserIdAndTargetTypeAndTargetId(viewerId, "PLACE_REVIEW", reviewId);
  }

  @Test
  void updatesReviewAndReplacesMediaWithOptimisticVersion() {
    UUID authorId = UUID.randomUUID();
    UUID reviewId = UUID.randomUUID();
    PlaceReview existing = review(reviewId, authorId, "place-1", 4);
    existing.setVersion(2L);
    String publicId = "tripsense/social/" + authorId + "/updated";
    String secureUrl = "https://res.cloudinary.com/demo-cloud/image/upload/v2/" + publicId + ".png";
    when(reviews.lockById(reviewId)).thenReturn(Optional.of(existing));
    when(reviews.saveAndFlush(any(PlaceReview.class)))
        .thenAnswer(invocation -> invocation.getArgument(0));
    when(mediaRepository.saveAll(anyList())).thenAnswer(invocation -> invocation.getArgument(0));
    when(profiles.fetchPublicProfiles(anyList())).thenReturn(Map.of());

    var updated =
        service.update(
            authorId,
            reviewId,
            new PlaceReviewRequest(
                5,
                "Cập nhật trải nghiệm thực tế sau khi quay lại lần thứ hai.",
                "FAMILY",
                List.of("FAMILY_FRIENDLY", "GOOD_FOOD"),
                List.of(new PlaceReviewMediaRequest(publicId, secureUrl, 1000, 800)),
                2L));

    verify(mediaRepository).deleteByReviewId(reviewId);
    assertThat(updated.rating()).isEqualTo(5);
    assertThat(updated.companionType()).isEqualTo("FAMILY");
    assertThat(updated.highlights()).containsExactly("FAMILY_FRIENDLY", "GOOD_FOOD");
    assertThat(updated.media()).extracting(m -> m.secureUrl()).containsExactly(secureUrl);
  }

  private PlaceReview review(UUID id, UUID authorId, String placeRef, int rating) {
    Instant now = Instant.parse("2026-09-30T12:00:00Z");
    return PlaceReview.builder()
        .id(id)
        .authorUserId(authorId)
        .placeRef(placeRef)
        .rating((short) rating)
        .content("A sufficiently detailed review")
        .companionType(null)
        .highlightsJson("[]")
        .helpfulCount(0)
        .status("PUBLISHED")
        .version(0L)
        .createdAt(now)
        .updatedAt(now)
        .build();
  }
}
