package fu.tripsense.tripservice.partner.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.partner.dto.UpdateBookingTripLinkRequest;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;

@ExtendWith(MockitoExtension.class)
class TripBookingLinkSupportTest {

  @Mock private JdbcTemplate jdbcTemplate;
  @InjectMocks private TripBookingLinkSupport support;

  @Test
  void validateTripIdForCreate_allowsOwnedOrMemberTripAndRejectsStranger() {
    UUID userId = UUID.randomUUID();
    UUID ownedTripId = UUID.randomUUID();
    UUID strangerTripId = UUID.randomUUID();

    assertThat(support.validateTripIdForCreate(userId, null)).isNull();

    when(jdbcTemplate.queryForObject(anyString(), eq(Integer.class), eq(ownedTripId), eq(userId), eq(userId)))
        .thenReturn(1);
    assertThat(support.validateTripIdForCreate(userId, ownedTripId)).isEqualTo(ownedTripId);

    when(jdbcTemplate.queryForObject(anyString(), eq(Integer.class), eq(strangerTripId), eq(userId), eq(userId)))
        .thenReturn(0);
    assertThatThrownBy(() -> support.validateTripIdForCreate(userId, strangerTripId))
        .isInstanceOf(TripServiceException.class)
        .satisfies(ex -> assertThat(((TripServiceException) ex).status()).isEqualTo(HttpStatus.NOT_FOUND));
  }

  @Test
  void resolveTripLinkUpdate_handlesLinkAndUnlinkModes() {
    UUID userId = UUID.randomUUID();
    UUID tripId = UUID.randomUUID();

    when(jdbcTemplate.queryForObject(anyString(), eq(Integer.class), eq(tripId), eq(userId), eq(userId)))
        .thenReturn(1);

    var linked = support.resolveTripLinkUpdate(userId, new UpdateBookingTripLinkRequest(tripId, "LINK"));
    assertThat(linked.tripId()).isEqualTo(tripId);
    assertThat(linked.tripLinkStatus()).isEqualTo(TripBookingLinkSupport.LINK_STATUS_LINKED);

    var unlinked = support.resolveTripLinkUpdate(userId, new UpdateBookingTripLinkRequest(null, "UNLINK"));
    assertThat(unlinked.tripId()).isNull();
    assertThat(unlinked.tripLinkStatus()).isEqualTo(TripBookingLinkSupport.LINK_STATUS_UNLINKED);

    assertThatThrownBy(() -> support.resolveTripLinkUpdate(userId, new UpdateBookingTripLinkRequest(null, "LINK")))
        .isInstanceOf(TripServiceException.class)
        .satisfies(ex -> assertThat(((TripServiceException) ex).status()).isEqualTo(HttpStatus.BAD_REQUEST));
  }

  @Test
  void resolveBusinessLocation_extractsDestinationAndAddressFromSnapshot() {
    UUID businessId = UUID.randomUUID();
    when(jdbcTemplate.queryForList(anyString(), any(Object[].class)))
        .thenReturn(List.of(Map.of("destination", "Đà Nẵng", "address", "112 Võ Nguyên Giáp")));

    var location = support.resolveBusinessLocation(businessId);
    assertThat(location.destination()).isEqualTo("Đà Nẵng");
    assertThat(location.address()).isEqualTo("112 Võ Nguyên Giáp");
  }
}
