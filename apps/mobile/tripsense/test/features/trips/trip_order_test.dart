import 'package:flutter_test/flutter_test.dart';
import 'package:trip/features/trips/domain/trips.dart';
import 'package:trip/features/trips/presentation/trip_labels.dart';

Trip _trip(
  String id,
  String start,
  String end, {
  TripDisplayStatus status = TripDisplayStatus.draft,
}) => Trip(
  id: id,
  name: id,
  destinationName: 'Hue',
  startDate: start,
  endDate: end,
  displayStatus: status,
);

void main() {
  test('now first, then soonest upcoming, then most recently finished', () {
    final ordered = tripsInTravelOrder([
      _trip('new-year', '2026-12-31', '2026-12-31'),
      _trip('last-summer', '2026-06-01', '2026-06-04'),
      _trip('now', '2026-12-16', '2026-12-18'),
      _trip('november', '2026-11-10', '2026-11-12'),
      _trip('christmas', '2026-12-24', '2026-12-26'),
      _trip(
        'called-off',
        '2026-12-20',
        '2026-12-21',
        status: TripDisplayStatus.cancelled,
      ),
    ], DateTime(2026, 12, 17));

    expect(ordered.map((t) => t.id), [
      'now',
      'christmas',
      'new-year',
      'called-off',
      'november',
      'last-summer',
    ]);
  });
}
