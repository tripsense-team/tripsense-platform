import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/uuid.dart';
import '../../collections/presentation/collections_controller.dart';
import '../data/chat_repository_impl.dart';
import '../domain/chat.dart';

/// Ticks on every `chat.changed` server event. Reconnects with backoff and
/// ticks again after each reconnect so listeners reconcile what they missed.
/// Dormant when nobody is signed in.
final chatChangesProvider = StreamProvider<int>((ref) async* {
  if (ref.watch(signedInUserIdProvider) == null) return;
  final repo = ref.read(chatRepositoryProvider);
  var alive = true;
  ref.onDispose(() => alive = false);
  var tick = 0;
  var backoff = const Duration(seconds: 2);
  while (alive) {
    try {
      await for (final _ in repo.changes()) {
        backoff = const Duration(seconds: 2);
        yield ++tick;
      }
    } on Object {
      // Fall through to the backoff below.
    }
    if (!alive) break;
    await Future<void>.delayed(backoff);
    backoff = Duration(
      milliseconds: min(backoff.inMilliseconds * 3 ~/ 2, 15000),
    );
    if (alive) yield ++tick;
  }
});

/// Unread conversation/message counts for the badges.
final chatUnreadProvider = FutureProvider<UnreadSummary>((ref) async {
  if (ref.watch(signedInUserIdProvider) == null) {
    return const UnreadSummary();
  }
  ref.watch(chatChangesProvider);
  try {
    return await ref.read(chatRepositoryProvider).unreadSummary();
  } on AppFailure {
    return const UnreadSummary();
  }
});

/// The conversation list; refreshed silently on server changes.
class ConversationsController extends AsyncNotifier<ConversationPage> {
  bool _loadingMore = false;

  @override
  Future<ConversationPage> build() {
    if (ref.watch(signedInUserIdProvider) == null) {
      return Future.value(const ConversationPage(items: []));
    }
    ref.listen(chatChangesProvider, (_, _) => _silentRefresh());
    return ref.read(chatRepositoryProvider).conversations();
  }

  Future<void> _silentRefresh() async {
    try {
      final page = await ref.read(chatRepositoryProvider).conversations();
      state = AsyncData(page);
    } on Object {
      // Keep what is on screen; the next event retries.
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(chatRepositoryProvider).conversations(),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    try {
      final next = await ref
          .read(chatRepositoryProvider)
          .conversations(cursor: current.nextCursor);
      state = AsyncData(
        ConversationPage(
          items: [...current.items, ...next.items],
          nextCursor: next.nextCursor,
        ),
      );
    } on Object {
      // Scrolling again retries.
    } finally {
      _loadingMore = false;
    }
  }

  /// Replaces one conversation (after accept/decline/mute).
  void replace(Conversation updated) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ConversationPage(
        items: [
          for (final c in current.items) c.id == updated.id ? updated : c,
        ],
        nextCursor: current.nextCursor,
      ),
    );
  }

  void remove(String conversationId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ConversationPage(
        items: [
          for (final c in current.items)
            if (c.id != conversationId) c,
        ],
        nextCursor: current.nextCursor,
      ),
    );
  }
}

final conversationsControllerProvider =
    AsyncNotifierProvider<ConversationsController, ConversationPage>(
      ConversationsController.new,
    );

/// Messages of one conversation, oldest first.
class ThreadState {
  const ThreadState({required this.messages, this.olderCursor});

  final List<ChatMessage> messages;

  /// `beforeSeq` for loading older messages; null when all are loaded.
  final String? olderCursor;

  ThreadState copyWith({List<ChatMessage>? messages, String? olderCursor}) =>
      ThreadState(
        messages: messages ?? this.messages,
        olderCursor: olderCursor,
      );
}

class ThreadController extends AsyncNotifier<ThreadState> {
  ThreadController(this.conversationId);

  final String conversationId;
  bool _loadingOlder = false;

  @override
  Future<ThreadState> build() async {
    ref.listen(chatChangesProvider, (_, _) => _reconcile());
    final page = await ref
        .read(chatRepositoryProvider)
        .messages(conversationId);
    final result = ThreadState(
      messages: page.items,
      olderCursor: page.nextCursor,
    );
    unawaited(_markRead(result.messages));
    return result;
  }

  /// Latest page merged into what is on screen; unsent local messages stay.
  Future<void> _reconcile() async {
    final current = state.value;
    if (current == null) return;
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(conversationId);
      final byId = {for (final m in current.messages) m.id: m};
      for (final m in page.items) {
        byId[m.id] = m;
      }
      final serverClientIds = {for (final m in page.items) m.clientMessageId};
      final local = [
        for (final m in current.messages)
          if (m.seqNumber == 0 && !serverClientIds.contains(m.clientMessageId))
            m,
      ];
      final merged = [
        for (final m in byId.values)
          if (m.seqNumber > 0) m,
      ]..sort((a, b) => a.seqNumber.compareTo(b.seqNumber));
      if (!ref.mounted) return;
      state = AsyncData(
        ThreadState(
          messages: [...merged, ...local],
          olderCursor: current.olderCursor,
        ),
      );
      unawaited(_markRead(merged));
    } on Object {
      // The next event retries.
    }
  }

  int _lastRead = 0;

  Future<void> _markRead(List<ChatMessage> messages) async {
    final ownId = ref.read(signedInUserIdProvider);
    final incoming = messages.where((m) => m.senderId != ownId);
    if (incoming.isEmpty) return;
    final last = incoming.last.seqNumber;
    if (last <= _lastRead) return;
    _lastRead = last;
    try {
      await ref.read(chatRepositoryProvider).markRead(conversationId, '$last');
      ref.invalidate(chatUnreadProvider);
    } on Object {
      _lastRead = 0; // Try again on the next change.
    }
  }

  Future<void> loadOlder() async {
    final current = state.value;
    final cursor = current?.olderCursor;
    if (current == null || cursor == null || _loadingOlder) return;
    _loadingOlder = true;
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(conversationId, beforeSeq: cursor);
      if (!ref.mounted) return;
      state = AsyncData(
        ThreadState(
          messages: [...page.items, ...current.messages],
          olderCursor: page.nextCursor,
        ),
      );
    } on Object {
      // Scrolling up again retries.
    } finally {
      _loadingOlder = false;
    }
  }

  /// Sends [text] optimistically. A failure leaves the message as `failed`
  /// so [retry] can resend it with the same client id (safe to repeat).
  Future<void> send(String text) async {
    final trimmed = text.trim();
    final current = state.value;
    if (trimmed.isEmpty || current == null) return;
    final ownId = ref.read(signedInUserIdProvider) ?? '';
    final clientId = newUuid();
    final pending = ChatMessage(
      id: 'local-$clientId',
      clientMessageId: clientId,
      conversationId: conversationId,
      seq: '0',
      senderId: ownId,
      type: ChatMessageType.text,
      text: trimmed,
      createdAt: DateTime.now(),
      status: ChatMessageStatus.sending,
    );
    state = AsyncData(
      current.copyWith(
        messages: [...current.messages, pending],
        olderCursor: current.olderCursor,
      ),
    );
    await _deliver(pending);
  }

  Future<void> retry(ChatMessage failed) async {
    _replaceLocal(
      failed.clientMessageId,
      failed.copyWith(status: ChatMessageStatus.sending),
    );
    await _deliver(failed);
  }

  Future<void> _deliver(ChatMessage pending) async {
    try {
      final sent = await ref
          .read(chatRepositoryProvider)
          .send(
            conversationId,
            clientMessageId: pending.clientMessageId,
            text: pending.text,
          );
      _replaceLocal(pending.clientMessageId, sent);
      ref.invalidate(conversationsControllerProvider);
    } on Object {
      _replaceLocal(
        pending.clientMessageId,
        pending.copyWith(status: ChatMessageStatus.failed),
      );
    }
  }

  void _replaceLocal(String clientMessageId, ChatMessage replacement) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ThreadState(
        messages: [
          for (final m in current.messages)
            m.clientMessageId == clientMessageId ? replacement : m,
        ],
        olderCursor: current.olderCursor,
      ),
    );
  }

  /// Drops a failed message the user chose not to resend.
  void discard(ChatMessage message) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ThreadState(
        messages: [
          for (final m in current.messages)
            if (m.clientMessageId != message.clientMessageId) m,
        ],
        olderCursor: current.olderCursor,
      ),
    );
  }
}

final threadControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ThreadController, ThreadState, String>(ThreadController.new);

/// Looks a conversation up in the loaded list.
final conversationProvider = Provider.autoDispose.family<Conversation?, String>(
  (ref, id) {
    final page = ref.watch(conversationsControllerProvider).value;
    if (page == null) return null;
    for (final c in page.items) {
      if (c.id == id) return c;
    }
    return null;
  },
);

/// Chat actions that change a conversation (accept, decline, mute, block).
class ChatActions {
  ChatActions(this._ref);

  final Ref _ref;

  Future<void> accept(String id) async {
    final updated = await _ref.read(chatRepositoryProvider).accept(id);
    _ref.read(conversationsControllerProvider.notifier).replace(updated);
    _ref.invalidate(chatUnreadProvider);
  }

  Future<void> decline(String id) async {
    await _ref.read(chatRepositoryProvider).decline(id);
    _ref.read(conversationsControllerProvider.notifier).remove(id);
    _ref.invalidate(chatUnreadProvider);
  }

  Future<void> setMuted(String id, {required bool muted}) async {
    final updated = await _ref
        .read(chatRepositoryProvider)
        .setMuted(id, muted: muted);
    _ref.read(conversationsControllerProvider.notifier).replace(updated);
  }

  Future<void> block(String conversationId, String userId) async {
    await _ref.read(chatRepositoryProvider).block(userId);
    _ref.read(conversationsControllerProvider.notifier).remove(conversationId);
    _ref.invalidate(chatUnreadProvider);
    _ref.invalidate(blockedUsersProvider);
  }

  Future<void> unblock(String userId) async {
    await _ref.read(chatRepositoryProvider).unblock(userId);
    _ref.invalidate(blockedUsersProvider);
    _ref.invalidate(conversationsControllerProvider);
  }

  Future<void> report(
    String conversationId,
    String reportedUserId,
    String reason,
  ) => _ref
      .read(chatRepositoryProvider)
      .report(conversationId, reportedUserId: reportedUserId, reason: reason);

  /// Opens (or creates) the conversation with [userId] and returns its id.
  Future<String> open(String userId) async {
    final conversation = await _ref.read(chatRepositoryProvider).open(userId);
    _ref.invalidate(conversationsControllerProvider);
    return conversation.id;
  }
}

final chatActionsProvider = Provider<ChatActions>(ChatActions.new);

final blockedUsersProvider = FutureProvider.autoDispose<List<ChatPeer>>((ref) {
  if (ref.watch(signedInUserIdProvider) == null) return const [];
  return ref.read(chatRepositoryProvider).blockedUsers();
});

/// Debounced user search for starting a new chat.
final chatUserSearchProvider = FutureProvider.autoDispose
    .family<List<ChatPeer>, String>((ref, query) async {
      if (query.trim().length < 2) return const [];
      var cancelled = false;
      ref.onDispose(() => cancelled = true);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (cancelled) throw StateError('cancelled');
      return ref.read(chatRepositoryProvider).searchUsers(query);
    });
