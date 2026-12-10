/// AI trip planner domain (no Flutter imports).
library;

class AiModel {
  const AiModel({
    required this.id,
    required this.name,
    this.description,
    this.badge,
  });

  final String id;
  final String name;
  final String? description;
  final String? badge;
}

class AiModelList {
  const AiModelList({required this.models, required this.defaultId});

  final List<AiModel> models;
  final String defaultId;
}

class PlannerChat {
  const PlannerChat({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.tripId,
  });

  final String id;
  final String title;
  final DateTime updatedAt;

  /// Trip this conversation is linked to (new plans are added to it).
  final String? tripId;
}

class ProposalActivity {
  const ProposalActivity({
    required this.itemKey,
    required this.title,
    this.timeSlot,
    this.description,
    this.category,
    this.estimatedCost,
    this.address,
    this.placeId,
  });

  final String? placeId;
  final String itemKey;
  final String title;
  final String? timeSlot;
  final String? description;

  /// ATTRACTION, FOOD, CAFE, STAY, BEACH or ACTIVITY.
  final String? category;
  final String? estimatedCost;
  final String? address;
}

class ProposalDay {
  const ProposalDay({
    required this.dayNumber,
    required this.theme,
    required this.activities,
  });

  final int dayNumber;
  final String theme;
  final List<ProposalActivity> activities;
}

enum ProposalStatus { pending, applied, partiallyApplied }

class TripProposal {
  const TripProposal({
    required this.id,
    required this.title,
    required this.destination,
    required this.durationDays,
    required this.days,
    this.summary,
    this.estimatedBudget,
    this.status = ProposalStatus.pending,
    this.appliedTripId,
    this.changedDays = const [],
  });

  final String id;
  final String title;
  final String destination;
  final int durationDays;
  final String? summary;
  final String? estimatedBudget;
  final List<ProposalDay> days;
  final ProposalStatus status;
  final String? appliedTripId;

  /// Days this draft changes on a saved trip; saving replaces them.
  final List<int> changedDays;

  int get activityCount => days.fold(0, (sum, d) => sum + d.activities.length);

  TripProposal applied(String tripId) => TripProposal(
    id: id,
    title: title,
    destination: destination,
    durationDays: durationDays,
    days: days,
    summary: summary,
    estimatedBudget: estimatedBudget,
    status: ProposalStatus.applied,
    appliedTripId: tripId,
    changedDays: changedDays,
  );
}

enum PlannerRole { user, assistant }

class PlannerMessage {
  const PlannerMessage({
    required this.id,
    required this.role,
    this.text = '',
    this.proposals = const [],
    this.streaming = false,
    this.failed = false,
  });

  final String id;
  final PlannerRole role;
  final String text;
  final List<TripProposal> proposals;
  final bool streaming;
  final bool failed;

  PlannerMessage copyWith({
    String? text,
    List<TripProposal>? proposals,
    bool? streaming,
    bool? failed,
  }) => PlannerMessage(
    id: id,
    role: role,
    text: text ?? this.text,
    proposals: proposals ?? this.proposals,
    streaming: streaming ?? this.streaming,
    failed: failed ?? this.failed,
  );
}

/// One decoded event of the assistant's streamed reply.
sealed class PlannerEvent {
  const PlannerEvent();
}

class TextDelta extends PlannerEvent {
  const TextDelta(this.text);
  final String text;
}

/// The assistant is calling a tool (search, brief, proposal...).
class ToolStarted extends PlannerEvent {
  const ToolStarted(this.name);
  final String name;
}

class ProposalReady extends PlannerEvent {
  const ProposalReady(this.proposal);
  final TripProposal proposal;
}

class StreamFailed extends PlannerEvent {
  const StreamFailed();
}

/// Result of applying a proposal to a trip.
class ApplyResult {
  const ApplyResult({required this.tripId, this.appliedCount = 0});

  final String tripId;
  final int appliedCount;
}

enum ApplyAction { createTrip, addToLinkedTrip, replaceLinkedDays }
