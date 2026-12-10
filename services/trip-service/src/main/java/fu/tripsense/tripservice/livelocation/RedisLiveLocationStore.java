package fu.tripsense.tripservice.livelocation;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Duration;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/** Redis-backed [LiveLocationStore]. Every key carries a TTL; none is permanent. */
@Component
public class RedisLiveLocationStore implements LiveLocationStore {

  private final StringRedisTemplate redis;
  private final ObjectMapper mapper;

  public RedisLiveLocationStore(StringRedisTemplate redis, ObjectMapper mapper) {
    this.redis = redis;
    this.mapper = mapper;
  }

  static String sessionKey(UUID tripId, UUID userId) {
    return "trip:" + tripId + ":live:session:" + userId;
  }

  static String positionKey(UUID tripId, UUID userId) {
    return "trip:" + tripId + ":live:pos:" + userId;
  }

  static String membersKey(UUID tripId) {
    return "trip:" + tripId + ":live:members";
  }

  static String meetupKey(UUID tripId) {
    return "trip:" + tripId + ":live:meetup";
  }

  static String answersKey(UUID tripId, UUID meetupId) {
    return "trip:" + tripId + ":live:going:" + meetupId;
  }

  static String etaKey(UUID tripId) {
    return "trip:" + tripId + ":live:eta";
  }

  static String etaLockKey(UUID tripId) {
    return "trip:" + tripId + ":live:etalock";
  }

  static String rateKey(UUID tripId, UUID userId) {
    return "trip:" + tripId + ":live:rl:" + userId;
  }

  @Override
  public void putSession(UUID tripId, UUID userId, Session session, Duration ttl) {
    write(sessionKey(tripId, userId), session, ttl);
  }

  @Override
  public Optional<Session> session(UUID tripId, UUID userId) {
    return read(sessionKey(tripId, userId), Session.class);
  }

  @Override
  public void deleteSession(UUID tripId, UUID userId) {
    redis.delete(sessionKey(tripId, userId));
  }

  @Override
  public void putPosition(UUID tripId, UUID userId, Position position, Duration ttl) {
    write(positionKey(tripId, userId), position, ttl);
  }

  @Override
  public Optional<Position> position(UUID tripId, UUID userId) {
    return read(positionKey(tripId, userId), Position.class);
  }

  @Override
  public void deletePosition(UUID tripId, UUID userId) {
    redis.delete(positionKey(tripId, userId));
  }

  @Override
  public void addSharing(UUID tripId, UUID userId, Duration setTtl) {
    String key = membersKey(tripId);
    redis.opsForSet().add(key, userId.toString());
    redis.expire(key, setTtl);
  }

  @Override
  public void removeSharing(UUID tripId, UUID userId) {
    redis.opsForSet().remove(membersKey(tripId), userId.toString());
  }

  @Override
  public Set<UUID> sharing(UUID tripId) {
    Set<String> raw = redis.opsForSet().members(membersKey(tripId));
    Set<UUID> ids = new HashSet<>();
    if (raw == null) {
      return ids;
    }
    for (String value : raw) {
      try {
        ids.add(UUID.fromString(value));
      } catch (IllegalArgumentException ignored) {
        // A malformed entry is dropped silently; it can only come from a bug, never from a user.
      }
    }
    return ids;
  }

  @Override
  public void putMeetup(UUID tripId, Meetup meetup, Duration ttl) {
    write(meetupKey(tripId), meetup, ttl);
  }

  @Override
  public Optional<Meetup> meetup(UUID tripId) {
    return read(meetupKey(tripId), Meetup.class);
  }

  @Override
  public void deleteMeetup(UUID tripId) {
    redis.delete(meetupKey(tripId));
  }

  @Override
  public void putMeetupAnswer(
      UUID tripId, UUID meetupId, UUID userId, boolean going, Duration ttl) {
    String key = answersKey(tripId, meetupId);
    redis.opsForHash().put(key, userId.toString(), going ? "1" : "0");
    redis.expire(key, ttl);
  }

  @Override
  public Map<UUID, Boolean> meetupAnswers(UUID tripId, UUID meetupId) {
    Map<UUID, Boolean> answers = new HashMap<>();
    redis
        .opsForHash()
        .entries(answersKey(tripId, meetupId))
        .forEach(
            (user, going) -> {
              try {
                answers.put(UUID.fromString(user.toString()), "1".equals(going));
              } catch (IllegalArgumentException ignored) {
                // Same rule as the sharing set: a malformed entry is dropped.
              }
            });
    return answers;
  }

  @Override
  public void putEta(UUID tripId, Eta eta, Duration ttl) {
    write(etaKey(tripId), eta, ttl);
  }

  @Override
  public Optional<Eta> eta(UUID tripId) {
    return read(etaKey(tripId), Eta.class);
  }

  @Override
  public boolean tryAcquireEtaRefresh(UUID tripId, Duration window) {
    Boolean acquired = redis.opsForValue().setIfAbsent(etaLockKey(tripId), "1", window);
    return Boolean.TRUE.equals(acquired);
  }

  @Override
  public boolean tryAcquirePing(UUID tripId, UUID userId, Duration window) {
    Boolean acquired = redis.opsForValue().setIfAbsent(rateKey(tripId, userId), "1", window);
    return Boolean.TRUE.equals(acquired);
  }

  private void write(String key, Object value, Duration ttl) {
    try {
      redis.opsForValue().set(key, mapper.writeValueAsString(value), ttl);
    } catch (JsonProcessingException e) {
      throw new IllegalStateException("Cannot serialise live location value", e);
    }
  }

  private <T> Optional<T> read(String key, Class<T> type) {
    String json = redis.opsForValue().get(key);
    if (json == null) {
      return Optional.empty();
    }
    try {
      return Optional.of(mapper.readValue(json, type));
    } catch (JsonProcessingException e) {
      // Unreadable value: treat as absent rather than failing the request. Never log the value.
      return Optional.empty();
    }
  }
}
