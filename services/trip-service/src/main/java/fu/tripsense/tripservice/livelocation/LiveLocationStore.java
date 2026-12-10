package fu.tripsense.tripservice.livelocation;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * Short-lived storage for group live location. Nothing here is persisted for longer than the TTLs
 * the caller passes in, and no history is kept.
 */
public interface LiveLocationStore {

  /** One user's sharing session. [memberKey] ties it to the membership that created it. */
  record Session(Instant expiresAt, String memberKey) {}

  record Position(
      double lat,
      double lng,
      Double accuracyM,
      Double speedMps,
      Double headingDeg,
      Instant updatedAt) {}

  record Meetup(
      UUID id,
      double lat,
      double lng,
      String label,
      String travelMode,
      UUID setByUserId,
      Instant setAt) {}

  /** Road distance and time for one member, as last computed; null values mean not routed. */
  record EtaMember(UUID userId, Double distanceM, Double durationS) {}

  /** Last route computation for the trip's meetup. */
  record Eta(UUID meetupId, String mode, Instant computedAt, List<EtaMember> members) {}

  void putSession(UUID tripId, UUID userId, Session session, Duration ttl);

  Optional<Session> session(UUID tripId, UUID userId);

  void deleteSession(UUID tripId, UUID userId);

  void putPosition(UUID tripId, UUID userId, Position position, Duration ttl);

  Optional<Position> position(UUID tripId, UUID userId);

  void deletePosition(UUID tripId, UUID userId);

  /** Adds the user to the trip's sharing set and refreshes the set's own expiry. */
  void addSharing(UUID tripId, UUID userId, Duration setTtl);

  void removeSharing(UUID tripId, UUID userId);

  Set<UUID> sharing(UUID tripId);

  void putMeetup(UUID tripId, Meetup meetup, Duration ttl);

  Optional<Meetup> meetup(UUID tripId);

  void deleteMeetup(UUID tripId);

  /** Keeps one member's answer for one flag; a new flag starts with no answers. */
  void putMeetupAnswer(UUID tripId, UUID meetupId, UUID userId, boolean going, Duration ttl);

  Map<UUID, Boolean> meetupAnswers(UUID tripId, UUID meetupId);

  void putEta(UUID tripId, Eta eta, Duration ttl);

  Optional<Eta> eta(UUID tripId);

  /** True for the one caller allowed to refresh the route data within [window]. */
  boolean tryAcquireEtaRefresh(UUID tripId, Duration window);

  /** True if this ping may proceed; false while the previous one is still inside [window]. */
  boolean tryAcquirePing(UUID tripId, UUID userId, Duration window);
}
