package fu.tripsense.socialservice.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

public record PlaceReviewMediaRequest(
    @NotBlank @Size(max = 300) String publicId,
    @NotBlank @Size(max = 1024) String secureUrl,
    @Positive Integer width,
    @Positive Integer height) {}

