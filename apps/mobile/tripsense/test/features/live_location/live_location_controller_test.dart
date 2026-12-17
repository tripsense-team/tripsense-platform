import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/live_location/data/live_location_repository_impl.dart';
import 'package:trip/features/live_location/data/position_source.dart';
import 'package:trip/features/live_location/domain/live_location.dart';
import 'package:trip/features/live_location/presentation/live_location_controller.dart';

import '../../support/fake_live_location.dart';

const _trip = 't1';

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeLiveLocationRepository repo;
  late FakePositionSource positions;
  late ProviderContainer container;

  LiveLocationState current() =>
      container.read(liveLocationControllerProvider(_trip));
  LiveLocationController controller() =>
      container.read(liveLocationControllerProvider(_trip).notifier);

  Future<void> boot([LiveSnapshot? snapshot]) async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeLiveLocationRepository(snapshot);
    positions = FakePositionSource();
    container = ProviderContainer(
      overrides: [
        liveLocationRepositoryProvider.overrideWithValue(repo),
        positionSourceProvider.overrideWithValue(positions),
        signedInUserIdProvider.overrideWithValue('u1'),
      ],
    );
    addTearDown(container.dispose);
    container.listen(liveLocationControllerProvider(_trip), (_, _) {});
    await _settle();
  }

  test('loads the snapshot when it starts', () async {
    await boot(liveSnapshot(members: [liveMember('u2')]));
    expect(current().loading, isFalse);
    expect(current().snapshot?.members, hasLength(1));
    expect(current().error, isNull);
    expect(current().history['u2'], hasLength(1));
  });

  for (final fails in [false, true]) {
    test('leaving while a refresh is in flight is safe '
        '(${fails ? 'request fails' : 'request succeeds'})', () async {
      SharedPreferences.setMockInitialValues({});
      final gate = Completer<void>();
      repo = FakeLiveLocationRepository()
        ..snapshotGate = gate
        ..snapshotError = fails
            ? const AppFailure(type: AppFailureType.network)
            : null;
      container = ProviderContainer(
        overrides: [
          liveLocationRepositoryProvider.overrideWithValue(repo),
          positionSourceProvider.overrideWithValue(FakePositionSource()),
          signedInUserIdProvider.overrideWithValue('u1'),
        ],
      );
      container.listen(liveLocationControllerProvider(_trip), (_, _) {});
      final notifier = controller();
      final inFlight = notifier.refresh();
      await _settle();
      container.dispose();
      gate.complete();
      await expectLater(inFlight, completes);
      await _settle();
    });
  }

  test('a failure is kept, and "feature disabled" is recognised', () async {
    SharedPreferences.setMockInitialValues({});
    repo = FakeLiveLocationRepository()
      ..snapshotError = const LiveLocationFailure(
        type: AppFailureType.notFound,
        code: 'FEATURE_DISABLED',
      );
    positions = FakePositionSource();
    container = ProviderContainer(
      overrides: [
        liveLocationRepositoryProvider.overrideWithValue(repo),
        positionSourceProvider.overrideWithValue(positions),
        signedInUserIdProvider.overrideWithValue('u1'),
      ],
    );
    addTearDown(container.dispose);
    container.listen(liveLocationControllerProvider(_trip), (_, _) {});
    await _settle();
    expect(current().featureDisabled, isTrue);
    expect(current().loading, isFalse);
    expect(current().snapshot, isNull);
  });

  group('sharing', () {
    test(
      'refuses to start when location access is not granted, and says why',
      () async {
        await boot();
        for (final (access, status) in [
          (LocationAccess.denied, SenderStatus.denied),
          (LocationAccess.deniedForever, SenderStatus.deniedForever),
          (LocationAccess.serviceOff, SenderStatus.serviceOff),
        ]) {
          positions.access = access;
          expect(await controller().startSharing(60), isFalse);
          expect(current().sender, status);
        }
        expect(repo.started, isEmpty);
        expect(positions.watchCalls, 0);
      },
    );

    test('starts, watches the position and sends it', () async {
      await boot();
      expect(await controller().startSharing(30), isTrue);
      await _settle();

      expect(repo.started, [30]);
      expect(current().sharing, isTrue);
      expect(current().sender, SenderStatus.watching);
      expect(positions.watchCalls, 1);

      await positions.emit(16.05, 108.2, speed: 1.2);
      expect(repo.sent, hasLength(1));
      expect(repo.sent.single.lat, 16.05);
      expect(repo.sent.single.speedMps, 1.2);
    });

    test('sends at most once every 5 seconds', () async {
      await boot();
      await controller().startSharing(60);
      await _settle();
      await positions.emit(16.05, 108.2);
      await positions.emit(16.06, 108.2);
      await positions.emit(16.07, 108.2);
      expect(repo.sent, hasLength(1));
    });

    test('stopping ends sending for good', () async {
      await boot();
      await controller().startSharing(60);
      await _settle();
      await controller().stopSharing();
      await _settle();

      expect(repo.stops, 1);
      expect(current().sharing, isFalse);
      expect(current().sender, SenderStatus.idle);
      await positions.emit(16.05, 108.2);
      expect(repo.sent, isEmpty);
    });

    test(
      'going to the background pauses sending; coming back resumes it',
      () async {
        await boot();
        await controller().startSharing(60);
        await _settle();
        expect(positions.watchCalls, 1);

        controller().setForeground(false);
        await _settle();
        expect(current().sender, SenderStatus.idle);
        await positions.emit(16.05, 108.2);
        expect(repo.sent, isEmpty);

        controller().setForeground(true);
        await _settle();
        expect(current().sender, SenderStatus.watching);
        expect(positions.watchCalls, 2);
      },
    );

    test('when the server says the session is over, sending stops', () async {
      await boot();
      await controller().startSharing(60);
      await _settle();
      repo
        ..sendError = const LiveLocationFailure(
          type: AppFailureType.conflict,
          code: 'LIVE_LOCATION_NOT_SHARING',
        )
        ..replace(sharing: false);

      await positions.emit(16.05, 108.2);
      await _settle();

      expect(current().sharing, isFalse);
      expect(current().sender, SenderStatus.idle);
    });

    test('other send failures are ignored', () async {
      await boot();
      await controller().startSharing(60);
      await _settle();
      repo.sendError = const AppFailure(type: AppFailureType.network);
      await positions.emit(16.05, 108.2);
      await _settle();
      expect(current().sharing, isTrue);
      expect(current().sender, SenderStatus.watching);
    });
  });

  group('flag', () {
    test('plants and removes a flag through the repository', () async {
      await boot();
      await controller().plantFlag(
        lat: 16.06,
        lng: 108.21,
        mode: TravelMode.walk,
        label: 'Cho Han',
      );
      expect(repo.planted.single.mode, TravelMode.walk);
      expect(current().snapshot?.meetup?.label, 'Cho Han');

      await controller().removeFlag();
      expect(repo.cleared, 1);
      expect(current().snapshot?.meetup, isNull);
    });

    test('a flag already there on the first look is not announced', () async {
      await boot(
        liveSnapshot(
          meetup: liveMeetup(id: 'old', by: 'u2'),
        ),
      );
      expect(current().announcement, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('live_meetup_seen_$_trip'), 'old');
    });

    test('a new flag from someone else is announced once', () async {
      await boot(
        liveSnapshot(
          meetup: liveMeetup(id: 'old', by: 'u2'),
        ),
      );
      repo.replace(
        meetup: liveMeetup(id: 'new', by: 'u2', label: 'Gate'),
      );
      await controller().refresh();
      expect(current().announcement?.id, 'new');

      controller().dismissAnnouncement();
      await controller().refresh();
      expect(current().announcement, isNull);
    });

    test('your own flag and a removed flag are not announced', () async {
      await boot();
      await controller().plantFlag(
        lat: 16.06,
        lng: 108.21,
        mode: TravelMode.moto,
      );
      expect(current().announcement, isNull);

      repo.replace(
        meetup: liveMeetup(id: 'x', by: 'u2'),
      );
      await controller().refresh();
      expect(current().announcement?.id, 'x');
      repo.replace(meetup: null);
      await controller().refresh();
      expect(current().announcement, isNull);
    });
  });
}
