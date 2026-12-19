/// Shared trip expenses, as served by trip-service's expense ledger.
library;

enum ExpenseCategory { food, lodging, transport, ticket, shopping, other }

String _wire(Enum value) => value.name.toUpperCase();

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

int? _intOrNull(Object? v) => v == null ? null : _int(v);

List<Map<String, dynamic>> _list(Object? v) => [
  if (v is List)
    for (final e in v)
      if (e is Map) e.cast<String, dynamic>(),
];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};

class ExpenseParticipant {
  const ExpenseParticipant({
    required this.id,
    required this.name,
    required this.isGuest,
    this.userId,
    this.active = true,
  });

  factory ExpenseParticipant.fromJson(Map<String, dynamic> j) =>
      ExpenseParticipant(
        id: '${j['id']}',
        name: '${j['displayName'] ?? ''}',
        isGuest: j['userId'] == null,
        userId: j['userId']?.toString(),
        active: (j['status'] ?? 'ACTIVE') == 'ACTIVE',
      );

  final String id;
  final String name;
  final String? userId;

  /// A companion without a TripSense account.
  final bool isGuest;
  final bool active;
}

class SuggestedTransfer {
  const SuggestedTransfer(this.from, this.to, this.amountMinor);

  final String from;
  final String to;
  final int amountMinor;
}

enum SettlementStatus { pending, confirmed, rejected, cancelled }

class Settlement {
  const Settlement({
    required this.id,
    required this.from,
    required this.to,
    required this.amountMinor,
    required this.status,
  });

  factory Settlement.fromJson(Map<String, dynamic> j) => Settlement(
    id: '${j['id']}',
    from: '${j['fromParticipantId']}',
    to: '${j['toParticipantId']}',
    amountMinor: _int(j['amountMinor']),
    status: switch (j['status']) {
      'CONFIRMED' => SettlementStatus.confirmed,
      'REJECTED' => SettlementStatus.rejected,
      'CANCELLED' => SettlementStatus.cancelled,
      _ => SettlementStatus.pending,
    },
  );

  final String id;
  final String from;
  final String to;
  final int amountMinor;
  final SettlementStatus status;
}

class ExpenseLedger {
  const ExpenseLedger({
    required this.revision,
    required this.currency,
    required this.scale,
    required this.editable,
    required this.totalMinor,
    required this.participants,
    required this.transfers,
    required this.settlements,
    required this.finalized,
    required this.isOwner,
    required this.myNetMinor,
    this.myParticipantId,
    this.budgetMinor,
    this.remainingMinor,
    this.overrunMinor,
  });

  factory ExpenseLedger.fromJson(Map<String, dynamic> j) {
    final me = _map(j['me']);
    final budget = _map(j['budget']);
    return ExpenseLedger(
      revision: _int(j['revision']),
      currency: '${j['currency'] ?? 'VND'}',
      scale: _int(j['currencyScale']),
      editable: j['editable'] == true,
      totalMinor: _int(j['totalGroupSpentMinor']),
      participants: [
        for (final p in _list(j['participants']))
          ExpenseParticipant.fromJson(p),
      ],
      transfers: [
        for (final t in _list(_map(j['plan'])['transfers']))
          SuggestedTransfer(
            '${t['fromParticipantId']}',
            '${t['toParticipantId']}',
            _int(t['amountMinor']),
          ),
      ],
      settlements: [
        for (final s in _list(j['settlements'])) Settlement.fromJson(s),
      ],
      finalized: j['ledgerState'] == 'FINALIZED',
      isOwner: me['isOwner'] == true,
      myParticipantId: me['participantId']?.toString(),
      myNetMinor: _int(me['householdNetRoundedMinor']),
      budgetMinor: _intOrNull(budget['budgetMinor']),
      remainingMinor: _intOrNull(budget['remainingMinor']),
      overrunMinor: _intOrNull(budget['overrunMinor']),
    );
  }

  /// Members come without a display name; [byUserId] supplies theirs.
  ExpenseLedger withNames(Map<String, String> byUserId) => ExpenseLedger(
    revision: revision,
    currency: currency,
    scale: scale,
    editable: editable,
    totalMinor: totalMinor,
    participants: [
      for (final p in participants)
        ExpenseParticipant(
          id: p.id,
          name: p.name.trim().isEmpty || p.name == 'null'
              ? byUserId[p.userId] ?? '?'
              : p.name,
          userId: p.userId,
          isGuest: p.isGuest,
          active: p.active,
        ),
    ],
    transfers: transfers,
    settlements: settlements,
    finalized: finalized,
    isOwner: isOwner,
    myNetMinor: myNetMinor,
    myParticipantId: myParticipantId,
    budgetMinor: budgetMinor,
    remainingMinor: remainingMinor,
    overrunMinor: overrunMinor,
  );

  final int revision;
  final String currency;
  final int scale;
  final bool editable;
  final int totalMinor;
  final List<ExpenseParticipant> participants;
  final List<SuggestedTransfer> transfers;
  final List<Settlement> settlements;
  final bool finalized;
  final bool isOwner;
  final String? myParticipantId;

  /// Positive: the group owes me. Negative: I owe the group.
  final int myNetMinor;
  final int? budgetMinor;
  final int? remainingMinor;
  final int? overrunMinor;

  bool get overBudget => (overrunMinor ?? 0) > 0;
  bool get canChange => editable && !finalized;

  String nameOf(String participantId) =>
      participants.where((p) => p.id == participantId).firstOrNull?.name ?? '?';
}

class ExpenseShare {
  const ExpenseShare(this.participantId, this.weight, this.shareMinor);

  final String participantId;
  final double? weight;
  final int shareMinor;
}

class Expense {
  const Expense({
    required this.id,
    required this.version,
    required this.title,
    required this.category,
    required this.amountMinor,
    required this.payerId,
    required this.splitMethod,
    required this.visibility,
    required this.shares,
    this.spentAt,
    this.note,
  });

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
    id: '${j['id']}',
    version: _int(j['version']),
    title: '${j['title'] ?? ''}',
    category:
        ExpenseCategory.values
            .where((c) => _wire(c) == j['category'])
            .firstOrNull ??
        ExpenseCategory.other,
    amountMinor: _int(j['amountMinor']),
    payerId: '${j['payerParticipantId']}',
    splitMethod: '${j['splitMethod'] ?? 'SHARES'}',
    visibility: '${j['visibility'] ?? 'GROUP'}',
    shares: [
      for (final s in _list(j['shares']))
        ExpenseShare(
          '${s['participantId']}',
          double.tryParse('${s['weight']}'),
          _int(s['shareMinor']),
        ),
    ],
    spentAt: DateTime.tryParse('${j['spentAt']}'),
    note: j['note']?.toString(),
  );

  final String id;
  final int version;
  final String title;
  final ExpenseCategory category;
  final int amountMinor;
  final String payerId;
  final String splitMethod;
  final String visibility;
  final List<ExpenseShare> shares;
  final DateTime? spentAt;
  final String? note;

  /// Itemised bills and uneven weights are edited on the web: saving them
  /// from the simpler mobile form would flatten them.
  bool get editableHere =>
      splitMethod == 'EXACT' ||
      (splitMethod == 'SHARES' &&
          shares.map((s) => s.weight).toSet().length <= 1);
}

/// What the add/edit form sends. [exactMinor] null means "split evenly".
class ExpenseDraft {
  const ExpenseDraft({
    required this.title,
    required this.category,
    required this.amountMinor,
    required this.payerId,
    required this.participantIds,
    this.exactMinor,
  });

  final String title;
  final ExpenseCategory category;
  final int amountMinor;
  final String payerId;
  final List<String> participantIds;
  final Map<String, int>? exactMinor;

  Map<String, Object?> toJson({
    required String requestId,
    Expense? existing,
  }) => {
    if (existing == null) 'clientRequestId': requestId,
    if (existing != null) 'version': existing.version,
    'title': title,
    'category': _wire(category),
    'amountMinor': amountMinor,
    'spentAt': (existing?.spentAt ?? DateTime.now()).toUtc().toIso8601String(),
    'visibility': existing?.visibility ?? 'GROUP',
    'payerParticipantId': payerId,
    'splitMethod': exactMinor == null ? 'SHARES' : 'EXACT',
    'shares': [
      for (final id in participantIds)
        {
          'participantId': id,
          if (exactMinor == null)
            'weight': 1
          else
            'amountMinor': exactMinor![id],
        },
    ],
    'note': existing?.note,
  };
}
