package fu.tripsense.tripservice.livelocation;

import java.time.Duration;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** Tunables for the per-member route paths. Every value has a safe default. */
@Component
public class RoutePathProperties {

  /** Only this many members, the closest to the flag, get a drawn route. */
  public static final int MAX_ROUTED_MEMBERS = 10;

  /**
   * A route older than this is computed again. Someone following their route needs no new one (the
   * clients cut off what is behind them), and every lookup spends the provider's daily allowance.
   */
  public static final Duration REFRESH_AFTER = Duration.ofMinutes(10);

  /**
   * Off the route counts only after moving this far from where it was computed, so someone standing
   * away from a road (indoors, in a yard) does not ask again and again.
   */
  public static final double MOVED_BEFORE_REROUTE_METERS = 30;

  /** A member this far from their route is off it and gets a new one. */
  public static final double OFF_ROUTE_METERS = 40;

  /** Closer than this to the flag counts as arrived: no route is drawn or computed. */
  public static final double ARRIVED_METERS = 30;

  /** A fix less precise than this never triggers a new route on its own. */
  public static final double MAX_USABLE_ACCURACY_M = 50;

  /** Upper bound of route lookups for one trip in one minute. */
  public static final int MAX_CALLS_PER_MINUTE = 30;

  /** Upper bound of route lookups one request may make, so no request waits long. */
  public static final int MAX_CALLS_PER_REQUEST = 4;

  /** A stored route disappears this long after it was last used. */
  public static final Duration ROUTE_TTL = Duration.ofSeconds(120);

  /** One member's route is never computed twice within this window. */
  public static final Duration MEMBER_LOCK = Duration.ofSeconds(5);

  /** At least this speed before the heading is trusted to steer a new route. */
  public static final double STEERING_SPEED_MPS = 1.5;

  /** This many failures in a row pause lookups; one slow answer does not. */
  public static final int FAILURES_BEFORE_BACKOFF = 2;

  /** A failure is forgotten after this long. */
  public static final Duration FAILURE_MEMORY = Duration.ofSeconds(30);

  /** Once paused, no trip request calls the route service for this long. */
  public static final Duration FAILURE_BACKOFF = Duration.ofSeconds(15);

  /** Counters for the per-minute budget outlive their minute by a little. */
  public static final Duration BUDGET_TTL = Duration.ofSeconds(90);

  private final boolean enabled;

  public RoutePathProperties(
      @Value("${tripsense.trip.route-paths.enabled:true}") boolean enabled) {
    this.enabled = enabled;
  }

  public boolean enabled() {
    return enabled;
  }
}
