package fu.tripsense.socialservice.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;

public record PlaceReviewRequest(
    @NotNull @Min(1) @Max(5) Integer rating,
    @NotBlank @Size(min = 10, max = 2000) String content,
    @Size(max = 16) String companionType,
    @Size(max = 5) List<@NotBlank @Size(max = 32) String> highlights,
    @Size(max = 4) List<@Valid PlaceReviewMediaRequest> media,
    Long version) {}
