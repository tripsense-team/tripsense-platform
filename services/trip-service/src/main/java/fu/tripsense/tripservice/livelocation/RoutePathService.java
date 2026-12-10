package fu.tripsense.tripservice.livelocation;

import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MemberLocationResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.RouteEntry;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.RoutesResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationService.SharingView;
import fu.tripsense.tripservice.livelocation.LiveLocationStore.Meetup;
import fu.tripsense.tripservice.livelocation.RoutePathClient.RoutePath;
import fu.tripsense.tripservice.livelocation.RoutePathStore.StoredRoute;
import fu.tripsense.tripservice.livelocation.RouteMatrixClient.LatLng;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;

/**
 * The road route from every sharing member to the meetup flag.
 *
 * <p>A route is computed only when it is missing, older than 10 min, or its member has moved and
 * left it by more than 40 m; every lookup spends from a per-trip budget of 30 a minute and one request makes
 * at most four. Two failures in a row of the route service pause lookups for the trip for 15 s. Anything
 * that cannot be routed comes back as an {@code ESTIMATE} without a path, so the answer never
 * fails because of the route service.
 */
@Service
@Slf4j
public class RoutePathService {

  static final String ROUTE = "ROUTE";
  static final String ESTIMATE = "ESTIMATE";

  /** Average urban speeds in m/s used only for the estimate (5, 25 and 30 km/h). */
  private static final Map<String, Double> SPEED_MPS =
      Map.of("walk", 5 / 3.6, "moto", 25 / 3.6, "car", 30 / 3.6);

  private static final double DETOUR_FACTOR = 1.3;
  private static final double EARTH_RADIUS_M = 6_371_000;

  private final LiveLocationService liveLocation;
  private final RoutePathStore store;
  private final RoutePathClient client;
  private final RoutePathProperties properties;
  private final Clock clock;

  public RoutePathService(
      LiveLocationService liveLocation,
      RoutePathStore store,
      RoutePathClient client,
      RoutePathProperties properties,
      Clock clock) {
    this.liveLocation = liveLocation;
    this.store = store;
    this.client = client;
    this.properties = properties;
    this.clock = clock;
  }

  public RoutesResponse routes(UUID userId, UUID tripId) {
    if (!properties.enabled()) {
      throw LiveLocationException.disabled();
    }
    SharingView view = liveLocation.sharingView(userId, tripId);
    Instant now = clock.instant();
    Meetup meetup = view.meetup();
    // Only those who said they are coming get a route.
    List<MemberLocationResponse> coming =
        view.members().stream().filter(m -> view.going().contains(m.userId())).toList();
    if (meetup == null || coming.isEmpty()) {
      return new RoutesResponse(
          now, meetup == null ? null : meetup.id(), meetup == null ? null : meetup.travelMode(), List.of());
    }
    try {
      return build(tripId, meetup, coming, now);
    } catch (DataAccessException e) {
      log.warn("Route store unavailable for trip {}", tripId);
      throw LiveLocationException.unavailable();
    }
  }

  private RoutesResponse build(
      UUID tripId, Meetup meetup, List<MemberLocationResponse> members, Instant now) {
    List<MemberLocationResponse> nearest = new ArrayList<>(members);
    nearest.sort(Comparator.comparingDouble(m -> metersToFlag(m, meetup)));
    if (nearest.size() > RoutePathProperties.MAX_ROUTED_MEMBERS) {
      nearest = nearest.subList(0, RoutePathProperties.MAX_ROUTED_MEMBERS);
    }

    List<RouteEntry> entries = new ArrayList<>();
    int calls = 0;
    boolean routeServiceDown = store.inBackoff(tripId);
    for (MemberLocationResponse member : nearest) {
      if (metersToFlag(member, meetup) < RoutePathProperties.ARRIVED_METERS) {
        continue; // Arrived: no line to draw.
      }
      Optional<StoredRoute> cached =
          store.get(tripId, member.userId()).filter(r -> sameFlag(r, meetup));
      StoredRoute current = cached.orElse(null);
      boolean needsRoute = current == null || isStale(current, member, now);
      // Someone whose screen just went off still gets a first line from their last position.
      if (needsRoute
          && (!member.stale() || current == null)
          && !routeServiceDown
          && calls < RoutePathProperties.MAX_CALLS_PER_REQUEST
          && canSpend(tripId, member.userId(), now)) {
        calls++;
        try {
          current = lookup(tripId, member, meetup, now);
          store.clearFailures(tripId);
        } catch (RuntimeException failure) {
          // Never log coordinates or the exception text, which may echo the request.
          log.warn(
              "Route lookup failed for trip {} ({})", tripId, failure.getClass().getSimpleName());
          if (store.recordFailure(tripId, RoutePathProperties.FAILURE_MEMORY)
              >= RoutePathProperties.FAILURES_BEFORE_BACKOFF) {
            store.startBackoff(tripId, RoutePathProperties.FAILURE_BACKOFF);
            routeServiceDown = true;
          }
        }
      }
      if (!needsRoute) {
        // Kept while it is being used, so it is not computed again just because it expired.
        store.put(tripId, member.userId(), current, RoutePathProperties.ROUTE_TTL);
      }
      entries.add(toEntry(member, meetup, current, now));
    }
    return new RoutesResponse(now, meetup.id(), meetup.travelMode(), entries);
  }

  private boolean canSpend(UUID tripId, UUID userId, Instant now) {
    if (!store.tryAcquireMemberLock(tripId, userId, RoutePathProperties.MEMBER_LOCK)) {
      return false;
    }
    return store.tryConsumeBudget(
        tripId,
        now.getEpochSecond() / 60,
        RoutePathProperties.MAX_CALLS_PER_MINUTE,
        RoutePathProperties.BUDGET_TTL);
  }

  private StoredRoute lookup(UUID tripId, MemberLocationResponse member, Meetup meetup, Instant now) {
    RoutePath found =
        client.route(
            meetup.travelMode(),
            new LatLng(member.lat(), member.lng()),
            new LatLng(meetup.lat(), meetup.lng()),
            steeringHeading(member, meetup.travelMode()));
    StoredRoute stored =
        found == null
            ? new StoredRoute(
                meetup.id(), meetup.travelMode(), member.lat(), member.lng(), 0, 0, null, now)
            : new StoredRoute(
                meetup.id(),
                meetup.travelMode(),
                member.lat(),
                member.lng(),
                found.distanceM(),
                found.durationS(),
                found.path(),
                now);
    store.put(tripId, member.userId(), stored, RoutePathProperties.ROUTE_TTL);
    return stored;
  }

  /**
   * The heading of a member who is riding or driving, so the new route does not start by turning
   * back. Walkers turn around freely, and a standing device reports no useful direction.
   */
  static Integer steeringHeading(MemberLocationResponse member, String mode) {
    if ("walk".equals(mode)
        || member.headingDeg() == null
        || member.speedMps() == null
        || member.speedMps() < RoutePathProperties.STEERING_SPEED_MPS) {
      return null;
    }
    return Math.floorMod((int) Math.round(member.headingDeg()), 360);
  }

  private RouteEntry toEntry(
      MemberLocationResponse member, Meetup meetup, StoredRoute route, Instant now) {
    if (route != null && route.path() != null) {
      return new RouteEntry(
          member.userId(),
          ROUTE,
          route.distanceM(),
          route.durationS(),
          route.computedAt(),
          route.originLat(),
          route.originLng(),
          route.path());
    }
    double meters = haversineMeters(member.lat(), member.lng(), meetup.lat(), meetup.lng());
    double speed = SPEED_MPS.getOrDefault(meetup.travelMode(), SPEED_MPS.get("moto"));
    double seconds = meters * DETOUR_FACTOR / speed;
    return new RouteEntry(
        member.userId(),
        ESTIMATE,
        Math.round(meters * 10.0) / 10.0,
        Math.round(seconds * 10.0) / 10.0,
        route != null ? route.computedAt() : now,
        member.lat(),
        member.lng(),
        null);
  }

  private static boolean sameFlag(StoredRoute route, Meetup meetup) {
    return route.meetupId().equals(meetup.id()) && route.mode().equals(meetup.travelMode());
  }

  private static boolean isStale(StoredRoute route, MemberLocationResponse member, Instant now) {
    if (Duration.between(route.computedAt(), now).compareTo(RoutePathProperties.REFRESH_AFTER) > 0) {
      return true;
    }
    if (route.path() == null) {
      return false;
    }
    boolean precise =
        member.accuracyM() == null
            || member.accuracyM() <= RoutePathProperties.MAX_USABLE_ACCURACY_M;
    return precise
        && haversineMeters(route.originLat(), route.originLng(), member.lat(), member.lng())
            > RoutePathProperties.MOVED_BEFORE_REROUTE_METERS
        && metersFromPath(route.path(), member.lat(), member.lng())
            > RoutePathProperties.OFF_ROUTE_METERS;
  }

  private static double metersToFlag(MemberLocationResponse member, Meetup meetup) {
    return haversineMeters(member.lat(), member.lng(), meetup.lat(), meetup.lng());
  }

  /** Shortest distance in metres from a point to a polyline of {@code [lng, lat]} pairs. */
  static double metersFromPath(List<List<Double>> path, double lat, double lng) {
    double metersPerDegLat = Math.PI * EARTH_RADIUS_M / 180.0;
    double metersPerDegLng = metersPerDegLat * Math.cos(Math.toRadians(lat));
    double best = Double.MAX_VALUE;
    for (int i = 0; i + 1 < path.size(); i++) {
      double ax = (path.get(i).get(0) - lng) * metersPerDegLng;
      double ay = (path.get(i).get(1) - lat) * metersPerDegLat;
      double bx = (path.get(i + 1).get(0) - lng) * metersPerDegLng;
      double by = (path.get(i + 1).get(1) - lat) * metersPerDegLat;
      double dx = bx - ax;
      double dy = by - ay;
      double lengthSquared = dx * dx + dy * dy;
      double t = lengthSquared == 0 ? 0 : Math.max(0, Math.min(1, -(ax * dx + ay * dy) / lengthSquared));
      best = Math.min(best, Math.hypot(ax + t * dx, ay + t * dy));
    }
    return best;
  }

  static double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
    return RouteEtaService.haversineMeters(lat1, lng1, lat2, lng2);
  }
}
