package fu.tripsense.tripservice.livelocation;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/** Test double that honours TTLs against a controllable clock, like Redis does. */
class InMemoryLiveLocationStore implements LiveLocationStore {

  private record Entry<T>(T value, Instant expiresAt) {}

  private final Clock clock;
  private final Map<String, Entry<Object>> values = new HashMap<>();
  private final Map<UUID, Entry<Set<UUID>>> sharing = new HashMap<>();

  InMemoryLiveLocationStore(Clock clock) {
    this.clock = clock;
  }

  private void put(String key, Object value, Duration ttl) {
    values.put(key, new Entry<>(value, clock.instant().plus(ttl)));
  }

  @SuppressWarnings("unchecked")
  private <T> Optional<T> get(String key) {
    Entry<Object> entry = values.get(key);
    if (entry == null || !entry.expiresAt().isAfter(clock.instant())) {
      values.remove(key);
      return Optional.empty();
    }
    return Optional.of((T) entry.value());
  }

  @Override
  public void putSession(UUID tripId, UUID userId, Session session, Duration ttl) {
    put("s:" + tripId + userId, session, ttl);
  }

  @Override
  public Optional<Session> session(UUID tripId, UUID userId) {
    return get("s:" + tripId + userId);
  }

  @Override
  public void deleteSession(UUID tripId, UUID userId) {
    values.remove("s:" + tripId + userId);
  }

  @Override
  public void putPosition(UUID tripId, UUID userId, Position position, Duration ttl) {
    put("p:" + tripId + userId, position, ttl);
  }

  @Override
  public Optional<Position> position(UUID tripId, UUID userId) {
    return get("p:" + tripId + userId);
  }

  @Override
  public void deletePosition(UUID tripId, UUID userId) {
    values.remove("p:" + tripId + userId);
  }

  @Override
  public void addSharing(UUID tripId, UUID userId, Duration setTtl) {
    Set<UUID> ids = current(tripId);
    ids.add(userId);
    sharing.put(tripId, new Entry<>(ids, clock.instant().plus(setTtl)));
  }

  @Override
  public void removeSharing(UUID tripId, UUID userId) {
    Set<UUID> ids = current(tripId);
    ids.remove(userId);
  }

  @Override
  public Set<UUID> sharing(UUID tripId) {
    return new HashSet<>(current(tripId));
  }

  private Set<UUID> current(UUID tripId) {
    Entry<Set<UUID>> entry = sharing.get(tripId);
    if (entry == null || !entry.expiresAt().isAfter(clock.instant())) {
      sharing.remove(tripId);
      Set<UUID> fresh = new HashSet<>();
      sharing.put(tripId, new Entry<>(fresh, clock.instant().plusSeconds(1)));
      return fresh;
    }
    return entry.value();
  }

  private final java.util.Map<UUID, java.util.Map<UUID, Boolean>> answers =
      new java.util.HashMap<>();

  @Override
  public void putMeetupAnswer(
      UUID tripId, UUID meetupId, UUID userId, boolean going, Duration ttl) {
    answers.computeIfAbsent(meetupId, id -> new java.util.HashMap<>()).put(userId, going);
  }

  @Override
  public java.util.Map<UUID, Boolean> meetupAnswers(UUID tripId, UUID meetupId) {
    return java.util.Map.copyOf(answers.getOrDefault(meetupId, java.util.Map.of()));
  }

  @Override
  public void putMeetup(UUID tripId, Meetup meetup, Duration ttl) {
    put("m:" + tripId, meetup, ttl);
  }

  @Override
  public Optional<Meetup> meetup(UUID tripId) {
    return get("m:" + tripId);
  }

  @Override
  public void deleteMeetup(UUID tripId) {
    values.remove("m:" + tripId);
  }

  @Override
  public void putEta(UUID tripId, Eta eta, Duration ttl) {
    put("e:" + tripId, eta, ttl);
  }

  @Override
  public Optional<Eta> eta(UUID tripId) {
    return get("e:" + tripId);
  }

  @Override
  public boolean tryAcquireEtaRefresh(UUID tripId, Duration window) {
    String key = "el:" + tripId;
    if (get(key).isPresent()) {
      return false;
    }
    put(key, "1", window);
    return true;
  }

  @Override
  public boolean tryAcquirePing(UUID tripId, UUID userId, Duration window) {
    String key = "r:" + tripId + userId;
    if (get(key).isPresent()) {
      return false;
    }
    put(key, "1", window);
    return true;
  }
}
