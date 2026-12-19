import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/community/data/community_repository_impl.dart';
import 'package:trip/features/community/domain/community.dart';
import 'package:trip/features/community/presentation/community_controllers.dart';
import 'package:trip/features/community/presentation/compose_post_screen.dart';
import 'package:trip/features/community/presentation/post_detail_screen.dart';
import 'package:trip/features/trips/domain/trips.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/test_app.dart';

final _post = SocialPost(
  id: 'p1',
  type: PostType.tripShare,
  author: const PostAuthor(id: 'u1', name: 'An'),
  content: 'Da Nang',
  createdAt: DateTime(2026, 12, 8),
  trip: const SharedTrip(name: 'Weekend', destinationName: 'Da Nang'),
);

class _Repo implements CommunityRepository {
  _Repo({this.sourceTripId});

  final String? sourceTripId;
  List<SharedTripDay>? published;
  Object? createError;
  final created = <String>[];
  final republished = <String>[];
  int feedLoads = 0;

  static const _days = [
    SharedTripDay(
      number: 1,
      stops: [SharedTripStop(title: 'My Khe', type: ItineraryItemType.place)],
    ),
  ];

  @override
  Future<PostsPage> feed({
    FeedFilter filter = FeedFilter.all,
    int page = 0,
    int size = 10,
    String? userId,
  }) async {
    feedLoads++;
    return const PostsPage(items: [], page: 0, hasMore: false);
  }

  @override
  Future<SocialPost> createPost(
    String content,
    List<File> images,
    String idempotencyKey,
  ) async {
    if (createError case final error?) throw error;
    created.add(content);
    return _post;
  }

  @override
  Future<SocialPost> post(String postId) async => _post;

  @override
  Future<List<PostComment>> comments(String postId) async => [];

  @override
  Future<SharedItinerary> sharedItinerary(String postId) async =>
      SharedItinerary(days: published, sourceTripId: sourceTripId);

  @override
  Future<TripSharePreview> previewTripShare(String tripId) async =>
      const TripSharePreview(
        name: 'Weekend',
        destinationName: 'Da Nang',
        dayCount: 1,
        itemCount: 1,
        fingerprint: 'fp-1',
        days: _days,
      );

  @override
  Future<void> republishItinerary(
    String postId,
    String fingerprint,
    String idempotencyKey,
  ) async {
    republished.add('$postId:$fingerprint');
    published = _days;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Repo repo,
  Widget screen, {
  List<File> picked = const [],
}) async {
  final container = ProviderContainer(
    overrides: [
      communityRepositoryProvider.overrideWithValue(repo),
      signedInUserIdProvider.overrideWithValue('u1'),
      imagePickerProvider.overrideWithValue((_) async => picked),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: '/screen',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(),
        routes: [GoRoute(path: 'screen', builder: (_, _) => screen)],
      ),
      GoRoute(path: '/community', builder: (_, _) => const Scaffold()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: buildTripSenseTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  useTallScreen();

  group('new post', () {
    testWidgets('publishes and reloads a feed that was already open', (
      tester,
    ) async {
      final repo = _Repo();
      final container = await _pump(tester, repo, const ComposePostScreen());
      const key = (filter: FeedFilter.all, userId: 'u1');
      final open = container.listen(feedControllerProvider(key), (_, _) {});
      addTearDown(open.close);
      await tester.pumpAndSettle();
      expect(repo.feedLoads, 1);

      await tester.enterText(find.byKey(const Key('compose-text')), 'Hello');
      await tester.tap(find.byKey(const Key('compose-publish')));
      await tester.pumpAndSettle();

      expect(repo.created, ['Hello']);
      expect(repo.feedLoads, 2);
    });

    testWidgets('a failure is shown next to the publish button', (
      tester,
    ) async {
      final repo = _Repo()
        ..createError = const AppFailure(type: AppFailureType.network);
      await _pump(tester, repo, const ComposePostScreen());
      await tester.enterText(find.byKey(const Key('compose-text')), 'Hello');
      await tester.tap(find.byKey(const Key('compose-publish')));
      await tester.pumpAndSettle();

      final error = find.byKey(const Key('compose-error'));
      expect(error, findsOneWidget);
      expect(
        tester.getBottomLeft(error).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('compose-publish'))).dy,
        ),
      );
      expect(
        find.descendant(of: find.byType(ListView), matching: error),
        findsNothing,
      );
    });

    testWidgets('a photo type the server refuses is skipped up front', (
      tester,
    ) async {
      await _pump(
        tester,
        _Repo(),
        const ComposePostScreen(),
        picked: [File('party.gif')],
      );
      await tester.tap(find.byKey(const Key('compose-add-photos')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Only JPG'), findsOneWidget);
      expect(find.byKey(const Key('remove-image-0')), findsNothing);
    });
  });

  group('shared itinerary', () {
    testWidgets('the author publishes a missing itinerary after previewing', (
      tester,
    ) async {
      final repo = _Repo(sourceTripId: 't1');
      await _pump(tester, repo, const PostDetailScreen(postId: 'p1'));
      expect(find.text('Publish the daily itinerary'), findsOneWidget);

      await tester.tap(find.byKey(const Key('post-republish')));
      await tester.pumpAndSettle();
      expect(find.text('My Khe'), findsOneWidget);
      expect(repo.republished, isEmpty);

      await tester.tap(find.byKey(const Key('republish-confirm')));
      await tester.pumpAndSettle();
      expect(repo.republished, ['p1:fp-1']);
      expect(find.text('Update the shared itinerary'), findsOneWidget);
    });

    testWidgets('other travelers get no publish button', (tester) async {
      await _pump(tester, _Repo(), const PostDetailScreen(postId: 'p1'));
      expect(
        find.byKey(const Key('post-itinerary-unavailable')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('post-republish')), findsNothing);
    });
  });
}
