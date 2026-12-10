package fu.tripsense.tripservice.livelocation;

import fu.tripsense.tripservice.dto.response.ApiResponse;
import fu.tripsense.tripservice.dto.response.ErrorResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupAnswerRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.MeetupResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.PositionRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SharingRequest;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SharingResponse;
import fu.tripsense.tripservice.livelocation.LiveLocationDtos.SnapshotResponse;
import fu.tripsense.tripservice.security.CurrentUserProvider;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** Group live location for one trip. The user always comes from the JWT, never from the body. */
@RestController
@RequestMapping("/api/trips/{tripId}/live-location")
@RequiredArgsConstructor
public class LiveLocationController {

  private final LiveLocationService service;
  private final CurrentUserProvider currentUserProvider;

  @PutMapping("/sharing")
  public ApiResponse<SharingResponse> startSharing(
      @PathVariable UUID tripId, @RequestBody(required = false) SharingRequest request) {
    Integer minutes = request == null ? null : request.durationMinutes();
    return ApiResponse.success(
        service.startSharing(currentUserProvider.userId(), tripId, minutes));
  }

  @DeleteMapping("/sharing")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void stopSharing(@PathVariable UUID tripId) {
    service.stopSharing(currentUserProvider.userId(), tripId);
  }

  @PutMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updatePosition(@PathVariable UUID tripId, @RequestBody PositionRequest request) {
    service.updatePosition(currentUserProvider.userId(), tripId, request);
  }

  @GetMapping
  public ApiResponse<SnapshotResponse> snapshot(@PathVariable UUID tripId) {
    return ApiResponse.success(service.snapshot(currentUserProvider.userId(), tripId));
  }

  @PutMapping("/meetup")
  public ApiResponse<MeetupResponse> setMeetup(
      @PathVariable UUID tripId, @RequestBody MeetupRequest request) {
    return ApiResponse.success(service.setMeetup(currentUserProvider.userId(), tripId, request));
  }

  @PutMapping("/meetup/response")
  public ApiResponse<MeetupResponse> answerMeetup(
      @PathVariable UUID tripId, @RequestBody MeetupAnswerRequest request) {
    return ApiResponse.success(
        service.answerMeetup(currentUserProvider.userId(), tripId, request));
  }

  @DeleteMapping("/meetup")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void clearMeetup(@PathVariable UUID tripId) {
    service.clearMeetup(currentUserProvider.userId(), tripId);
  }

  /** A malformed or non-numeric body is a client error, not a server error. */
  @ExceptionHandler(HttpMessageNotReadableException.class)
  ResponseEntity<ErrorResponse> handleUnreadableBody(HttpMessageNotReadableException ex) {
    return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
        .body(ErrorResponse.of("INVALID_COORDINATES", "Location values are not valid"));
  }
}
