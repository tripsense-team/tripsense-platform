package fu.tripsense.socialservice.dto.response;

import java.util.UUID;

public record PlaceReviewMediaResponse(
    UUID id, String publicId, String secureUrl, Integer width, Integer height, int sortOrder) {}

