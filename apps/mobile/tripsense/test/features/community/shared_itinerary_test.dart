import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip/features/community/data/community_repository_impl.dart';
import 'package:trip/features/trips/domain/trips.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  CommunityRepositoryImpl repoFor(Object? publication) {
    final adapter = FakeHttpAdapter((o) {
      expect(o.path, '/api/social/trip-shares/p1');
      return (
        200,
        {
          'data': {'publication': publication},
        },
      );
    });
    return CommunityRepositoryImpl(dioWith(adapter), Dio());
  }

  test('reads the published days and stops of a trip share', () async {
    final days = (await repoFor({
      'days': [
        {
          'dayNumber': 1,
          'date': null,
          'items': [
            {
              'order': 1,
              'title': 'My Khe',
              'type': 'PLACE',
              'startTime': '08:00:00',
              'endTime': null,
              'placeName': 'Vo Nguyen Giap',
            },
            {'order': 2, 'title': 'Lunch', 'type': 'MEAL'},
          ],
        },
        {'dayNumber': 2, 'items': <Object>[]},
      ],
    }).sharedItinerary('p1')).days;

    expect(days, hasLength(2));
    expect(days!.first.number, 1);
    expect(days.first.stops.first.startTime, '08:00');
    expect(days.first.stops.first.endTime, isNull);
    expect(days.first.stops.first.placeName, 'Vo Nguyen Giap');
    expect(days.first.stops.last.type, ItineraryItemType.meal);
    expect(days.last.stops, isEmpty);
  });

  test('a summary-only share has no itinerary', () async {
    expect((await repoFor(null).sharedItinerary('p1')).days, isNull);
  });

  test('the author republishes with the previewed fingerprint', () async {
    final adapter = FakeHttpAdapter((o) => (200, {'data': <String, Object>{}}));
    await CommunityRepositoryImpl(
      dioWith(adapter),
      Dio(),
    ).republishItinerary('p1', 'abc', 'key-1');
    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/api/social/trip-shares/p1/publication');
    expect(request.headers['Idempotency-Key'], 'key-1');
    expect(request.data, {
      'expectedSnapshotFingerprint': 'abc',
      'consentVersion': 'PUBLIC_TRIP_V1',
    });
  });

}
