import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trip/app/app_theme.dart';
import 'package:trip/core/network/sse.dart';
import 'package:trip/features/collections/presentation/collections_controller.dart';
import 'package:trip/features/planner/data/planner_repository_impl.dart';
import 'package:trip/features/planner/domain/planner.dart';
import 'package:trip/features/planner/presentation/planner_screen.dart';
import 'package:trip/features/trips/presentation/item_places.dart';
import 'package:trip/l10n/gen/app_localizations.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/fake_planner_repository.dart';
import '../../support/test_app.dart';

SseEvent _e(Map<String, Object?> json) =>
    SseEvent(event: 'message', data: jsonEncode(json));

const _proposalOutput = {
  'success': true,
  'proposalId': 'p1',
  'status': 'PENDING',
  'title': 'Da Nang in 2 days',
  'destination': 'Da Nang',
  'durationDays': 2,
  'summary': 'Beaches.',
  'days': [
    {
      'dayNumber': 1,
      'theme': 'Beach',
      'activities': [
        {'itemKey': 'k1', 'title': 'My Khe', 'category': 'BEACH'},
      ],
    },
  ],
};

void main() {
  useTallScreen();

  group('stream decoder', () {
    test('joins text deltas and finds the proposal tool output', () async {
      final events = await decodePlannerStream(
        Stream.fromIterable([
          _e({'type': 'text-delta', 'id': 't', 'delta': 'Hi '}),
          _e({'type': 'text-delta', 'id': 't', 'delta': 'there'}),
          _e({
            'type': 'tool-input-start',
            'toolCallId': 'c1',
            'toolName': 'createTripProposal',
          }),
          _e({
            'type': 'tool-input-available',
            'toolCallId': 'c1',
            'toolName': 'createTripProposal',
          }),
          _e({
            'type': 'tool-output-available',
            'toolCallId': 'c1',
            'output': _proposalOutput,
          }),
          const SseEvent(event: 'message', data: '[DONE]'),
        ]),
      ).toList();
      expect(
        events.whereType<TextDelta>().map((e) => e.text).join(),
        'Hi there',
      );
      expect(events.whereType<ToolStarted>(), hasLength(1));
      final proposal = events.whereType<ProposalReady>().single.proposal;
      expect(proposal.id, 'p1');
      expect(proposal.activityCount, 1);
    });

    test('ignores failed tool outputs and other tools', () async {
      final events = await decodePlannerStream(
        Stream.fromIterable([
          _e({
            'type': 'tool-input-available',
            'toolCallId': 'c1',
            'toolName': 'createTripProposal',
          }),
          _e({
            'type': 'tool-output-available',
            'toolCallId': 'c1',
            'output': {'success': false, 'error': 'x'},
          }),
          _e({
            'type': 'tool-input-available',
            'toolCallId': 'c2',
            'toolName': 'searchPlaces',
          }),
          _e({
            'type': 'tool-output-available',
            'toolCallId': 'c2',
            'output': _proposalOutput,
          }),
        ]),
      ).toList();
      expect(events.whereType<ProposalReady>(), isEmpty);
    });

    test('an error event ends the stream as a failure', () async {
      final events = await decodePlannerStream(
        Stream.fromIterable([
          _e({'type': 'text-delta', 'delta': 'a'}),
          _e({'type': 'error', 'errorText': 'boom'}),
          _e({'type': 'text-delta', 'delta': 'never'}),
        ]),
      ).toList();
      expect(events.last, isA<StreamFailed>());
      expect(events.whereType<TextDelta>(), hasLength(1));
    });
  });

  group('repository', () {
    PlannerRepositoryImpl repo(FakeHttpAdapter a) =>
        PlannerRepositoryImpl(dioWith(a));

    test('reads history: text and proposal parts, skips empty ones', () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          200,
          {
            'messages': [
              {
                'id': 'm1',
                'role': 'user',
                'parts': [
                  {'type': 'text', 'text': 'Plan Da Nang'},
                ],
              },
              {
                'id': 'm2',
                'role': 'assistant',
                'parts': [
                  {'type': 'text', 'text': 'Here you go'},
                  {
                    'type': 'tool-createTripProposal',
                    'output': _proposalOutput,
                  },
                ],
              },
              {'id': 'm3', 'role': 'assistant', 'parts': <Object?>[]},
              {'id': 'm4', 'role': 'system', 'parts': <Object?>[]},
            ],
          },
        ),
      );
      final items = await repo(adapter).history('c1');
      expect(items, hasLength(2));
      expect(items[0].role, PlannerRole.user);
      expect(items[1].proposals.single.title, 'Da Nang in 2 days');
    });

    test('apply sends the draft dates and an idempotency key', () async {
      final adapter = FakeHttpAdapter(
        (_) => (200, {'tripId': 't1', 'appliedCount': 4}),
      );
      final result = await repo(adapter).apply(
        'p1',
        chatId: 'c1',
        action: ApplyAction.createTrip,
        idempotencyKey: 'key-1',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
      );
      expect(result.tripId, 't1');
      final r = adapter.requests.single;
      expect(r.path, '/api/ai/proposals/p1/apply');
      expect(r.headers['Idempotency-Key'], 'key-1');
      expect(r.data, {
        'chatId': 'c1',
        'action': 'CREATE_TRIP',
        'tripDraft': {'startDate': '2026-12-01', 'endDate': '2026-12-02'},
      });
    });

    test('models and chats map the server shape', () async {
      final adapter = FakeHttpAdapter((o) {
        if (o.path == '/api/ai/models') {
          return (
            200,
            {
              'models': [
                {'id': 'a', 'name': 'A', 'badge': 'New'},
              ],
              'defaultModel': 'a',
            },
          );
        }
        return (
          200,
          {
            'chats': [
              {
                'id': 'c1',
                'title': 'Trip',
                'tripId': 't1',
                'updatedAt': '2026-11-24T10:00:00Z',
              },
            ],
          },
        );
      });
      final r = repo(adapter);
      expect((await r.models()).defaultId, 'a');
      final chats = await r.chats();
      expect(chats.single.tripId, 't1');
    });
  });

  group('screen', () {
    Future<FakePlannerRepository> pump(
      WidgetTester tester, {
      FakePlannerRepository? repo,
    }) async {
      final fake = repo ?? FakePlannerRepository();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: PlannerScreen()),
          ),
          GoRoute(
            path: '/trips/:id',
            builder: (_, s) =>
                Scaffold(body: Text('TRIP ${s.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            plannerRepositoryProvider.overrideWithValue(fake),
            signedInUserIdProvider.overrideWithValue('u1'),
            itemPlaceProvider.overrideWith((ref, query) async => null),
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
      return fake;
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('planner-input')), text);
      await tester.pump();
      await tester.tap(find.byKey(const Key('planner-send')));
      await tester.pumpAndSettle();
    }

    testWidgets('empty state is a greeting and four pills, nothing sent yet', (
      tester,
    ) async {
      final fake = await pump(tester);
      expect(find.text('Where do you want to go today?'), findsOneWidget);
      for (final key in ['where', 'days', 'who', 'budget']) {
        expect(find.byKey(Key('planner-pick-$key')), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('planner-send')));
      await tester.pumpAndSettle();
      expect(fake.sent, isEmpty);
    });

    Future<void> choose(WidgetTester tester, String pill, String option) async {
      await tester.tap(find.byKey(Key('planner-pick-$pill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('planner-option-$option')));
      await tester.pumpAndSettle();
    }

    testWidgets('a picked destination can be sent without typing', (
      tester,
    ) async {
      final fake = await pump(tester);
      await choose(tester, 'where', 'Đà Lạt');
      await tester.tap(find.byKey(const Key('planner-send')));
      await tester.pumpAndSettle();
      expect(fake.sent.single.text, 'Plan a trip to Đà Lạt.');
    });

    testWidgets('picked details go in front of the typed message', (
      tester,
    ) async {
      final fake = await pump(tester);
      await choose(tester, 'where', 'Đà Lạt');
      await choose(tester, 'days', '4 days');
      await choose(tester, 'who', 'Family');
      await type(tester, 'No early mornings');
      expect(
        fake.sent.single.text,
        'Plan 4 days in Đà Lạt. Travelling as: Family. No early mornings',
      );
    });

    testWidgets('only the newest failed reply offers a retry', (tester) async {
      final fake = FakePlannerRepository()..events = const [StreamFailed()];
      await pump(tester, repo: fake);
      await type(tester, 'First');
      await type(tester, 'Second');
      expect(find.text('The reply was interrupted.'), findsNWidgets(2));
      expect(find.byKey(const Key('planner-retry')), findsOneWidget);
    });

    testWidgets('streams the reply and renders bold and bullets', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = const [TextDelta('**Day 1**\n- Beach\n- Seafood')];
      await pump(tester, repo: fake);
      await type(tester, 'Plan Da Nang');
      expect(find.text('Plan Da Nang'), findsOneWidget);
      expect(find.text('Beach'), findsOneWidget);
      expect(find.textContaining('**'), findsNothing);
    });

    testWidgets('a long reply with a plan opens on its introduction', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = const [
          TextDelta('Here is your plan.\n\n## Day 1\n- Marble Mountains'),
          ProposalReady(sampleProposal),
        ];
      await pump(tester, repo: fake);
      await type(tester, 'Plan');
      expect(find.textContaining('Here is your plan'), findsOneWidget);
      expect(find.text('Marble Mountains'), findsNothing);

      await tester.tap(find.byKey(const Key('reply-toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Marble Mountains'), findsOneWidget);
    });

    testWidgets('a proposal can be expanded and created as a trip', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = const [TextDelta('Done'), ProposalReady(sampleProposal)];
      await pump(tester, repo: fake);
      await type(tester, 'Plan');
      expect(find.text('Da Nang in 2 days'), findsWidgets);
      await tester.tap(find.byKey(const Key('proposal-view-p1')));
      await tester.pumpAndSettle();
      expect(find.text('Day 1: My Khe beach'), findsOneWidget);
      expect(find.text('Hai san Be Man'), findsOneWidget);
      await tester.tap(find.byKey(const Key('preview-ask')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('proposal-apply-p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(fake.applied.single.action, ApplyAction.createTrip);
      expect(
        fake.applied.single.end!.difference(fake.applied.single.start!).inDays,
        1,
      );
      expect(find.text('Open trip'), findsWidgets);
      await tester.tap(find.byKey(const Key('proposal-open-p1')));
      await tester.pumpAndSettle();
      expect(find.text('TRIP trip-9'), findsOneWidget);
    });

    testWidgets('a failed reply can be retried', (tester) async {
      final fake = FakePlannerRepository()..events = const [StreamFailed()];
      await pump(tester, repo: fake);
      await type(tester, 'Plan');
      expect(find.text('The reply was interrupted.'), findsOneWidget);
      fake.events = const [TextDelta('Recovered')];
      await tester.tap(find.byKey(const Key('planner-retry')));
      await tester.pumpAndSettle();
      expect(fake.sent, hasLength(2));
      expect(find.text('Recovered'), findsOneWidget);
      expect(find.text('The reply was interrupted.'), findsNothing);
    });

    testWidgets('the preview opens the latest plan and drops unticked stops', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = const [TextDelta('Done'), ProposalReady(sampleProposal)];
      await pump(tester, repo: fake);
      expect(find.byKey(const Key('planner-model')), findsNothing);
      final button = find.byKey(const Key('planner-preview'));
      expect(button, findsNothing, reason: 'nothing to preview yet');

      await type(tester, 'Plan');
      expect(fake.sent.single.modelId, isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('3 of 3 stops selected'), findsOneWidget);
      expect(find.text('Hai san Be Man'), findsOneWidget);
      expect(find.text('Old Town'), findsNothing);

      await tester.tap(find.byKey(const Key('preview-check-k2')));
      await tester.tap(find.byKey(const Key('preview-day-2')));
      await tester.pumpAndSettle();
      expect(find.text('Old Town'), findsOneWidget);
      expect(find.text('2 of 3 stops selected'), findsOneWidget);

      await tester.tap(find.byKey(const Key('preview-apply')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(fake.selectedKeys, ['k1', 'k3']);

      await tester.tap(find.byKey(const Key('preview-open')));
      await tester.pumpAndSettle();
      expect(find.text('TRIP trip-9'), findsOneWidget);
    });

    test('a revision streams in like a proposal', () async {
      final events = await decodePlannerStream(
        Stream.fromIterable(const [
          SseEvent(
            event: 'message',
            data:
                '{"type":"tool-input-start","toolCallId":"1",'
                '"toolName":"reviseTripDraft"}',
          ),
          SseEvent(
            event: 'message',
            data:
                '{"type":"tool-output-available","toolCallId":"1","output":'
                '{"success":true,"proposalId":"p2","changedDays":[2],"days":[]}}',
          ),
        ]),
      ).toList();
      expect((events.last as ProposalReady).proposal.changedDays, [2]);
    });

    test('a plan saved by the server keeps the trip it went into', () {
      final proposal = proposalFromJson({
        'proposalId': 'p9',
        'status': 'APPLIED',
        'autoCommit': {'status': 'APPLIED', 'tripId': 't7'},
        'days': <Object>[],
      });
      expect(proposal?.status, ProposalStatus.applied);
      expect(proposal?.appliedTripId, 't7');
    });

    testWidgets('a saved plan opens the trip, where later edits show', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = [ProposalReady(sampleProposal.applied('trip-9'))];
      await pump(tester, repo: fake);
      await type(tester, 'Plan');
      await tester.tap(find.byKey(const Key('planner-preview')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('itinerary-preview')), findsNothing);
      expect(find.text('TRIP trip-9'), findsOneWidget);
    });

    testWidgets('a revised draft is saved only after confirming', (
      tester,
    ) async {
      final revised = proposalFromJson({
        'proposalId': 'p2',
        'title': 'Revised',
        'changedDays': [1],
        'days': [
          {
            'dayNumber': 1,
            'activities': [
              {'itemKey': 'k9', 'title': 'Mi Quang Ba Bich'},
            ],
          },
        ],
      })!;
      final fake = FakePlannerRepository()..events = [ProposalReady(revised)];
      await pump(tester, repo: fake);
      await type(tester, 'Swap the noodle shop');
      expect(fake.applied, isEmpty);
      await tester.tap(find.byKey(const Key('planner-preview')));
      await tester.pumpAndSettle();
      expect(find.text('Mi Quang Ba Bich'), findsOneWidget);
      expect(find.byKey(const Key('preview-check-k9')), findsNothing);

      await tester.tap(find.byKey(const Key('preview-apply')));
      await tester.pumpAndSettle();
      expect(fake.applied, isEmpty);
      await tester.tap(find.byKey(const Key('replace-confirm')));
      await tester.pumpAndSettle();
      expect(fake.applied.single.action, ApplyAction.replaceLinkedDays);
      expect(fake.applied.single.start, isNull);
    });

    testWidgets('a preview with nothing ticked cannot be saved', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..events = const [ProposalReady(sampleProposal)];
      await pump(tester, repo: fake);
      await type(tester, 'Plan');
      await tester.tap(find.byKey(const Key('planner-preview')));
      await tester.pumpAndSettle();
      for (final key in ['k1', 'k2']) {
        await tester.tap(find.byKey(Key('preview-check-$key')));
      }
      await tester.tap(find.byKey(const Key('preview-day-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('preview-check-k3')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ButtonStyleButton>(find.byKey(const Key('preview-apply')))
            .enabled,
        isFalse,
      );

      await tester.tap(find.byKey(const Key('preview-ask')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('itinerary-preview')), findsNothing);
      expect(fake.applied, isEmpty);
    });

    testWidgets('history lists saved plans, opens and deletes them', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..chatList = [
          PlannerChat(
            id: 'c1',
            title: 'Hue weekend',
            updatedAt: DateTime(2026, 11, 20),
            tripId: 't1',
          ),
        ]
        ..historyItems = const [
          PlannerMessage(id: 'a', role: PlannerRole.user, text: 'Old question'),
          PlannerMessage(
            id: 'b',
            role: PlannerRole.assistant,
            text: 'Old answer',
          ),
        ];
      await pump(tester, repo: fake);
      await tester.tap(find.byKey(const Key('planner-history')));
      await tester.pumpAndSettle();
      // Only in the history sheet: the start page does not list chats.
      expect(find.text('Hue weekend'), findsOneWidget);
      await tester.tap(find.byKey(const Key('planner-chat-c1')));
      await tester.pumpAndSettle();
      expect(find.text('Old answer'), findsOneWidget);
      expect(find.byKey(const Key('planner-linked')), findsOneWidget);

      await tester.tap(find.byKey(const Key('planner-history')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner-menu-c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner-delete-c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner-delete-confirm')));
      await tester.pumpAndSettle();
      expect(fake.deleted, ['c1']);
    });

    testWidgets('a linked chat adds proposals to its trip without a date', (
      tester,
    ) async {
      final fake = FakePlannerRepository()
        ..chatList = [
          PlannerChat(
            id: 'c1',
            title: 'Linked',
            updatedAt: DateTime(2026, 11, 20),
            tripId: 't1',
          ),
        ]
        ..historyItems = const [
          PlannerMessage(
            id: 'b',
            role: PlannerRole.assistant,
            text: 'Plan',
            proposals: [sampleProposal],
          ),
        ];
      await pump(tester, repo: fake);
      await tester.tap(find.byKey(const Key('planner-history')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner-chat-c1')));
      await tester.pumpAndSettle();
      expect(find.text('Add to trip'), findsOneWidget);
      await tester.tap(find.byKey(const Key('proposal-apply-p1')));
      await tester.pumpAndSettle();
      expect(fake.applied.single.action, ApplyAction.addToLinkedTrip);
      expect(fake.applied.single.start, isNull);
    });
  });
}
