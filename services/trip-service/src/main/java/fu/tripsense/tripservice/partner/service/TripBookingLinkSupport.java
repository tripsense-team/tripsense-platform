package fu.tripsense.tripservice.partner.service;

import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.partner.dto.UpdateBookingTripLinkRequest;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Shared trip-ownership validation and business-location lookup helper across
 * hotel, restaurant, and rental bookings.
 */
@Component
@RequiredArgsConstructor
public class TripBookingLinkSupport {

  public static final String LINK_STATUS_AUTO = "AUTO";
  public static final String LINK_STATUS_LINKED = "LINKED";
  public static final String LINK_STATUS_UNLINKED = "UNLINKED";

  private final JdbcTemplate jdbcTemplate;

  public record PartnerLocationInfo(String destination, String address) {}

  public record TripLinkResolution(UUID tripId, String tripLinkStatus) {}

  public boolean canAccessTrip(UUID userId, UUID tripId) {
    if (userId == null || tripId == null) {
      return false;
    }
    Integer count = jdbcTemplate.queryForObject(
        """
        SELECT count(*)
        FROM trips t
        WHERE t.id = ?
          AND t.deleted_at IS NULL
          AND (
            t.owner_user_id = ?
            OR EXISTS (
              SELECT 1 FROM trip_members tm
              WHERE tm.trip_id = t.id AND tm.user_id = ?
            )
          )
        """,
        Integer.class,
        tripId,
        userId,
        userId);
    return count != null && count > 0;
  }

  public UUID validateTripIdForCreate(UUID userId, UUID requestedTripId) {
    if (requestedTripId == null) {
      return null;
    }
    if (!canAccessTrip(userId, requestedTripId)) {
      throw new TripServiceException("TRIP_NOT_FOUND", "Trip not found", HttpStatus.NOT_FOUND);
    }
    return requestedTripId;
  }

  public TripLinkResolution resolveTripLinkUpdate(UUID userId, UpdateBookingTripLinkRequest req) {
    if (req == null || req.mode() == null) {
      throw new TripServiceException(
          "INVALID_TRIP_LINK_REQUEST", "Trip link mode is required", HttpStatus.BAD_REQUEST);
    }
    if ("UNLINK".equalsIgnoreCase(req.mode())) {
      return new TripLinkResolution(null, LINK_STATUS_UNLINKED);
    }
    if ("LINK".equalsIgnoreCase(req.mode())) {
      if (req.tripId() == null) {
        throw new TripServiceException(
            "TRIP_ID_REQUIRED", "tripId is required when linking", HttpStatus.BAD_REQUEST);
      }
      if (!canAccessTrip(userId, req.tripId())) {
        throw new TripServiceException("TRIP_NOT_FOUND", "Trip not found", HttpStatus.NOT_FOUND);
      }
      return new TripLinkResolution(req.tripId(), LINK_STATUS_LINKED);
    }
    throw new TripServiceException(
        "INVALID_TRIP_LINK_REQUEST", "Unsupported trip link mode", HttpStatus.BAD_REQUEST);
  }

  public PartnerLocationInfo resolveBusinessLocation(UUID businessId) {
    if (businessId == null) {
      return new PartnerLocationInfo(null, null);
    }
    List<Map<String, Object>> rows = jdbcTemplate.queryForList(
        """
        SELECT
          COALESCE(
            NULLIF(btrim(a.profile_snapshot->>'destination'), ''),
            NULLIF(btrim(b.draft_profile_json->>'destination'), '')
          ) AS destination,
          COALESCE(
            NULLIF(btrim(a.profile_snapshot->>'address'), ''),
            NULLIF(btrim(b.draft_profile_json->>'address'), '')
          ) AS address
        FROM partner_business b
        LEFT JOIN partner_application a ON a.id = b.approved_revision_id
        WHERE b.id = ?
        """,
        businessId);
    if (rows.isEmpty()) {
      return new PartnerLocationInfo(null, null);
    }
    Map<String, Object> row = rows.getFirst();
    String destination = row.get("destination") instanceof String s ? s : null;
    String address = row.get("address") instanceof String s ? s : null;
    return new PartnerLocationInfo(destination, address);
  }

  public static String normalizeLinkStatus(String raw) {
    if (raw == null || raw.isBlank()) {
      return LINK_STATUS_AUTO;
    }
    return raw;
  }
}
