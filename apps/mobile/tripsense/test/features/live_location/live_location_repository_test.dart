import 'package:flutter_test/flutter_test.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/live_location/data/live_location_repository_impl.dart';
import 'package:trip/features/live_location/domain/live_location.dart';

import '../../support/fake_http_adapter.dart';

const _trip = 'trip-1';
const _base = '/api/trips/trip-1/live-location';

Map<String, Object?> _snapshotJson() => {
  'success': true,
  'data': {
    'serverTime': '2026-12-06T10:00:08Z',
    'members': [
      {
        'userId': 'u1',
        'lat': 16.05,
        'lng': 108.2,
        'accuracyM': 12.5,
        'speedMps': 1.3,
        'headingDeg': 215,
        'updatedAt': '2026-12-06T10:00:00Z',
        'sharingUntil': '2026-12-06T11:00:00Z',
        'stale': false,
      },
      {'userId': 'broken'},
      'junk',
    ],
    'self': {'sharing': true, 'sharingUntil': '2026-12-06T11:00:00Z'},
    'meetup': {
      'id': 'm1',
      'lat': 16.06,
      'lng': 108.21,
      'label': ' Cho Han ',
      'travelMode': 'walk',
      'setByUserId': 'u2',
      'setAt': '2026-12-06T10:00:02Z',
      'expiresAt': '2026-12-06T12:00:00Z',
    },
    'travel': {
      'mode': 'walk',
      'computedAt': '2026-12-06T10:00:00Z',
      'members': [
        {
          'userId': 'u1',
          'distanceM': 1100.4,
          'durationS': 908.9,
          'source': 'ROUTE',
        },
        {
          'userId': 'u2',
          'distanceM': 50,
          'durationS': 40,
          'source': 'ESTIMATE',
        },
        {'userId': 'bad'},
      ],
    },
  },
};

void main() {
  late FakeHttpAdapter adapter;
  late LiveLocationRepositoryImpl repo;
  late (int, Object?) Function(String key) answer;

  setUp(() {
    answer = (_) => (200, {'success': true, 'data': <String, Object?>{}});
    adapter = FakeHttpAdapter((o) => answer('${o.method} ${o.path}'));
    repo = LiveLocationRepositoryImpl(dioWith(adapter));
  });

  test('reads the snapshot, skipping rows it cannot understand', () async {
    answer = (_) => (200, _snapshotJson());
    final snapshot = await repo.snapshot(_trip);

    expect(adapter.requests.single.path, _base);
    expect(snapshot.members, hasLength(1));
    final member = snapshot.members.single;
    expect(member.userId, 'u1');
    expect(member.speedMps, 1.3);
    expect(member.headingDeg, 215);
    expect(snapshot.self.sharing, isTrue);
    expect(snapshot.meetup?.label, 'Cho Han');
    expect(snapshot.meetup?.travelMode, TravelMode.walk);
    expect(snapshot.travel?.mode, TravelMode.walk);
    expect(snapshot.travel?.members, hasLength(2));
    expect(snapshot.travel?.members.first.isRoute, isTrue);
    expect(snapshot.travel?.members.last.isRoute, isFalse);
  });

  test(
    'copes with a snapshot that has no flag, travel or self block',
    () async {
      answer = (_) => (
        200,
        {
          'data': {
            'serverTime': '2026-12-06T10:00:00Z',
            'members': <Object?>[],
          },
        },
      );
      final snapshot = await repo.snapshot(_trip);
      expect(snapshot.members, isEmpty);
      expect(snapshot.self.sharing, isFalse);
      expect(snapshot.meetup, isNull);
      expect(snapshot.travel, isNull);
    },
  );

  test('starts sharing with the chosen duration', () async {
    answer = (_) => (
      200,
      {
        'data': {
          'sharing': true,
          'expiresAt': '2026-12-06T10:30:00Z',
          'serverTime': '2026-12-06T10:00:00Z',
        },
      },
    );
    final grant = await repo.startSharing(_trip, 30);
    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '$_base/sharing');
    expect(request.data, {'durationMinutes': 30});
    expect(grant.expiresAt, DateTime.utc(2026, 12, 6, 10, 30));
  });

  test('reads who is coming and sends your own answer', () async {
    final json = _snapshotJson();
    final meetup = (json['data']! as Map)['meetup'] as Map;
    meetup['goingUserIds'] = ['u2'];
    meetup['declinedUserIds'] = ['u3'];
    answer = (key) => key.startsWith('GET') ? (200, json) : (200, null);
    final flag = (await repo.snapshot(_trip)).meetup!;
    expect(flag.answerOf('u1'), FlagAnswer.pending);
    expect(flag.answerOf('u2'), FlagAnswer.going);
    expect(flag.answerOf('u3'), FlagAnswer.declined);

    await repo.answerMeetup(_trip, meetupId: 'm1', going: true);
    final request = adapter.requests.last;
    expect(request.method, 'PUT');
    expect(request.path, '$_base/meetup/response');
    expect(request.data, {'meetupId': 'm1', 'going': true});
  });

  test('stops sharing with DELETE', () async {
    answer = (_) => (204, null);
    await repo.stopSharing(_trip);
    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '$_base/sharing');
  });

  test('sends only the numbers the device has, and never a user id', () async {
    answer = (_) => (204, null);
    await repo.sendPosition(
      _trip,
      const PositionReport(lat: 16.05, lng: 108.2, accuracyM: 10),
    );
    final data = adapter.requests.single.data as Map;
    expect(data, {'lat': 16.05, 'lng': 108.2, 'accuracyM': 10.0});
    expect(data.containsKey('userId'), isFalse);
    expect(data.containsKey('speedMps'), isFalse);
  });

  test(
    'plants a flag with its mode and trimmed label, and removes it',
    () async {
      answer = (key) => key.startsWith('PUT')
          ? (
              200,
              {
                'data': _snapshotJson()['data'] is Map
                    ? (_snapshotJson()['data'] as Map)['meetup']
                    : null,
              },
            )
          : (204, null);
      final meetup = await repo.setMeetup(
        _trip,
        lat: 16.06,
        lng: 108.21,
        mode: TravelMode.car,
        label: '  Cho Han ',
      );
      final request = adapter.requests.single;
      expect(request.path, '$_base/meetup');
      expect(request.data, {
        'lat': 16.06,
        'lng': 108.21,
        'travelMode': 'car',
        'label': 'Cho Han',
      });
      expect(meetup.id, 'm1');

      await repo.setMeetup(
        _trip,
        lat: 1,
        lng: 2,
        mode: TravelMode.moto,
        label: '   ',
      );
      expect((adapter.requests.last.data as Map).containsKey('label'), isFalse);

      await repo.clearMeetup(_trip);
      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.path, '$_base/meetup');
    },
  );

  test('keeps the server error code on failures', () async {
    answer = (_) => (404, {'code': 'FEATURE_DISABLED', 'message': 'off'});
    await expectLater(
      repo.snapshot(_trip),
      throwsA(
        isA<LiveLocationFailure>()
            .having((f) => f.featureDisabled, 'featureDisabled', isTrue)
            .having((f) => f.type, 'type', AppFailureType.notFound),
      ),
    );

    answer = (_) =>
        (409, {'code': 'LIVE_LOCATION_NOT_SHARING', 'message': 'no'});
    await expectLater(
      repo.sendPosition(_trip, const PositionReport(lat: 1, lng: 2)),
      throwsA(
        isA<LiveLocationFailure>().having(
          (f) => f.notSharing,
          'notSharing',
          isTrue,
        ),
      ),
    );

    answer = (_) => (429, {'code': 'LIVE_LOCATION_RATE_LIMITED'});
    await expectLater(
      repo.sendPosition(_trip, const PositionReport(lat: 1, lng: 2)),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.type,
          'type',
          AppFailureType.rateLimited,
        ),
      ),
    );
  });

  test('a body without data is an error, not a crash', () async {
    answer = (_) => (200, {'success': true});
    await expectLater(repo.snapshot(_trip), throwsA(isA<AppFailure>()));
  });

  test('encodes the trip id in the path', () async {
    answer = (_) => (200, _snapshotJson());
    await repo.snapshot('a/b?c');
    expect(adapter.requests.single.path, '/api/trips/a%2Fb%3Fc/live-location');
  });
}
