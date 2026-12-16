package fu.tripsense.socialservice.dto.response;

import java.util.UUID;

public record PlaceReviewHelpfulResponse(
    UUID reviewId, int helpfulCount, boolean markedHelpfulByCurrentUser) {}

