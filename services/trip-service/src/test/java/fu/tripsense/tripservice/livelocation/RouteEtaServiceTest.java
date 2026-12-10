package fu.tripsense.tripservice.livelocation;

import static org.assertj.core.api.Assertions.assertThat;

import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MemberLocationResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.TravelMember;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.TravelResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationStore.Meetup;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class RouteEtaServiceTest {

  private static final Instant START = Instant.parse("2026-12-06T10:00:00Z");

  private final UUID tripId = UUID.randomUUID();
  private final UUID alice = UUID.fromString("00000000-0000-0000-0000-00000000000a");
  private final UUID bob = UUID.fromString("00000000-0000-0000-0000-00000000000b");

  private MutableClock clock;
  private InMemoryLiveLocationStore store;
  private FakeRouteMatrixClient client;
  private boolean routeEnabled;
  private RouteEtaService service;
  private Meetup meetup;

  @BeforeEach
  void setUp() {
    clock = new MutableClock(START);
    store = new InMemoryLiveLocationStore(clock);
    client = new FakeRouteMatrixClient();
    routeEnabled = true;
    service =
        new RouteEtaService(
            store,
            client,
            new LiveLocationProperties(true, true) {
              @Override
              public boolean routeEtaEnabled() {
                return routeEnabled;
              }
            },
            clock);
    meetup = new Meetup(UUID.randomUUID(), 16.0678, 108.2247, "Cho Han", "moto", alice, START);
  }

  private static MemberLocationResponse member(UUID id, double lat, double lng) {
    return new MemberLocationResponse(id, lat, lng, null, null, null, START, START.plusSeconds(3600), false);
  }

  private List<MemberLocationResponse> both() {
    return List.of(member(alice, 16.0614, 108.2272), member(bob, 16.0544, 108.2022));
  }

  private static TravelMember of(TravelResponse travel, UUID user) {
    return travel.members().stream().filter(m -> m.userId().equals(user)).findFirst().orElseThrow();
  }

  @Test
  @DisplayName("one route call serves every member and is mapped by order")
  void routesAllMembersInOneCall() {
    TravelResponse travel = service.travelFor(tripId, meetup, both());

    assertThat(client.calls).hasSize(1);
    assertThat(client.calls.get(0).profile()).isEqualTo("moto");
    assertThat(client.calls.get(0).sources()).hasSize(2);
    assertThat(travel.mode()).isEqualTo("moto");
    assertThat(of(travel, alice).distanceM()).isEqualTo(1000.0);
    assertThat(of(travel, alice).durationS()).isEqualTo(100.0);
    assertThat(of(travel, alice).source()).isEqualTo("ROUTE");
    assertThat(of(travel, bob).distanceM()).isEqualTo(2000.0);
    assertThat(travel.computedAt()).isEqualTo(START);
  }

  @Test
  @DisplayName("viewers within 2 min share the cached result: no extra call")
  void cacheIsShared() {
    service.travelFor(tripId, meetup, both());
    clock.advance(Duration.ofSeconds(10));
    service.travelFor(tripId, meetup, both());
    service.travelFor(tripId, meetup, both());
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("after 2 min the next call refreshes; watching for 5 min costs 3 calls")
  void refreshAfterWindowAndCostCap() {
    for (int second = 0; second < 300; second++) {
      service.travelFor(tripId, meetup, both());
      clock.advance(Duration.ofSeconds(1));
    }
    assertThat(client.calls.size()).isEqualTo(3);
  }

  @Test
  @DisplayName("a point that cannot be routed gets an estimate; the others stay ROUTE")
  void unroutablePointFallsBack() {
    client.distances = new ArrayList<>(java.util.Arrays.asList(null, 2000.0));
    client.durations = new ArrayList<>(java.util.Arrays.asList(null, 200.0));

    TravelResponse travel = service.travelFor(tripId, meetup, both());

    assertThat(of(travel, alice).source()).isEqualTo("ESTIMATE");
    assertThat(of(travel, alice).distanceM()).isGreaterThan(0);
    assertThat(of(travel, bob).source()).isEqualTo("ROUTE");
  }

  @Test
  @DisplayName("when the route service fails everyone gets an estimate and nothing throws")
  void failureFallsBackToEstimate() {
    client.fail = true;
    TravelResponse travel = service.travelFor(tripId, meetup, both());

    assertThat(travel.members()).hasSize(2).allMatch(m -> m.source().equals("ESTIMATE"));
    // The failed attempt still counts against the window, so a retry storm cannot happen.
    service.travelFor(tripId, meetup, both());
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("a failed refresh keeps the previous route data for up to 5 min")
  void staleDataSurvivesAFailure() {
    service.travelFor(tripId, meetup, both());
    clock.advance(Duration.ofSeconds(121));
    client.fail = true;

    TravelResponse during = service.travelFor(tripId, meetup, both());
    assertThat(of(during, alice).source()).isEqualTo("ROUTE");
    assertThat(during.computedAt()).isEqualTo(START);

    clock.advance(Duration.ofMinutes(4));
    client.fail = false;
    TravelResponse later = service.travelFor(tripId, meetup, both());
    assertThat(of(later, alice).source()).isEqualTo("ROUTE");
    assertThat(later.computedAt()).isEqualTo(clock.instant());
  }

  @Test
  @DisplayName("a new meetup or a new travel mode is not answered from the old cache")
  void newFlagOrModeRecomputes() {
    service.travelFor(tripId, meetup, both());

    Meetup walking =
        new Meetup(meetup.id(), meetup.lat(), meetup.lng(), "x", "walk", alice, START);
    clock.advance(Duration.ofSeconds(16));
    TravelResponse travel = service.travelFor(tripId, walking, both());
    assertThat(travel.mode()).isEqualTo("walk");
    assertThat(client.calls).hasSize(2);
    assertThat(client.calls.get(1).profile()).isEqualTo("walk");

    Meetup other = new Meetup(UUID.randomUUID(), 16.1, 108.1, null, "walk", bob, START);
    clock.advance(Duration.ofSeconds(16));
    service.travelFor(tripId, other, both());
    assertThat(client.calls).hasSize(3);
  }

  @Test
  @DisplayName("members who joined after the last refresh get an estimate until the next one")
  void newMemberGetsEstimate() {
    service.travelFor(tripId, meetup, List.of(member(alice, 16.0614, 108.2272)));
    clock.advance(Duration.ofSeconds(5));

    TravelResponse travel = service.travelFor(tripId, meetup, both());

    assertThat(of(travel, alice).source()).isEqualTo("ROUTE");
    assertThat(of(travel, bob).source()).isEqualTo("ESTIMATE");
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("with route data switched off no call is ever made")
  void disabledMakesNoCalls() {
    routeEnabled = false;
    TravelResponse travel = service.travelFor(tripId, meetup, both());
    assertThat(client.calls).isEmpty();
    assertThat(travel.members()).allMatch(m -> m.source().equals("ESTIMATE"));
  }

  @Test
  @DisplayName("only coordinates and the travel mode are sent: no user, trip or label")
  void onlyCoordinatesAreSent() {
    service.travelFor(tripId, meetup, both());
    FakeRouteMatrixClient.Call call = client.calls.get(0);
    // The client interface takes nothing but a profile and plain coordinates.
    assertThat(call.destination().lat()).isEqualTo(meetup.lat());
    assertThat(call.destination().lng()).isEqualTo(meetup.lng());
    assertThat(call.sources())
        .containsExactly(
            new RouteMatrixClient.LatLng(16.0614, 108.2272),
            new RouteMatrixClient.LatLng(16.0544, 108.2022));
  }

  @Test
  @DisplayName("at most 20 sources are routed; the rest are estimated")
  void capsSources() {
    List<MemberLocationResponse> many = new ArrayList<>();
    for (int i = 0; i < 25; i++) {
      many.add(member(UUID.randomUUID(), 16.0 + i * 0.001, 108.2));
    }
    TravelResponse travel = service.travelFor(tripId, meetup, many);

    assertThat(client.calls.get(0).sources()).hasSize(20);
    assertThat(travel.members()).hasSize(25);
    assertThat(travel.members().stream().filter(m -> m.source().equals("ESTIMATE")).count()).isEqualTo(5);
  }

  @Test
  @DisplayName("estimates use the straight line, a detour factor and the mode's speed")
  void estimateMaths() {
    routeEnabled = false;
    // About 0.0100 degrees of latitude is roughly 1,112 m.
    MemberLocationResponse near = member(alice, 16.0578, 108.2247);
    Meetup walk = new Meetup(UUID.randomUUID(), 16.0678, 108.2247, null, "walk", bob, START);
    Meetup car = new Meetup(UUID.randomUUID(), 16.0678, 108.2247, null, "car", bob, START);

    TravelMember onFoot = service.travelFor(tripId, walk, List.of(near)).members().get(0);
    TravelMember driving = service.travelFor(tripId, car, List.of(near)).members().get(0);

    assertThat(onFoot.distanceM()).isBetween(1100.0, 1125.0);
    assertThat(onFoot.durationS()).isBetween(1000.0, 1100.0);
    assertThat(driving.durationS()).isLessThan(onFoot.durationS());
    assertThat(onFoot.source()).isEqualTo("ESTIMATE");
  }
}
