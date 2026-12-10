package fu.tripsense.tripservice.livelocation;

import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MemberLocationResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.TravelMember;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.TravelResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationStore.Eta;
import fu.tripsense.tripservice.livelocation.LiveLocationStore.EtaMember;
import fu.tripsense.tripservice.livelocation.LiveLocationStore.Meetup;
import fu.tripsense.tripservice.livelocation.RouteMatrixClient.LatLng;
import fu.tripsense.tripservice.livelocation.RouteMatrixClient.RouteMatrix;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;

/**
 * Distance and time from every sharing member to the meetup flag.
 *
 * <p>One route request serves the whole trip: the result is shared for 2 minutes and only one
 * caller may refresh it, so cost never grows with the number of viewers. It never blocks beyond the client's own timeout and never fails the snapshot:
 * anything missing falls back to a straight-line estimate marked {@code ESTIMATE}.
 */
@Service
@Slf4j
public class RouteEtaService {

  static final String ROUTE = "ROUTE";
  static final String ESTIMATE = "ESTIMATE";

  /** Average urban speeds in m/s used only for the estimate (5, 25 and 30 km/h). */
  private static final Map<String, Double> SPEED_MPS =
      Map.of("walk", 5 / 3.6, "moto", 25 / 3.6, "car", 30 / 3.6);

  /** Roads are longer than the straight line; used for the estimated duration only. */
  private static final double DETOUR_FACTOR = 1.3;

  private final LiveLocationStore store;
  private final RouteMatrixClient client;
  private final LiveLocationProperties properties;
  private final Clock clock;

  public RouteEtaService(
      LiveLocationStore store,
      RouteMatrixClient client,
      LiveLocationProperties properties,
      Clock clock) {
    this.store = store;
    this.client = client;
    this.properties = properties;
    this.clock = clock;
  }

  public TravelResponse travelFor(UUID tripId, Meetup meetup, List<MemberLocationResponse> members) {
    Instant now = clock.instant();
    Optional<Eta> eta = refreshIfNeeded(tripId, meetup, members, now);

    Map<UUID, EtaMember> routed = new HashMap<>();
    eta.ifPresent(e -> e.members().forEach(m -> routed.put(m.userId(), m)));

    List<TravelMember> result = new ArrayList<>();
    for (MemberLocationResponse member : members) {
      EtaMember known = routed.get(member.userId());
      if (known != null && known.distanceM() != null && known.durationS() != null) {
        result.add(new TravelMember(member.userId(), known.distanceM(), known.durationS(), ROUTE));
      } else {
        result.add(estimate(member, meetup));
      }
    }
    return new TravelResponse(meetup.travelMode(), eta.map(Eta::computedAt).orElse(now), result);
  }

  private Optional<Eta> refreshIfNeeded(
      UUID tripId, Meetup meetup, List<MemberLocationResponse> members, Instant now) {
    if (!properties.routeEtaEnabled()) {
      return Optional.empty();
    }
    Optional<Eta> cached;
    try {
      cached =
          store
              .eta(tripId)
              .filter(
                  e ->
                      matches(e, meetup)
                          && age(e, now).compareTo(LiveLocationProperties.ETA_KEEP_FOR) <= 0);
    } catch (DataAccessException e) {
      log.debug("Route cache unavailable for trip {}", tripId);
      return Optional.empty();
    }
    boolean fresh =
        cached.isPresent()
            && age(cached.get(), now).compareTo(LiveLocationProperties.ETA_FRESH_FOR) <= 0;
    if (fresh) {
      return cached;
    }
    try {
      if (!store.tryAcquireEtaRefresh(tripId, LiveLocationProperties.ETA_RETRY_AFTER)) {
        return cached;
      }
    } catch (DataAccessException e) {
      return cached;
    }
    try {
      Eta refreshed = fetch(meetup, members, now);
      store.putEta(tripId, refreshed, LiveLocationProperties.ETA_KEEP_FOR);
      return Optional.of(refreshed);
    } catch (RuntimeException failure) {
      // Never log coordinates or the exception text, which may echo the request.
      log.warn("Route lookup failed for trip {} ({})", tripId, failure.getClass().getSimpleName());
      return cached;
    }
  }

  private Eta fetch(Meetup meetup, List<MemberLocationResponse> members, Instant now) {
    List<MemberLocationResponse> sources =
        members.size() > LiveLocationProperties.MAX_ROUTE_SOURCES
            ? members.subList(0, LiveLocationProperties.MAX_ROUTE_SOURCES)
            : members;
    List<LatLng> points = new ArrayList<>();
    for (MemberLocationResponse member : sources) {
      points.add(new LatLng(member.lat(), member.lng()));
    }
    RouteMatrix matrix =
        client.compute(meetup.travelMode(), points, new LatLng(meetup.lat(), meetup.lng()));
    List<EtaMember> entries = new ArrayList<>();
    for (int i = 0; i < sources.size(); i++) {
      Double distance = matrix.distancesM().get(i);
      Double duration = matrix.durationsS().get(i);
      boolean usable = distance != null && duration != null;
      entries.add(
          new EtaMember(sources.get(i).userId(), usable ? distance : null, usable ? duration : null));
    }
    return new Eta(meetup.id(), meetup.travelMode(), now, entries);
  }

  private static boolean matches(Eta eta, Meetup meetup) {
    return eta.meetupId().equals(meetup.id()) && eta.mode().equals(meetup.travelMode());
  }

  private static Duration age(Eta eta, Instant now) {
    return Duration.between(eta.computedAt(), now);
  }

  private TravelMember estimate(MemberLocationResponse member, Meetup meetup) {
    double meters = haversineMeters(member.lat(), member.lng(), meetup.lat(), meetup.lng());
    double speed = SPEED_MPS.getOrDefault(meetup.travelMode(), SPEED_MPS.get("moto"));
    double seconds = meters * DETOUR_FACTOR / speed;
    return new TravelMember(
        member.userId(), Math.round(meters * 10.0) / 10.0, Math.round(seconds * 10.0) / 10.0, ESTIMATE);
  }

  static double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
    double earthRadius = 6_371_000;
    double dLat = Math.toRadians(lat2 - lat1);
    double dLng = Math.toRadians(lng2 - lng1);
    double a =
        Math.pow(Math.sin(dLat / 2), 2)
            + Math.cos(Math.toRadians(lat1))
                * Math.cos(Math.toRadians(lat2))
                * Math.pow(Math.sin(dLng / 2), 2);
    return earthRadius * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  }
}
