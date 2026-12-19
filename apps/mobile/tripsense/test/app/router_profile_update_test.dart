import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_router.dart';
import 'package:trip/features/auth/presentation/session_controller.dart';

import '../support/fake_auth_repository.dart';

class _Session extends SessionController {
  @override
  SessionState build() => SessionAuthenticated(travelerUser);
}

void main() {
  // A refresh re-parses the location the router last reported, so one fired
  // by a profile save brought the edit page back right after it was popped.
  test('a profile change does not refresh the router', () async {
    final container = ProviderContainer(
      overrides: [sessionControllerProvider.overrideWith(_Session.new)],
    );
    addTearDown(container.dispose);
    final GoRouter router = container.read(appRouterProvider);
    var refreshes = 0;
    void count() => refreshes++;
    router.routeInformationProvider.addListener(count);
    addTearDown(() => router.routeInformationProvider.removeListener(count));

    container
        .read(sessionControllerProvider.notifier)
        .profileUpdated(displayName: 'New name');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(refreshes, 0);

    container.read(sessionControllerProvider.notifier).state =
        const SessionUnauthenticated();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(refreshes, greaterThan(0));
  });
}
