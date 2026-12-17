import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip/features/trips/data/trips_repository_impl.dart';
import 'package:trip/features/trips/domain/trips.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late TripsRepositoryImpl repo;

  setUp(() {
    adapter = FakeHttpAdapter((o) {
      final key = '${o.method} ${o.path}';
      return switch (key) {
        'PUT /api/trips/t1/itinerary/days/d1/items/reorder' => (
          200,
          {
            'data': {
              'id': 'd1',
              'date': '2026-12-24',
              'dayNumber': 1,
              'version': 5,
              'items': [
                {'id': 'b', 'title': 'B', 'type': 'PLACE'},
                {'id': 'a', 'title': 'A', 'type': 'MEAL'},
              ],
            },
          },
        ),
        'GET /api/trips/t1/places' => (
          200,
          {
            'data': {
              'content': [
                {
                  'placeRef': 'p1',
                  'placeNameSnapshot': 'My Khe Beach',
                  'placeAddressSnapshot': 'Son Tra',
                  'latSnapshot': 16.06,
                  'lngSnapshot': 108.24,
                },
              ],
            },
          },
        ),
        'PUT /api/trips/t1/places/p1' => (200, {'data': <String, Object?>{}}),
        'DELETE /api/trips/t1/places/p1' => (204, null),
        'POST /api/trips/place-memberships:batch' => (
          200,
          {
            'data': {
              'items': [
                {
                  'placeRef': 'p1',
                  'added': true,
                  'tripIds': ['t1', 't2'],
                },
                {'placeRef': 'p2', 'added': false, 'tripIds': <String>[]},
              ],
            },
          },
        ),
        _ => (404, {'success': false}),
      };
    });
    repo = TripsRepositoryImpl(dioWith(adapter));
  });

  test('reorderItems sends the order and the day version', () async {
    const day = ItineraryDay(
      id: 'd1',
      date: '2026-12-24',
      dayNumber: 1,
      version: 4,
      items: [],
    );
    final result = await repo.reorderItems('t1', day, [
      'b',
      'a',
    ], expectedTripRevision: 9);

    final body = adapter.requests.single.data as Map;
    expect(body['orderedItemIds'], ['b', 'a']);
    expect(body['version'], 4);
    expect(body['expectedTripRevision'], 9);
    expect(result.version, 5);
    expect([for (final i in result.items) i.id], ['b', 'a']);
  });

  test('places lists the trip places', () async {
    final places = await repo.places('t1');
    expect(places.single.name, 'My Khe Beach');
    expect(places.single.lat, 16.06);
  });

  test('add and remove place hit the place-ref endpoints', () async {
    await repo.addPlace('t1', 'p1');
    await repo.removePlace('t1', 'p1');
    expect(adapter.requests.map((r) => r.method), ['PUT', 'DELETE']);
  });

  test('placeMemberships maps each place to its trips', () async {
    final result = await repo.placeMemberships(['p1', 'p2']);
    expect(result['p1'], ['t1', 't2']);
    expect(result['p2'], isEmpty);
  });

  test('placeMemberships skips the call for an empty list', () async {
    expect(await repo.placeMemberships([]), isEmpty);
    expect(adapter.requests, isEmpty);
  });

  group('parseTripChanges', () {
    test(
      'a connection dropped after the listener left is not an error',
      () async {
        final bytes = StreamController<List<int>>();
        final sub = parseTripChanges(bytes.stream).listen((_) {});
        await Future<void>.delayed(Duration.zero);
        final cancelled = sub.cancel();
        bytes.addError(Exception('Connection closed while receiving data'));
        unawaited(bytes.close());
        await expectLater(cancelled, completes);
      },
    );

    Stream<List<int>> sse(String text) => Stream.value(utf8.encode(text));

    test('yields trip-change events and ignores the rest', () async {
      final events = await parseTripChanges(
        sse(
          'event:trip.connected\ndata:{}\n\n'
          ': heartbeat\n\n'
          'id:8\nevent:trip-change\n'
          'data:{"revision":8,"type":"ITEM_ADDED","actorUserId":"u2"}\n\n'
          'event:trip-change\ndata:not-json\n\n'
          'event:trip-change\ndata:{"revision":9,"type":"ITEM_MOVED"}\n\n',
        ),
      ).toList();

      expect(events.map((e) => e.revision), [8, 9]);
      expect(events.first.type, 'ITEM_ADDED');
      expect(events.first.actorUserId, 'u2');
    });

    test('handles events split across chunks', () async {
      final chunks = Stream.fromIterable([
        utf8.encode('event:trip-change\ndata:{"revi'),
        utf8.encode('sion":3,"type":"TRIP_UPDATED"}\n'),
        utf8.encode('\n'),
      ]);
      final events = await parseTripChanges(chunks).toList();
      expect(events.single.revision, 3);
    });
  });
}
