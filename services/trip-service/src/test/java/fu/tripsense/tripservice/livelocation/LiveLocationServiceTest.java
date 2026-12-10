package fu.tripsense.tripservice.livelocation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import ch.qos.logback.classic.Level;
import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.read.ListAppender;
import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.entity.TripMember;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.NotFoundException;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.PositionRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SharingResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SnapshotResponse;
import fu.tripsense.tripservice.repository.TripMemberRepository;
import fu.tripsense.tripservice.repository.TripRepository;
import fu.tripsense.tripservice.service.TripCollaborationService;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.RedisConnectionFailureException;
import org.springframework.http.HttpStatus;

class LiveLocationServiceTest {

  private static final Instant START = Instant.parse("2026-12-06T10:00:00Z");

  private final UUID tripId = UUID.randomUUID();
  private final UUID ownerId = UUID.randomUUID();
  private final UUID alice = UUID.randomUUID();
  private final UUID bob = UUID.randomUUID();
  private final UUID outsider = UUID.randomUUID();

  private MutableClock clock;
  private InMemoryLiveLocationStore store;
  private TripRepository tripRepository;
  private TripMemberRepository memberRepository;
  private TripCollaborationService collaboration;
  private Trip trip;
  private TripMember aliceMember;
  private TripMember bobMember;
  private boolean enabled;
  private RouteEtaService routeEta;
  private LiveLocationService service;
  private ListAppender<ILoggingEvent> logs;

  @BeforeEach
  void setUp() {
    clock = new MutableClock(START);
    store = new InMemoryLiveLocationStore(clock);
    tripRepository = mock(TripRepository.class);
    memberRepository = mock(TripMemberRepository.class);
    collaboration = mock(TripCollaborationService.class);
    enabled = true;

    trip = Trip.builder().id(tripId).ownerUserId(ownerId).status(TripStatus.CONFIRMED).build();
    aliceMember = TripMember.builder().id(UUID.randomUUID()).userId(alice).build();
    bobMember = TripMember.builder().id(UUID.randomUUID()).userId(bob).build();

    when(tripRepository.findById(tripId)).thenReturn(Optional.of(trip));
    when(collaboration.hasReadAccess(any(), any()))
        .thenAnswer(
            call -> {
              UUID user = call.getArgument(0);
              return user.equals(ownerId) || user.equals(alice) || user.equals(bob);
            });
    when(memberRepository.findByTripIdAndUserId(tripId, alice))
        .thenAnswer(call -> Optional.of(aliceMember));
    when(memberRepository.findByTripIdAndUserId(tripId, bob))
        .thenAnswer(call -> Optional.of(bobMember));
    when(memberRepository.findByTripId(tripId))
        .thenAnswer(call -> new ArrayList<>(List.of(aliceMember, bobMember)));

    LiveLocationProperties properties = new LiveLocationProperties(true, true) {
          @Override
          public boolean enabled() {
            return enabled;
          }
        };
    routeEta = new RouteEtaService(store, new FakeRouteMatrixClient(), new LiveLocationProperties(true, true), clock);
    service =
        new LiveLocationService(
            store, properties, tripRepository, memberRepository, collaboration, routeEta, clock);

    logs = new ListAppender<>();
    logs.start();
    ((Logger) LoggerFactory.getLogger(LiveLocationService.class)).addAppender(logs);
    ((Logger) LoggerFactory.getLogger(LiveLocationService.class)).setLevel(Level.DEBUG);
  }

  @AfterEach
  void tearDown() {
    ((Logger) LoggerFactory.getLogger(LiveLocationService.class)).detachAppender(logs);
  }

  private static PositionRequest at(double lat, double lng) {
    return new PositionRequest(lat, lng, 12.5, 1.3, 215.0);
  }

  private void share(UUID user, Integer minutes) {
    service.startSharing(user, tripId, minutes);
  }

  private void ping(UUID user, PositionRequest request) {
    service.updatePosition(user, tripId, request);
  }

  private static void assertCode(Runnable action, String code, HttpStatus status) {
    assertThatThrownBy(action::run)
        .isInstanceOfSatisfying(
            TripServiceException.class,
            e -> {
              assertThat(e.code()).isEqualTo(code);
              assertThat(e.status()).isEqualTo(status);
            });
  }

  // ------------------------------------------------------------------ AC-1

  @Test
  @DisplayName("a non-member gets TRIP_NOT_FOUND from every operation")
  void nonMemberIsRejectedEverywhere() {
    List<Runnable> calls =
        List.of(
            () -> service.startSharing(outsider, tripId, 60),
            () -> service.stopSharing(outsider, tripId),
            () -> service.updatePosition(outsider, tripId, at(16.0, 108.0)),
            () -> service.snapshot(outsider, tripId),
            () -> service.setMeetup(outsider, tripId, new MeetupRequest(16.0, 108.0, "x", null)),
            () -> service.clearMeetup(outsider, tripId));
    for (Runnable call : calls) {
      assertThatThrownBy(call::run)
          .isInstanceOfSatisfying(
              NotFoundException.class, e -> assertThat(e.code()).isEqualTo("TRIP_NOT_FOUND"));
    }
  }

  // ------------------------------------------------------------------ AC-2

  @Test
  @DisplayName("sending a position before sharing is refused and stores nothing")
  void pingWithoutSharingIsRefused() {
    assertCode(() -> ping(alice, at(16.0, 108.0)), "LIVE_LOCATION_NOT_SHARING", HttpStatus.CONFLICT);
    assertThat(store.position(tripId, alice)).isEmpty();
  }

  @Test
  @DisplayName("sharing defaults to 60 minutes and rejects other durations")
  void sharingDurations() {
    SharingResponse response = service.startSharing(alice, tripId, null);
    assertThat(response.sharing()).isTrue();
    assertThat(response.expiresAt()).isEqualTo(START.plus(Duration.ofMinutes(60)));
    assertThat(response.serverTime()).isEqualTo(START);

    assertThat(service.startSharing(alice, tripId, 15).expiresAt())
        .isEqualTo(START.plus(Duration.ofMinutes(15)));
    assertCode(
        () -> service.startSharing(alice, tripId, 45),
        "INVALID_DURATION",
        HttpStatus.UNPROCESSABLE_ENTITY);
  }

  // ------------------------------------------------------------------ AC-3

  @Test
  @DisplayName("a position turns stale after 30 s and disappears after 90 s")
  void staleThenGone() {
    share(alice, 60);
    ping(alice, at(16.05, 108.2));

    SnapshotResponse fresh = service.snapshot(bob, tripId);
    assertThat(fresh.members()).hasSize(1);
    assertThat(fresh.members().get(0).stale()).isFalse();
    assertThat(fresh.members().get(0).userId()).isEqualTo(alice);

    clock.advance(Duration.ofSeconds(31));
    assertThat(service.snapshot(bob, tripId).members().get(0).stale()).isTrue();

    clock.advance(Duration.ofSeconds(60));
    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
  }

  @Test
  @DisplayName("a member vanishes when the sharing session expires")
  void sessionExpiry() {
    share(alice, 15);
    ping(alice, at(16.05, 108.2));
    clock.advance(Duration.ofMinutes(14));
    ping(alice, at(16.05, 108.2));
    assertThat(service.snapshot(bob, tripId).members()).hasSize(1);

    clock.advance(Duration.ofMinutes(2));
    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
    assertCode(() -> ping(alice, at(16.0, 108.0)), "LIVE_LOCATION_NOT_SHARING", HttpStatus.CONFLICT);
  }

  // ------------------------------------------------------------------ AC-4

  @Test
  @DisplayName("stopping removes the session and the position immediately")
  void stopRemovesEverything() {
    share(alice, 60);
    ping(alice, at(16.05, 108.2));
    service.stopSharing(alice, tripId);

    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
    assertThat(store.session(tripId, alice)).isEmpty();
    assertThat(store.position(tripId, alice)).isEmpty();
    assertThat(service.snapshot(alice, tripId).self().sharing()).isFalse();
  }

  @Test
  @DisplayName("a member who left the trip is no longer visible, with no hook into leave/remove")
  void leavingHidesTheMember() {
    share(alice, 60);
    ping(alice, at(16.05, 108.2));
    assertThat(service.snapshot(bob, tripId).members()).hasSize(1);

    when(memberRepository.findByTripId(tripId)).thenAnswer(call -> new ArrayList<>(List.of(bobMember)));
    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
    assertThat(store.session(tripId, alice)).isEmpty();
  }

  @Test
  @DisplayName("rejoining does not resurrect an old sharing session")
  void rejoiningStartsClean() {
    share(alice, 60);
    ping(alice, at(16.05, 108.2));

    aliceMember = TripMember.builder().id(UUID.randomUUID()).userId(alice).build();
    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
    assertThat(service.snapshot(alice, tripId).self().sharing()).isFalse();
    assertCode(() -> ping(alice, at(16.0, 108.0)), "LIVE_LOCATION_NOT_SHARING", HttpStatus.CONFLICT);
  }

  @Test
  @DisplayName("the owner can share and is visible to members")
  void ownerCanShare() {
    share(ownerId, 30);
    ping(ownerId, at(16.05, 108.2));
    assertThat(service.snapshot(alice, tripId).members())
        .extracting(m -> m.userId())
        .containsExactly(ownerId);
  }

  // ------------------------------------------------------------------ AC-6

  @Test
  @DisplayName("a cancelled trip cannot start sharing, send positions or set a meetup")
  void cancelledTrip() {
    trip.setStatus(TripStatus.CANCELLED);
    assertCode(() -> share(alice, 60), "TRIP_NOT_ACTIVE", HttpStatus.CONFLICT);
    assertCode(() -> ping(alice, at(16.0, 108.0)), "TRIP_NOT_ACTIVE", HttpStatus.CONFLICT);
    assertCode(
        () -> service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, null, null)),
        "TRIP_NOT_ACTIVE",
        HttpStatus.CONFLICT);
  }

  // ------------------------------------------------------------------ AC-7

  @Test
  @DisplayName("out-of-range or non-finite values are refused")
  void validation() {
    share(alice, 60);
    List<PositionRequest> bad =
        List.of(
            new PositionRequest(91.0, 108.0, null, null, null),
            new PositionRequest(-91.0, 108.0, null, null, null),
            new PositionRequest(16.0, 181.0, null, null, null),
            new PositionRequest(16.0, -181.0, null, null, null),
            new PositionRequest(Double.NaN, 108.0, null, null, null),
            new PositionRequest(16.0, Double.POSITIVE_INFINITY, null, null, null),
            new PositionRequest(null, 108.0, null, null, null),
            new PositionRequest(16.0, 108.0, -1.0, null, null),
            new PositionRequest(16.0, 108.0, 5001.0, null, null),
            new PositionRequest(16.0, 108.0, null, -0.1, null),
            new PositionRequest(16.0, 108.0, null, 100.1, null),
            new PositionRequest(16.0, 108.0, null, null, 360.1),
            new PositionRequest(16.0, 108.0, null, null, -1.0));
    for (PositionRequest request : bad) {
      assertCode(() -> ping(alice, request), "INVALID_COORDINATES", HttpStatus.UNPROCESSABLE_ENTITY);
    }
    assertCode(() -> service.updatePosition(alice, tripId, null), "INVALID_COORDINATES", HttpStatus.UNPROCESSABLE_ENTITY);
    assertThat(store.position(tripId, alice)).isEmpty();
  }

  @Test
  @DisplayName("positions arriving faster than every 2 s are refused")
  void rateLimit() {
    share(alice, 60);
    ping(alice, at(16.0, 108.0));
    assertCode(() -> ping(alice, at(16.1, 108.1)), "LIVE_LOCATION_RATE_LIMITED", HttpStatus.TOO_MANY_REQUESTS);

    clock.advance(Duration.ofSeconds(3));
    ping(alice, at(16.2, 108.2));
    assertThat(store.position(tripId, alice).orElseThrow().lat()).isEqualTo(16.2);
  }

  // ------------------------------------------------------------------ AC-8

  @Test
  @DisplayName("when the feature is off every operation says FEATURE_DISABLED")
  void featureFlag() {
    enabled = false;
    List<Runnable> calls =
        List.of(
            () -> service.startSharing(alice, tripId, 60),
            () -> service.stopSharing(alice, tripId),
            () -> service.updatePosition(alice, tripId, at(16.0, 108.0)),
            () -> service.snapshot(alice, tripId),
            () -> service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, null, null)),
            () -> service.clearMeetup(alice, tripId));
    for (Runnable call : calls) {
      assertCode(call, "FEATURE_DISABLED", HttpStatus.NOT_FOUND);
    }
  }

  // ------------------------------------------------------------------ AC-9

  @Test
  @DisplayName("each meetup gets a new server-made id; defaults and cleaning are applied")
  void meetup() {
    MeetupResponse first =
        service.setMeetup(alice, tripId, new MeetupRequest(16.06, 108.21, "  Cổng \n Chợ\tHàn  ", null));
    assertThat(first.id()).isNotNull();
    assertThat(first.travelMode()).isEqualTo("moto");
    assertThat(first.label()).isEqualTo("Cổng Chợ Hàn");
    assertThat(first.setByUserId()).isEqualTo(alice);
    assertThat(first.expiresAt()).isEqualTo(START.plus(Duration.ofHours(2)));

    clock.advance(Duration.ofSeconds(5));
    MeetupResponse second =
        service.setMeetup(bob, tripId, new MeetupRequest(16.07, 108.22, "x".repeat(100), "WALK"));
    assertThat(second.id()).isNotEqualTo(first.id());
    assertThat(second.travelMode()).isEqualTo("walk");
    assertThat(second.label()).hasSize(60);
    assertThat(service.snapshot(alice, tripId).meetup().id()).isEqualTo(second.id());
  }

  @Test
  @DisplayName("blank labels become null and bad travel modes or coordinates are refused")
  void meetupValidation() {
    assertThat(service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, "   ", null)).label())
        .isNull();
    assertCode(
        () -> service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, null, "plane")),
        "INVALID_TRAVEL_MODE",
        HttpStatus.UNPROCESSABLE_ENTITY);
    assertCode(
        () -> service.setMeetup(alice, tripId, new MeetupRequest(95.0, 108.0, null, null)),
        "INVALID_COORDINATES",
        HttpStatus.UNPROCESSABLE_ENTITY);
  }

  @Test
  @DisplayName("clearing removes the meetup, and it expires after two hours")
  void meetupClearAndExpiry() {
    service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, null, null));
    service.clearMeetup(bob, tripId);
    assertThat(service.snapshot(alice, tripId).meetup()).isNull();

    service.setMeetup(alice, tripId, new MeetupRequest(16.0, 108.0, null, null));
    clock.advance(Duration.ofHours(2).plusSeconds(1));
    assertThat(service.snapshot(alice, tripId).meetup()).isNull();
  }

  // --------------------------------------------------------- snapshot shape

  @Test
  @DisplayName("snapshot orders members by id, reports self and keeps speed and heading")
  void snapshotShape() {
    share(bob, 30);
    ping(bob, at(16.1, 108.1));
    share(alice, 60);
    ping(alice, new PositionRequest(16.2, 108.2, null, null, null));

    SnapshotResponse snapshot = service.snapshot(alice, tripId);
    assertThat(snapshot.serverTime()).isEqualTo(START);
    assertThat(snapshot.members()).hasSize(2);
    List<String> ids = snapshot.members().stream().map(m -> m.userId().toString()).toList();
    assertThat(ids).isSorted();
    var bobEntry = snapshot.members().stream().filter(m -> m.userId().equals(bob)).findFirst().orElseThrow();
    assertThat(bobEntry.speedMps()).isEqualTo(1.3);
    assertThat(bobEntry.headingDeg()).isEqualTo(215.0);
    assertThat(bobEntry.sharingUntil()).isEqualTo(START.plus(Duration.ofMinutes(30)));
    var aliceEntry = snapshot.members().stream().filter(m -> m.userId().equals(alice)).findFirst().orElseThrow();
    assertThat(aliceEntry.speedMps()).isNull();
    assertThat(snapshot.self().sharing()).isTrue();
    assertThat(snapshot.self().sharingUntil()).isEqualTo(START.plus(Duration.ofMinutes(60)));
  }

  @Test
  @DisplayName("someone who shares but has not sent a position yet is not listed")
  void noPositionYet() {
    share(alice, 60);
    assertThat(service.snapshot(bob, tripId).members()).isEmpty();
  }

  @Test
  @DisplayName("the snapshot carries travel data only when there is a flag and someone sharing")
  void snapshotCarriesTravel() {
    assertThat(service.snapshot(bob, tripId).travel()).isNull();

    service.setMeetup(bob, tripId, new MeetupRequest(16.0678, 108.2247, "Cho Han", "walk"));
    assertThat(service.snapshot(bob, tripId).travel()).isNull();

    share(alice, 60);
    ping(alice, at(16.0614, 108.2272));
    // Sharing is not enough: nothing is computed until she says she is coming.
    assertThat(service.snapshot(bob, tripId).travel()).isNull();
    UUID meetupId = service.snapshot(bob, tripId).meetup().id();
    service.answerMeetup(
        alice, tripId, new LiveLocationDtos.MeetupAnswerRequest(meetupId, true));
    var travel = service.snapshot(bob, tripId).travel();
    assertThat(travel).isNotNull();
    assertThat(travel.mode()).isEqualTo("walk");
    assertThat(travel.members()).hasSize(1);
    assertThat(travel.members().get(0).userId()).isEqualTo(alice);
    assertThat(travel.members().get(0).source()).isEqualTo("ROUTE");
  }

  // ------------------------------------------------------------ resilience

  @Test
  @DisplayName("a Redis failure becomes one safe 503 error")
  void storeFailure() {
    LiveLocationStore broken = mock(LiveLocationStore.class);
    when(broken.sharing(any())).thenThrow(new RedisConnectionFailureException("down"));
    LiveLocationService failing =
        new LiveLocationService(
            broken, new LiveLocationProperties(true, true),
            tripRepository,
            memberRepository,
            collaboration,
            routeEta,
            clock);

    assertThatThrownBy(() -> failing.snapshot(alice, tripId))
        .isInstanceOfSatisfying(
            TripServiceException.class,
            e -> {
              assertThat(e.code()).isEqualTo("LIVE_LOCATION_UNAVAILABLE");
              assertThat(e.status()).isEqualTo(HttpStatus.SERVICE_UNAVAILABLE);
            });
  }

  // ------------------------------------------------------------------ AC-5

  @Test
  @DisplayName("no coordinate ever appears in the logs, including on failure paths")
  void coordinatesAreNeverLogged() {
    share(alice, 60);
    ping(alice, at(16.123456, 108.654321));
    service.snapshot(bob, tripId);
    service.setMeetup(alice, tripId, new MeetupRequest(16.222222, 108.333333, "label", null));
    service.snapshot(bob, tripId);
    try {
      ping(alice, at(16.123456, 108.654321));
    } catch (TripServiceException expected) {
      // rate limited on purpose
    }

    LiveLocationStore broken = mock(LiveLocationStore.class);
    when(broken.sharing(any())).thenThrow(new RedisConnectionFailureException("down"));
    LiveLocationService failing =
        new LiveLocationService(
            broken, new LiveLocationProperties(true, true),
            tripRepository,
            memberRepository,
            collaboration,
            routeEta,
            clock);
    try {
      failing.snapshot(bob, tripId);
    } catch (TripServiceException expected) {
      // store failure on purpose
    }

    for (ILoggingEvent event : logs.list) {
      String text = event.getFormattedMessage();
      assertThat(text).doesNotContain("16.1234", "108.6543", "16.2222", "108.3333");
    }
  }
}
