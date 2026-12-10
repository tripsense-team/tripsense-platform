import 'package:trip/core/errors/app_failure.dart';
import 'package:trip/features/planner/domain/planner.dart';
import 'package:trip/features/planner/domain/planner_repository.dart';

const sampleProposal = TripProposal(
  id: 'p1',
  title: 'Da Nang in 2 days',
  destination: 'Da Nang',
  durationDays: 2,
  summary: 'Beaches and street food.',
  estimatedBudget: '3.000.000 VND',
  days: [
    ProposalDay(
      dayNumber: 1,
      theme: 'My Khe beach',
      activities: [
        ProposalActivity(
          itemKey: 'k1',
          title: 'My Khe Beach',
          timeSlot: '08:00 - 10:00',
          category: 'BEACH',
        ),
        ProposalActivity(
          itemKey: 'k2',
          title: 'Hai san Be Man',
          category: 'FOOD',
        ),
      ],
    ),
    ProposalDay(
      dayNumber: 2,
      theme: 'Hoi An',
      activities: [
        ProposalActivity(
          itemKey: 'k3',
          title: 'Old Town',
          category: 'ATTRACTION',
        ),
      ],
    ),
  ],
);

class FakePlannerRepository implements PlannerRepository {
  List<PlannerChat> chatList = [];
  List<PlannerMessage> historyItems = [];
  List<PlannerEvent> events = [
    const TextDelta('Hello '),
    const TextDelta('there'),
  ];
  Object? error;
  final sent = <({String chatId, String text, String? modelId})>[];
  final applied =
      <({String id, ApplyAction action, DateTime? start, DateTime? end})>[];
  List<String>? selectedKeys;
  final deleted = <String>[];

  @override
  Future<AiModelList> models() async => const AiModelList(
    models: [
      AiModel(id: 'm1', name: 'Model One', badge: 'Default'),
      AiModel(id: 'm2', name: 'Model Two'),
    ],
    defaultId: 'm1',
  );

  @override
  Future<List<PlannerChat>> chats() async {
    if (error != null) throw error!;
    return chatList;
  }

  @override
  Future<List<PlannerMessage>> history(String chatId) async {
    if (error != null) throw error!;
    return historyItems;
  }

  @override
  Future<void> deleteChat(String chatId) async {
    deleted.add(chatId);
    chatList = [
      for (final c in chatList)
        if (c.id != chatId) c,
    ];
  }

  @override
  Stream<PlannerEvent> send({
    required String chatId,
    required String messageId,
    required String text,
    String? modelId,
  }) async* {
    sent.add((chatId: chatId, text: text, modelId: modelId));
    for (final e in events) {
      yield e;
    }
  }

  @override
  Future<TripProposal> proposal(String proposalId) async => sampleProposal;

  @override
  Future<ApplyResult> apply(
    String proposalId, {
    required String chatId,
    required ApplyAction action,
    required String idempotencyKey,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? selectedItemKeys,
  }) async {
    selectedKeys = selectedItemKeys;
    if (error != null) throw error!;
    applied.add((
      id: proposalId,
      action: action,
      start: startDate,
      end: endDate,
    ));
    return const ApplyResult(tripId: 'trip-9', appliedCount: 3);
  }
}

const failure = AppFailure(type: AppFailureType.server);
