import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/uuid.dart';
import '../../calendar/presentation/calendar_controller.dart';
import '../../collections/presentation/collections_controller.dart';
import '../../trips/presentation/trips_controller.dart';
import '../data/planner_repository_impl.dart';
import '../domain/planner.dart';

class PlannerState {
  const PlannerState({
    required this.chatId,
    this.messages = const [],
    this.sending = false,
    this.loading = false,
    this.tripId,
    this.toolName,
    this.loadFailed = false,
  });

  final String chatId;
  final List<PlannerMessage> messages;
  final bool sending;
  final bool loading;

  /// Trip this chat is linked to.
  final String? tripId;

  /// Tool the assistant is running right now (`searchPlaces`...), if any.
  final String? toolName;
  final bool loadFailed;

  bool get isEmpty => messages.isEmpty;

  PlannerState copyWith({
    String? chatId,
    List<PlannerMessage>? messages,
    bool? sending,
    bool? loading,
    String? tripId,
    String? Function()? toolName,
    bool? loadFailed,
  }) => PlannerState(
    chatId: chatId ?? this.chatId,
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    loading: loading ?? this.loading,
    tripId: tripId ?? this.tripId,
    toolName: toolName != null ? toolName() : this.toolName,
    loadFailed: loadFailed ?? this.loadFailed,
  );
}

/// The conversation on screen: sends messages, streams replies, applies
/// proposals.
class PlannerController extends Notifier<PlannerState> {
  StreamSubscription<PlannerEvent>? _subscription;

  @override
  PlannerState build() {
    ref.watch(signedInUserIdProvider);
    ref.onDispose(() => unawaited(_subscription?.cancel()));
    return PlannerState(chatId: newUuid());
  }

  /// Starts an empty conversation.
  void startNew() {
    unawaited(_subscription?.cancel());
    state = PlannerState(chatId: newUuid());
  }

  /// Loads a saved conversation.
  Future<void> open(PlannerChat chat) async {
    unawaited(_subscription?.cancel());
    state = PlannerState(chatId: chat.id, tripId: chat.tripId, loading: true);
    try {
      final history = await ref
          .read(plannerRepositoryProvider)
          .history(chat.id);
      if (state.chatId != chat.id) return;
      state = state.copyWith(messages: history, loading: false);
      await _refreshLatestProposal(chat.id);
    } on Object {
      if (state.chatId != chat.id) return;
      state = state.copyWith(loading: false, loadFailed: true);
    }
  }

  /// The history keeps a proposal as it was first made; ask whether the newest
  /// one has been saved since.
  Future<void> _refreshLatestProposal(String chatId) async {
    final latest = state.messages.expand((m) => m.proposals).lastOrNull;
    if (latest == null || latest.status != ProposalStatus.pending) return;
    try {
      final now = await ref.read(plannerRepositoryProvider).proposal(latest.id);
      if (state.chatId != chatId || now.status == ProposalStatus.pending) {
        return;
      }
      state = state.copyWith(
        messages: [
          for (final m in state.messages)
            m.copyWith(
              proposals: [
                for (final p in m.proposals) p.id == latest.id ? now : p,
              ],
            ),
        ],
      );
    } on Object {
      // It stays as pending; saving it again is refused or deduplicated.
    }
  }

  Future<void> reload() async {
    final id = state.chatId;
    state = state.copyWith(loading: true, loadFailed: false);
    try {
      final history = await ref.read(plannerRepositoryProvider).history(id);
      if (state.chatId != id) return;
      state = state.copyWith(messages: history, loading: false);
      await _refreshLatestProposal(id);
    } on Object {
      if (state.chatId != id) return;
      state = state.copyWith(loading: false, loadFailed: true);
    }
  }

  /// A trip linked from the history menu, so the open conversation saves into
  /// it instead of creating a second trip.
  void tripLinked(String chatId, String tripId) {
    if (state.chatId == chatId) state = state.copyWith(tripId: tripId);
  }

  void _update(String id, PlannerMessage Function(PlannerMessage) change) {
    state = state.copyWith(
      messages: [for (final m in state.messages) m.id == id ? change(m) : m],
    );
  }

  /// Sends [text] and streams the assistant's reply into the thread.
  Future<void> send(String text, {String? modelId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.sending) return;
    final chatId = state.chatId;
    final userId = newUuid();
    final replyId = 'reply-${newUuid()}';
    state = state.copyWith(
      sending: true,
      toolName: () => null,
      messages: [
        ...state.messages,
        PlannerMessage(id: userId, role: PlannerRole.user, text: trimmed),
        PlannerMessage(
          id: replyId,
          role: PlannerRole.assistant,
          streaming: true,
        ),
      ],
    );

    final done = Completer<void>();
    _subscription = ref
        .read(plannerRepositoryProvider)
        .send(
          chatId: chatId,
          messageId: userId,
          text: trimmed,
          modelId: modelId,
        )
        .listen(
          (event) {
            if (state.chatId != chatId) return;
            switch (event) {
              case TextDelta(:final text):
                _update(replyId, (m) => m.copyWith(text: m.text + text));
              case ToolStarted(:final name):
                state = state.copyWith(toolName: () => name);
              case ProposalReady(:final proposal):
                _update(
                  replyId,
                  (m) => m.copyWith(proposals: [...m.proposals, proposal]),
                );
              case StreamFailed():
                _update(replyId, (m) => m.copyWith(failed: true));
            }
          },
          onDone: done.complete,
          onError: (_) {
            _update(replyId, (m) => m.copyWith(failed: true));
            done.complete();
          },
          cancelOnError: true,
        );
    await done.future;
    if (state.chatId != chatId) return;
    _update(replyId, (m) => m.copyWith(streaming: false));
    state = state.copyWith(sending: false, toolName: () => null);
    // The first turn creates the chat and may link it to a trip.
    ref.invalidate(plannerChatsProvider);
    unawaited(_refreshLinkedTrip(chatId));
  }

  Future<void> _refreshLinkedTrip(String chatId) async {
    try {
      final chats = await ref.read(plannerRepositoryProvider).chats();
      if (state.chatId != chatId) return;
      for (final chat in chats) {
        if (chat.id == chatId && chat.tripId != null) {
          state = state.copyWith(tripId: chat.tripId);
          ref.invalidate(tripsControllerProvider);
          ref.invalidate(calendarTripsProvider);
        }
      }
    } on Object {
      // Linking is shown on the next load.
    }
  }

  /// Stops the reply that is streaming.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    final last = state.messages.isEmpty ? null : state.messages.last;
    if (last != null && last.streaming) {
      _update(last.id, (m) => m.copyWith(streaming: false));
    }
    state = state.copyWith(sending: false, toolName: () => null);
  }

  /// Drops a failed reply and sends the user message again.
  Future<void> retry() async {
    if (state.sending || state.messages.length < 2) return;
    final failed = state.messages.last;
    if (!failed.failed) return;
    final prompt = state.messages[state.messages.length - 2];
    state = state.copyWith(
      messages: state.messages.sublist(0, state.messages.length - 2),
    );
    await send(prompt.text);
  }

  /// Creates a trip from the proposal, or adds it to the linked trip.
  /// Throws `AppFailure`.
  Future<ApplyResult> apply(
    TripProposal proposal, {
    DateTime? startDate,
    List<String>? selectedItemKeys,
  }) async {
    final action = proposal.changedDays.isNotEmpty
        ? ApplyAction.replaceLinkedDays
        : state.tripId == null
        ? ApplyAction.createTrip
        : ApplyAction.addToLinkedTrip;
    final end = startDate?.add(Duration(days: proposal.durationDays - 1));
    final result = await ref
        .read(plannerRepositoryProvider)
        .apply(
          proposal.id,
          chatId: state.chatId,
          action: action,
          idempotencyKey: newUuid(),
          startDate: startDate,
          endDate: end,
          selectedItemKeys: selectedItemKeys,
        );
    if (result.tripId.isEmpty) {
      throw const AppFailure(type: AppFailureType.unknown);
    }
    state = state.copyWith(
      tripId: result.tripId,
      messages: [
        for (final m in state.messages)
          m.copyWith(
            proposals: [
              for (final p in m.proposals)
                p.id == proposal.id ? p.applied(result.tripId) : p,
            ],
          ),
      ],
    );
    ref.invalidate(tripsControllerProvider);
    ref.invalidate(calendarTripsProvider);
    ref.invalidate(plannerChatsProvider);
    return result;
  }
}

final plannerControllerProvider =
    NotifierProvider<PlannerController, PlannerState>(PlannerController.new);

final plannerChatsProvider = FutureProvider.autoDispose<List<PlannerChat>>((
  ref,
) {
  if (ref.watch(signedInUserIdProvider) == null) return const [];
  return ref.watch(plannerRepositoryProvider).chats();
});

Future<void> deletePlannerChat(WidgetRef ref, PlannerChat chat) async {
  await ref.read(plannerRepositoryProvider).deleteChat(chat.id);
  ref.invalidate(plannerChatsProvider);
  if (ref.read(plannerControllerProvider).chatId == chat.id) {
    ref.read(plannerControllerProvider.notifier).startNew();
  }
}
