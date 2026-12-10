package fu.tripsense.tripservice.livelocation;

import fu.tripsense.tripservice.exception.TripServiceException;
import org.springframework.http.HttpStatus;

/** Errors of the group live-location feature (new codes and statuses only). */
public class LiveLocationException extends TripServiceException {

  public LiveLocationException(String code, String message, HttpStatus status) {
    super(code, message, status);
  }

  public static LiveLocationException disabled() {
    return new LiveLocationException(
        "FEATURE_DISABLED", "Live location is not available", HttpStatus.NOT_FOUND);
  }

  public static LiveLocationException notSharing() {
    return new LiveLocationException(
        "LIVE_LOCATION_NOT_SHARING",
        "Location sharing is not active for this trip",
        HttpStatus.CONFLICT);
  }

  public static LiveLocationException tripNotActive() {
    return new LiveLocationException(
        "TRIP_NOT_ACTIVE", "This trip is not active", HttpStatus.CONFLICT);
  }

  public static LiveLocationException invalidCoordinates() {
    return new LiveLocationException(
        "INVALID_COORDINATES", "Location values are out of range", HttpStatus.UNPROCESSABLE_ENTITY);
  }

  public static LiveLocationException meetupChanged() {
    return new LiveLocationException(
        "MEETUP_CHANGED", "The meetup flag has changed", HttpStatus.CONFLICT);
  }

  public static LiveLocationException invalidAnswer() {
    return new LiveLocationException(
        "INVALID_MEETUP_ANSWER", "meetupId and going are required", HttpStatus.UNPROCESSABLE_ENTITY);
  }

  public static LiveLocationException invalidDuration() {
    return new LiveLocationException(
        "INVALID_DURATION",
        "Sharing duration must be 15, 30 or 60 minutes",
        HttpStatus.UNPROCESSABLE_ENTITY);
  }

  public static LiveLocationException invalidTravelMode() {
    return new LiveLocationException(
        "INVALID_TRAVEL_MODE",
        "Travel mode must be walk, moto or car",
        HttpStatus.UNPROCESSABLE_ENTITY);
  }

  public static LiveLocationException rateLimited() {
    return new LiveLocationException(
        "LIVE_LOCATION_RATE_LIMITED",
        "Location updates are too frequent",
        HttpStatus.TOO_MANY_REQUESTS);
  }

  public static LiveLocationException unavailable() {
    return new LiveLocationException(
        "LIVE_LOCATION_UNAVAILABLE",
        "Live location is temporarily unavailable",
        HttpStatus.SERVICE_UNAVAILABLE);
  }
}
