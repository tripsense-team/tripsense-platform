package fu.tripsense.tripservice.partner.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import java.util.UUID;

public record UpdateBookingTripLinkRequest(
    UUID tripId,
    @NotBlank @Pattern(regexp = "LINK|UNLINK") String mode
) {}
