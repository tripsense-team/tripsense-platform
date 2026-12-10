package fu.tripsense.tripservice.livelocation;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import fu.tripsense.tripservice.exception.GlobalExceptionHandler;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SelfResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SharingResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SnapshotResponse;
import fu.tripsense.tripservice.security.CurrentUserProvider;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

@ExtendWith(MockitoExtension.class)
class LiveLocationControllerTest {

  @Mock private LiveLocationService service;
  @Mock private CurrentUserProvider currentUserProvider;

  private MockMvc mockMvc;
  private final UUID userId = UUID.randomUUID();
  private final UUID tripId = UUID.randomUUID();
  private final String base = "/api/trips/" + tripId + "/live-location";

  @BeforeEach
  void setUp() {
    lenient().when(currentUserProvider.userId()).thenReturn(userId);
    mockMvc =
        MockMvcBuilders.standaloneSetup(new LiveLocationController(service, currentUserProvider))
            .setControllerAdvice(new GlobalExceptionHandler())
            .build();
  }

  @Test
  @DisplayName("PUT sharing returns the session in the standard envelope, user taken from the JWT")
  void startSharing() throws Exception {
    Instant now = Instant.parse("2026-12-06T10:00:00Z");
    when(service.startSharing(userId, tripId, 30))
        .thenReturn(new SharingResponse(true, now.plusSeconds(1800), now));

    mockMvc
        .perform(
            put(base + "/sharing")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"durationMinutes\":30,\"userId\":\"" + UUID.randomUUID() + "\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.success").value(true))
        .andExpect(jsonPath("$.data.sharing").value(true));
    verify(service).startSharing(userId, tripId, 30);
  }

  @Test
  @DisplayName("PUT sharing works without a body")
  void startSharingWithoutBody() throws Exception {
    Instant now = Instant.parse("2026-12-06T10:00:00Z");
    when(service.startSharing(userId, tripId, null))
        .thenReturn(new SharingResponse(true, now.plusSeconds(3600), now));
    mockMvc.perform(put(base + "/sharing")).andExpect(status().isOk());
  }

  @Test
  @DisplayName("PUT position and DELETE endpoints answer 204")
  void noContentEndpoints() throws Exception {
    mockMvc
        .perform(
            put(base).contentType(MediaType.APPLICATION_JSON).content("{\"lat\":16.0,\"lng\":108.0}"))
        .andExpect(status().isNoContent());
    mockMvc.perform(delete(base + "/sharing")).andExpect(status().isNoContent());
    mockMvc.perform(delete(base + "/meetup")).andExpect(status().isNoContent());
  }

  @Test
  @DisplayName("GET returns members, self and meetup")
  void snapshot() throws Exception {
    Instant now = Instant.parse("2026-12-06T10:00:00Z");
    MeetupResponse meetup =
        new MeetupResponse(UUID.randomUUID(), 16.06, 108.21, "Cong", "moto", userId, now, now.plusSeconds(7200), List.of(userId), List.of());
    when(service.snapshot(userId, tripId))
        .thenReturn(new SnapshotResponse(now, List.of(), new SelfResponse(false, null), meetup, null));

    mockMvc
        .perform(get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.data.members").isArray())
        .andExpect(jsonPath("$.data.self.sharing").value(false))
        .andExpect(jsonPath("$.data.meetup.travelMode").value("moto"));
  }

  @Test
  @DisplayName("feature errors keep their own status and code")
  void errorsKeepCodes() throws Exception {
    doThrow(LiveLocationException.rateLimited()).when(service).updatePosition(eq(userId), eq(tripId), any());
    mockMvc
        .perform(
            put(base).contentType(MediaType.APPLICATION_JSON).content("{\"lat\":16.0,\"lng\":108.0}"))
        .andExpect(status().isTooManyRequests())
        .andExpect(jsonPath("$.code").value("LIVE_LOCATION_RATE_LIMITED"));
  }

  @Test
  @DisplayName("a malformed or non-numeric body is a 422, not a server error")
  void malformedBody() throws Exception {
    mockMvc
        .perform(put(base).contentType(MediaType.APPLICATION_JSON).content("{\"lat\":\"abc\"}"))
        .andExpect(status().isUnprocessableEntity())
        .andExpect(jsonPath("$.code").value("INVALID_COORDINATES"));
    mockMvc
        .perform(put(base).contentType(MediaType.APPLICATION_JSON).content("not json"))
        .andExpect(status().isUnprocessableEntity());
  }
}
