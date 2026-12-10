import 'live_location.dart';

/// Group live location of a trip (trip-service through the gateway).
abstract interface class LiveLocationRepository {
  Future<LiveSnapshot> snapshot(String tripId);

  /// The routes of the sharing members to the flag; empty when there is none.
  Future<LiveRoutes> routes(String tripId);

  Future<SharingGrant> startSharing(String tripId, int minutes);

  Future<void> stopSharing(String tripId);

  Future<void> sendPosition(String tripId, PositionReport report);

  Future<LiveMeetup> setMeetup(
    String tripId, {
    required double lat,
    required double lng,
    required TravelMode mode,
    String? label,
  });

  /// Says whether you are coming to the flag [meetupId].
  Future<void> answerMeetup(
    String tripId, {
    required String meetupId,
    required bool going,
  });

  Future<void> clearMeetup(String tripId);
}
