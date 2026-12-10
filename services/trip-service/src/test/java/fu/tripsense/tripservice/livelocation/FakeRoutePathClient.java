package fu.tripsense.tripservice.livelocation;

import fu.tripsense.tripservice.livelocation.RouteMatrixClient.LatLng;
import java.util.ArrayList;
import java.util.List;

/** Records every call and answers a straight two-point route; can be told to fail or find none. */
class FakeRoutePathClient implements RoutePathClient {

  record Call(String profile, LatLng origin, LatLng destination) {}

  final List<Call> calls = new ArrayList<>();
  final List<Integer> headings = new ArrayList<>();
  boolean fail;
  boolean noRoute;
  /** Degrees of longitude between where the traveler stands and where the road starts. */
  double eastOffset;

  @Override
  public RoutePath route(String profile, LatLng origin, LatLng destination, Integer headingDeg) {
    calls.add(new Call(profile, origin, destination));
    headings.add(headingDeg);
    if (fail) {
      throw new IllegalStateException("route service down");
    }
    if (noRoute) {
      return null;
    }
    return new RoutePath(
        1234.0,
        321.0,
        List.of(
            List.of(origin.lng() + eastOffset, origin.lat()),
            List.of(destination.lng() + eastOffset, destination.lat())));
  }
}
