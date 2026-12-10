package fu.tripsense.tripservice.livelocation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.entity.TripMember;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupAnswerRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.PositionRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.RouteEntry;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.RoutesResponse;
import fu.tripsense.tripservice.repository.TripMemberRepository;
import fu.tripsense.tripservice.repository.TripRepository;
import fu.tripsense.tripservice.service.TripCollaborationService;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class RoutePathServiceTest {

  private static final Instant START = Instant.parse("2026-12-06T10:00:00Z");

  // The flag, and two members at known distances from it.
  private static final double FLAG_LAT = 16.0600;
  private static final double FLAG_LNG = 108.2200;

  private final UUID tripId = UUID.randomUUID();
  private final UUID ownerId = UUID.randomUUID();
  private final UUID alice = UUID.randomUUID();
  private final UUID bob = UUID.randomUUID();

  private MutableClock clock;
  private InMemoryLiveLocationStore liveStore;
  private InMemoryRoutePathStore routeStore;
  private FakeRoutePathClient client;
  private LiveLocationService live;
  private RoutePathService service;
  private boolean routesEnabled;

  @BeforeEach
  void setUp() {
    clock = new MutableClock(START);
    liveStore = new InMemoryLiveLocationStore(clock);
    routeStore = new InMemoryRoutePathStore(clock);
    client = new FakeRoutePathClient();
    routesEnabled = true;

    TripRepository trips = mock(TripRepository.class);
    TripMemberRepository members = mock(TripMemberRepository.class);
    TripCollaborationService collaboration = mock(TripCollaborationService.class);
    Trip trip = Trip.builder().id(tripId).ownerUserId(ownerId).status(TripStatus.CONFIRMED).build();
    TripMember aliceMember = TripMember.builder().id(UUID.randomUUID()).userId(alice).build();
    TripMember bobMember = TripMember.builder().id(UUID.randomUUID()).userId(bob).build();
    when(trips.findById(tripId)).thenReturn(Optional.of(trip));
    when(collaboration.hasReadAccess(any(), any()))
        .thenAnswer(
            call -> {
              UUID user = call.getArgument(0);
              return user.equals(ownerId) || user.equals(alice) || user.equals(bob);
            });
    when(members.findByTripIdAndUserId(tripId, alice)).thenReturn(Optional.of(aliceMember));
    when(members.findByTripIdAndUserId(tripId, bob)).thenReturn(Optional.of(bobMember));
    when(members.findByTripId(tripId)).thenAnswer(call -> new ArrayList<>(List.of(aliceMember, bobMember)));

    LiveLocationProperties liveProps = new LiveLocationProperties(true, true);
    RouteEtaService eta =
        new RouteEtaService(liveStore, new FakeRouteMatrixClient(), liveProps, clock);
    live = new LiveLocationService(liveStore, liveProps, trips, members, collaboration, eta, clock);
    service =
        new RoutePathService(
            live,
            routeStore,
            client,
            new RoutePathProperties(true) {
              @Override
              public boolean enabled() {
                return routesEnabled;
              }
            },
            clock);
  }

  private void share(UUID user, double lat, double lng) {
    live.startSharing(user, tripId, 60);
    live.updatePosition(user, tripId, new PositionRequest(lat, lng, 10.0, 1.0, 90.0));
  }

  /** Plants the flag and has both members say they are coming. */
  private void flag(String mode) {
    UUID meetupId = plant(mode);
    live.answerMeetup(alice, tripId, new MeetupAnswerRequest(meetupId, true));
    live.answerMeetup(bob, tripId, new MeetupAnswerRequest(meetupId, true));
  }

  private UUID plant(String mode) {
    return live.setMeetup(ownerId, tripId, new MeetupRequest(FLAG_LAT, FLAG_LNG, "Chợ Hàn", mode))
        .id();
  }

  private RoutesResponse routes(UUID user) {
    return service.routes(user, tripId);
  }

  private RouteEntry entry(RoutesResponse response, UUID user) {
    return response.routes().stream()
        .filter(r -> r.userId().equals(user))
        .findFirst()
        .orElseThrow();
  }

  @Test
  @DisplayName("only members who say they are coming get a route, and a new flag asks again")
  void onlyThoseComingAreRouted() {
    share(alice, 16.0700, 108.2200);
    UUID meetupId = plant("moto");
    assertThat(routes(bob).routes()).isEmpty();
    assertThat(client.calls).isEmpty();

    var answered = live.answerMeetup(alice, tripId, new MeetupAnswerRequest(meetupId, true));
    assertThat(answered.goingUserIds()).containsExactlyInAnyOrder(alice, ownerId);
    assertThat(entry(routes(bob), alice).source()).isEqualTo("ROUTE");

    var declined = live.answerMeetup(alice, tripId, new MeetupAnswerRequest(meetupId, false));
    assertThat(declined.declinedUserIds()).containsExactly(alice);
    assertThat(routes(bob).routes()).isEmpty();

    plant("moto");
    assertThat(live.snapshot(bob, tripId).meetup().goingUserIds()).containsExactly(ownerId);
    assertThatThrownBy(
            () -> live.answerMeetup(alice, tripId, new MeetupAnswerRequest(meetupId, true)))
        .isInstanceOf(TripServiceException.class)
        .hasMessageContaining("changed");
    assertThatThrownBy(
            () -> live.answerMeetup(alice, tripId, new MeetupAnswerRequest(null, true)))
        .isInstanceOf(TripServiceException.class);
    assertThatThrownBy(
            () ->
                live.answerMeetup(
                    UUID.randomUUID(), tripId, new MeetupAnswerRequest(meetupId, true)))
        .isInstanceOf(TripServiceException.class);
  }

  @Test
  @DisplayName("no flag or nobody sharing: an empty list and no route lookup")
  void nothingToDraw() {
    share(alice, 16.0700, 108.2200);
    assertThat(routes(bob).routes()).isEmpty();
    assertThat(routes(bob).meetupId()).isNull();

    flag("moto");
    live.stopSharing(alice, tripId);
    assertThat(routes(bob).routes()).isEmpty();
    assertThat(client.calls).isEmpty();
  }

  @Test
  @DisplayName("a sharing member gets a road route to the flag in the flag's travel mode")
  void routeForASharingMember() {
    flag("car");
    share(alice, 16.0700, 108.2200);

    RoutesResponse response = routes(bob);

    assertThat(response.mode()).isEqualTo("car");
    assertThat(response.meetupId()).isNotNull();
    RouteEntry alicesRoute = entry(response, alice);
    assertThat(alicesRoute.source()).isEqualTo("ROUTE");
    assertThat(alicesRoute.distanceM()).isEqualTo(1234.0);
    assertThat(alicesRoute.durationS()).isEqualTo(321.0);
    assertThat(alicesRoute.path()).hasSize(2);
    assertThat(alicesRoute.originLat()).isEqualTo(16.0700);
    assertThat(client.calls).hasSize(1);
    assertThat(client.calls.get(0).profile()).isEqualTo("car");
  }

  @Test
  @DisplayName("the route is reused until it is 10 min old, then computed again")
  void routeIsReusedThenRefreshed() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);
    routes(bob);
    for (int minute = 1; minute <= 10; minute++) {
      clock.advance(Duration.ofMinutes(1));
      live.updatePosition(alice, tripId, new PositionRequest(16.0700, 108.2200, 10.0, 1.0, 90.0));
      routes(alice);
    }
    assertThat(client.calls).hasSize(1);

    clock.advance(Duration.ofSeconds(5));
    live.updatePosition(alice, tripId, new PositionRequest(16.0700, 108.2200, 10.0, 1.0, 90.0));
    routes(bob);
    assertThat(client.calls).hasSize(2);
  }

  @Test
  @DisplayName("someone standing away from the road does not ask again and again")
  void standingOffTheRoadCostsOneLookup() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    // The road starts 100 m east of where they stand.
    client.eastOffset = 0.001;
    routes(bob);
    for (int i = 0; i < 5; i++) {
      clock.advance(Duration.ofSeconds(8));
      live.updatePosition(alice, tripId, new PositionRequest(16.0700, 108.2200, 10.0, 0.0, null));
      routes(bob);
    }
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("a member who moves along the route does not trigger a new lookup")
  void movingAlongTheRouteKeepsIt() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);
    clock.advance(Duration.ofSeconds(10));
    // 22 m further along the straight line to the flag
    live.updatePosition(alice, tripId, new PositionRequest(16.0698, 108.2200, 10.0, 1.0, 90.0));
    routes(bob);
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("a member more than 40 m off the route gets a new one, a vague fix does not")
  void leavingTheRoute() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);

    clock.advance(Duration.ofSeconds(12));
    // about 110 m to the east of the line, but with a 400 m wide fix: ignored
    live.updatePosition(alice, tripId, new PositionRequest(16.0690, 108.2210, 400.0, 1.0, 90.0));
    routes(bob);
    assertThat(client.calls).hasSize(1);

    clock.advance(Duration.ofSeconds(12));
    live.updatePosition(alice, tripId, new PositionRequest(16.0690, 108.2210, 12.0, 1.0, 90.0));
    routes(bob);
    assertThat(client.calls).hasSize(2);
  }

  @Test
  @DisplayName("a new flag or a new travel mode replaces every route")
  void newFlagRecomputes() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);
    clock.advance(Duration.ofSeconds(11));
    flag("walk");
    routes(bob);
    assertThat(client.calls).hasSize(2);
    assertThat(client.calls.get(1).profile()).isEqualTo("walk");
  }

  @Test
  @DisplayName("a member within 30 m of the flag has arrived and gets no line")
  void arrivedMembersAreLeftOut() {
    flag("moto");
    share(alice, 16.0601, 108.2200);
    share(bob, 16.0700, 108.2200);
    RoutesResponse response = routes(bob);
    assertThat(response.routes()).extracting(RouteEntry::userId).containsExactly(bob);
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("no road route for a point: a straight-line estimate without a path")
  void noRouteFallsBackToEstimate() {
    client.noRoute = true;
    flag("moto");
    share(alice, 16.0700, 108.2200);

    RouteEntry result = entry(routes(bob), alice);

    assertThat(result.source()).isEqualTo("ESTIMATE");
    assertThat(result.path()).isNull();
    assertThat(result.distanceM()).isBetween(1100.0, 1120.0);
    assertThat(result.durationS()).isGreaterThan(0);
    // asked once; not again until the route is old
    routes(bob);
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("two failed lookups in a row never fail the answer and pause lookups for 15 s")
  void failureFallsBackAndBacksOff() {
    client.fail = true;
    flag("moto");
    share(alice, 16.0700, 108.2200);
    share(bob, 16.0710, 108.2200);

    RoutesResponse response = routes(bob);

    assertThat(response.routes()).hasSize(2).allSatisfy(r -> assertThat(r.source()).isEqualTo("ESTIMATE"));
    assertThat(client.calls).hasSize(2); // one failure still lets the next member be tried

    clock.advance(Duration.ofSeconds(5));
    routes(bob);
    assertThat(client.calls).hasSize(2); // still paused

    clock.advance(Duration.ofSeconds(11));
    client.fail = false;
    routes(bob);
    assertThat(client.calls).hasSizeGreaterThan(2);
  }

  @Test
  @DisplayName("a rider's heading steers the route; walking or standing sends none")
  void headingSteersTheRoute() {
    flag("moto");
    live.startSharing(alice, tripId, 60);
    live.updatePosition(alice, tripId, new PositionRequest(16.0700, 108.2200, 10.0, 6.0, 359.7));
    routes(bob);
    clock.advance(Duration.ofSeconds(12));
    live.updatePosition(alice, tripId, new PositionRequest(16.0690, 108.2210, 10.0, 0.2, 90.0));
    routes(bob);
    clock.advance(Duration.ofSeconds(11));
    flag("walk");
    live.updatePosition(alice, tripId, new PositionRequest(16.0700, 108.2200, 10.0, 6.0, 90.0));
    routes(bob);
    assertThat(client.headings).containsExactly(0, null, null);
  }

  @Test
  @DisplayName("when the service recovers, the earlier route is kept if a refresh fails")
  void oldRouteSurvivesAFailedRefresh() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);

    clock.advance(Duration.ofSeconds(12));
    live.updatePosition(alice, tripId, new PositionRequest(16.0690, 108.2210, 10.0, 1.0, 90.0));
    client.fail = true;
    RouteEntry result = entry(routes(bob), alice);

    assertThat(result.source()).isEqualTo("ROUTE");
    assertThat(result.path()).isNotNull();
  }

  @Test
  @DisplayName("a stale member gets one line from their last position, and no more lookups")
  void staleMembersAreRoutedOnce() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    clock.advance(Duration.ofSeconds(40));
    assertThat(entry(routes(bob), alice).source()).isEqualTo("ROUTE");
    clock.advance(Duration.ofSeconds(20));
    routes(bob);
    assertThat(client.calls).hasSize(1);
  }

  @Test
  @DisplayName("a request makes at most four lookups and the trip at most 30 a minute")
  void lookupsAreCapped() {
    flag("moto");
    share(ownerId, 16.0700, 108.2200);
    share(alice, 16.0710, 108.2200);
    share(bob, 16.0720, 108.2200);
    routes(bob);
    assertThat(client.calls).hasSize(3);

    // Exhaust the budget for this minute: later requests make no new lookups.
    for (int i = 0; i < RoutePathProperties.MAX_CALLS_PER_MINUTE; i++) {
      routeStore.tryConsumeBudget(tripId, START.getEpochSecond() / 60, 30, Duration.ofSeconds(90));
    }
    int before = client.calls.size();
    clock.advance(Duration.ofSeconds(46)); // routes are old now, still the same minute
    share(ownerId, 16.0700, 108.2200);
    share(alice, 16.0710, 108.2200);
    share(bob, 16.0720, 108.2200);
    routes(bob);
    assertThat(client.calls).hasSize(before);
  }

  @Test
  @DisplayName("a member who stops sharing disappears from the routes at once")
  void stoppedSharingRemovesTheRoute() {
    flag("moto");
    share(alice, 16.0700, 108.2200);
    routes(bob);
    live.stopSharing(alice, tripId);
    assertThat(routes(bob).routes()).isEmpty();
  }

  @Test
  @DisplayName("a non-member cannot read routes; the switch turns the feature off; Redis down is 503")
  void guards() {
    UUID outsider = UUID.randomUUID();
    assertCode(() -> service.routes(outsider, tripId), "TRIP_NOT_FOUND", 404);

    routesEnabled = false;
    assertCode(() -> routes(bob), "FEATURE_DISABLED", 404);
    routesEnabled = true;

    flag("moto");
    share(alice, 16.0700, 108.2200);
    routeStore.failing = true;
    assertCode(() -> routes(bob), "LIVE_LOCATION_UNAVAILABLE", 503);
  }

  @Test
  @DisplayName("distance from a point to a path is measured to the nearest segment")
  void distanceToPath() {
    List<List<Double>> path = List.of(List.of(108.2200, 16.0700), List.of(108.2200, 16.0600));
    assertThat(RoutePathService.metersFromPath(path, 16.0650, 108.2200)).isLessThan(1.0);
    // 0.001 deg of longitude at 16 N is about 107 m
    assertThat(RoutePathService.metersFromPath(path, 16.0650, 108.2210)).isBetween(100.0, 115.0);
    // beyond the end: measured to the end point, not the infinite line
    assertThat(RoutePathService.metersFromPath(path, 16.0500, 108.2200)).isBetween(1100.0, 1120.0);
  }

  private static void assertCode(Runnable call, String code, int status) {
    assertThatThrownBy(call::run)
        .isInstanceOfSatisfying(
            TripServiceException.class,
            e -> {
              assertThat(e.code()).isEqualTo(code);
              assertThat(e.status().value()).isEqualTo(status);
            });
  }
}
