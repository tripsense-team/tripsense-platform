import 'planner.dart';

/// AI planner (ai-service via the gateway). Non-stream methods throw
/// `AppFailure`.
abstract interface class PlannerRepository {
  Future<AiModelList> models();

  Future<List<PlannerChat>> chats();

  Future<List<PlannerMessage>> history(String chatId);

  Future<void> deleteChat(String chatId);

  /// Streams the assistant reply. The chat is created on first send, so
  /// [chatId] is a client-generated UUID. Failures arrive as [StreamFailed].
  Stream<PlannerEvent> send({
    required String chatId,
    required String messageId,
    required String text,
    String? modelId,
  });

  Future<TripProposal> proposal(String proposalId);

  /// Throws `AppFailure`. [idempotencyKey] makes retries safe.
  Future<ApplyResult> apply(
    String proposalId, {
    required String chatId,
    required ApplyAction action,
    required String idempotencyKey,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? selectedItemKeys,
  });
}
