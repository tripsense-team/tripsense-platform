package fu.tripsense.socialservice.dto.response;

import java.util.Map;

public record PlaceReviewSummaryResponse(
    double averageRating, long reviewCount, Map<Integer, Long> ratingCounts) {}
