package fu.tripsense.tripservice.livelocation;

import java.time.Duration;
import java.util.Set;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** Tunables for group live location. Every value has a safe default. */
@Component
public class LiveLocationProperties {

  /** Allowed sharing durations in minutes. */
  public static final Set<Integer> ALLOWED_MINUTES = Set.of(15, 30, 60);

  public static final Set<String> TRAVEL_MODES = Set.of("walk", "moto", "car");
  public static final String DEFAULT_TRAVEL_MODE = "moto";

  /** A position older than this is reported as stale (still visible). */
  public static final Duration STALE_AFTER = Duration.ofSeconds(30);

  /** A position older than this disappears. */
  public static final Duration POSITION_TTL = Duration.ofSeconds(90);

  public static final Duration MEETUP_TTL = Duration.ofHours(2);
  public static final Duration MIN_PING_INTERVAL = Duration.ofSeconds(2);

  /** Upper bound for the per-trip sharing set; sharers outlive a session by at most this. */
  public static final Duration SHARING_SET_TTL = Duration.ofMinutes(60);

  public static final int MAX_LABEL_LENGTH = 60;

  /**
   * Route data is reused for this long by everyone watching the same trip. The routing plan allows
   * few calls a day, and drawn routes already give each member's figures.
   */
  public static final Duration ETA_FRESH_FOR = Duration.ofMinutes(2);

  /** Only one lookup per trip within this window, also after a failure or a new flag. */
  public static final Duration ETA_RETRY_AFTER = Duration.ofSeconds(15);

  /** After a failed refresh the previous route data may still be shown for this long. */
  public static final Duration ETA_KEEP_FOR = Duration.ofMinutes(5);

  public static final int MAX_ROUTE_SOURCES = 20;

  private final boolean enabled;
  private final boolean routeEtaEnabled;

  public LiveLocationProperties(
      @Value("${tripsense.trip.live-location.enabled:true}") boolean enabled,
      @Value("${tripsense.trip.route-eta.enabled:true}") boolean routeEtaEnabled) {
    this.enabled = enabled;
    this.routeEtaEnabled = routeEtaEnabled;
  }

  public boolean enabled() {
    return enabled;
  }

  public boolean routeEtaEnabled() {
    return routeEtaEnabled;
  }
}
