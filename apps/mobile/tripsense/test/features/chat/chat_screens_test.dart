import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/app/routes.dart';
import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/chat/data/chat_repository_impl.dart';
import 'package:trip/features/chat/domain/chat.dart';
import 'package:trip/features/chat/presentation/chat_people_screens.dart';
import 'package:trip/features/chat/presentation/chat_thread_screen.dart';
import 'package:trip/features/chat/presentation/conversations_screen.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_chat_repository.dart';
import '../../support/test_app.dart';

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeChatRepository repo, {
  String initial = Routes.chat,
}) async {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: Routes.chat,
        builder: (_, _) => const Scaffold(body: ConversationsScreen()),
      ),
      GoRoute(path: Routes.chatNew, builder: (_, _) => const NewChatScreen()),
      GoRoute(
        path: Routes.chatBlocked,
        builder: (_, _) => const BlockedUsersScreen(),
      ),
      GoRoute(
        path: Routes.chatThreadPattern,
        builder: (_, state) =>
            ChatThreadScreen(conversationId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
        signedInUserIdProvider.overrideWithValue('u1'),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: buildTripSenseTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  useTallScreen();

  group('conversation list', () {
    testWidgets('shows name, preview and the unread badge', (tester) async {
      final repo = FakeChatRepository()
        ..conversationsData = [
          conversation(unread: 3, last: chatMessage(text: 'See you at 8')),
        ];
      await _pump(tester, repo);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('See you at 8'), findsOneWidget);
      expect(find.byKey(const Key('unread-conv1')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('puts incoming requests in their own section', (tester) async {
      final repo = FakeChatRepository()
        ..conversationsData = [
          conversation(
            id: 'req',
            name: 'Carol',
            state: ConversationState.pending,
            direction: RequestDirection.incoming,
            unread: 1,
          ),
          conversation(),
        ];
      await _pump(tester, repo);
      expect(find.text('Message requests (1)'), findsOneWidget);
      expect(find.text('Carol wants to message you'), findsOneWidget);
    });

    testWidgets('empty state invites to start a conversation', (tester) async {
      final repo = FakeChatRepository()..conversationsData = [];
      await _pump(tester, repo);
      expect(find.textContaining('No conversations yet'), findsOneWidget);
    });

    testWidgets('shows a retryable error', (tester) async {
      final repo = FakeChatRepository()
        ..error = const AppFailure(type: AppFailureType.server);
      await _pump(tester, repo);
      expect(find.text('Try again'), findsOneWidget);
      repo.error = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Bob'), findsOneWidget);
    });
  });

  group('thread', () {
    testWidgets('opens from the list, shows messages and marks them read', (
      tester,
    ) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo);
      await tester.tap(find.byKey(const Key('conversation-conv1')));
      await tester.pumpAndSettle();
      expect(find.text('Hello there'), findsOneWidget);
      expect(repo.reads, ['1']);
    });

    testWidgets('sends a message and shows it right away', (tester) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      await tester.enterText(find.byKey(const Key('composer')), 'On my way');
      await tester.pump();
      await tester.tap(find.byKey(const Key('composer-send')));
      await tester.pumpAndSettle();
      expect(repo.sent, ['On my way']);
      expect(find.text('On my way'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('composer')))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets('ignores a blank message', (tester) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      await tester.enterText(find.byKey(const Key('composer')), '   ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('composer-send')));
      await tester.pumpAndSettle();
      expect(repo.sent, isEmpty);
    });

    testWidgets('a failed send can be retried', (tester) async {
      final repo = FakeChatRepository()
        ..sendError = const AppFailure(type: AppFailureType.network);
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      await tester.enterText(find.byKey(const Key('composer')), 'Hi again');
      await tester.pump();
      await tester.tap(find.byKey(const Key('composer-send')));
      await tester.pumpAndSettle();
      expect(find.text('Not sent. Tap to retry.'), findsOneWidget);

      repo.sendError = null;
      await tester.tap(find.text('Hi again'));
      await tester.pumpAndSettle();
      expect(repo.sent, ['Hi again']);
      expect(find.text('Not sent. Tap to retry.'), findsNothing);
    });

    testWidgets('an incoming request can be accepted', (tester) async {
      final repo = FakeChatRepository()
        ..conversationsData = [
          conversation(
            state: ConversationState.pending,
            direction: RequestDirection.incoming,
          ),
        ];
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      expect(find.byKey(const Key('request-accept')), findsOneWidget);
      expect(find.byKey(const Key('composer')), findsNothing);

      await tester.tap(find.byKey(const Key('request-accept')));
      await tester.pumpAndSettle();
      expect(repo.accepted, ['conv1']);
      expect(find.byKey(const Key('request-accept')), findsNothing);
      expect(find.byKey(const Key('composer')), findsOneWidget);
    });

    testWidgets('an incoming request can be declined', (tester) async {
      final repo = FakeChatRepository()
        ..conversationsData = [
          conversation(
            state: ConversationState.pending,
            direction: RequestDirection.incoming,
          ),
        ];
      await _pump(tester, repo);
      await tester.tap(find.byKey(const Key('conversation-conv1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-decline')));
      await tester.pumpAndSettle();
      // Nothing happens until the dialog is confirmed.
      expect(repo.declined, isEmpty);
      await tester.tap(find.text('Decline').last);
      await tester.pumpAndSettle();
      expect(repo.declined, ['conv1']);
      expect(find.byKey(const Key('conversation-conv1')), findsNothing);
    });

    testWidgets('blocking asks for confirmation first', (tester) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo);
      await tester.tap(find.byKey(const Key('conversation-conv1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('thread-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.text('Block this person?'), findsOneWidget);
      expect(repo.blockedIds, isEmpty);

      await tester.tap(find.byKey(const Key('confirm-block')));
      await tester.pumpAndSettle();
      expect(repo.blockedIds, ['peer-conv1']);
      expect(find.byKey(const Key('conversation-conv1')), findsNothing);
    });

    testWidgets('reporting sends the reason', (tester) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      await tester.tap(find.byKey(const Key('thread-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('report-reason')), 'Spam');
      await tester.tap(find.byKey(const Key('confirm-report')));
      await tester.pumpAndSettle();
      expect(repo.reports, ['Spam']);
      expect(find.text('Report sent. Thank you.'), findsOneWidget);
    });

    testWidgets('muting toggles through the menu', (tester) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo, initial: Routes.chatThread('conv1'));
      await tester.tap(find.byKey(const Key('thread-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mute notifications'));
      await tester.pumpAndSettle();
      expect(repo.muted['conv1'], isTrue);
    });
  });

  group('people', () {
    testWidgets('search finds a person and opens the conversation', (
      tester,
    ) async {
      final repo = FakeChatRepository();
      await _pump(tester, repo, initial: Routes.chatNew);
      expect(find.text('Type at least 2 characters.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('chat-search')), 'bo');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Bob Builder'), findsOneWidget);
      await tester.tap(find.byKey(const Key('person-p1')));
      await tester.pumpAndSettle();
      expect(repo.opened, ['p1']);
    });

    testWidgets('lists blocked people and unblocks them', (tester) async {
      final repo = FakeChatRepository()
        ..blocked = [const ChatPeer(userId: 'x1', displayName: 'Mallory')];
      await _pump(tester, repo, initial: Routes.chatBlocked);
      expect(find.text('Mallory'), findsOneWidget);
      await tester.tap(find.byKey(const Key('unblock-x1')));
      await tester.pumpAndSettle();
      expect(repo.unblockedIds, ['x1']);
      expect(find.text('You have not blocked anyone.'), findsOneWidget);
    });
  });
}
