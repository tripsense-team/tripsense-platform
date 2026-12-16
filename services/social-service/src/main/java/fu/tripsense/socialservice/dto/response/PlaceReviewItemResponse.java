package fu.tripsense.socialservice.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record PlaceReviewItemResponse(
    UUID id,
    PlaceReviewAuthorResponse author,
    int rating,
    String content,
    String companionType,
    List<String> highlights,
    List<PlaceReviewMediaResponse> media,
    int helpfulCount,
    boolean markedHelpfulByCurrentUser,
    Instant createdAt,
    Instant updatedAt,
    long version,
    boolean ownedByCurrentUser) {}
