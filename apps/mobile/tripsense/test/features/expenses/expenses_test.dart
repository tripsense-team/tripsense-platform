import 'package:flutter_test/flutter_test.dart';
import 'package:trip/features/expenses/data/expenses_repository.dart';
import 'package:trip/features/expenses/domain/expenses.dart';
import 'package:trip/features/expenses/presentation/expense_labels.dart';

void main() {
  Expense expense(String method, List<Object> weights) => Expense.fromJson({
    'id': 'e1',
    'version': 3,
    'title': 'Dinner',
    'category': 'FOOD',
    'amountMinor': 300000,
    'payerParticipantId': 'a',
    'splitMethod': method,
    'shares': [
      for (final w in weights) {'participantId': '$w', 'weight': w},
    ],
  });

  test('itemised and unevenly weighted expenses are not editable here', () {
    expect(expense('SHARES', [1, 1]).editableHere, isTrue);
    expect(expense('EXACT', []).editableHere, isTrue);
    expect(expense('SHARES', [1, 2]).editableHere, isFalse);
    expect(expense('ITEMIZED', []).editableHere, isFalse);
  });

  test('a new even split sends a request id and weight 1', () {
    const draft = ExpenseDraft(
      title: 'Taxi',
      category: ExpenseCategory.transport,
      amountMinor: 120000,
      payerId: 'a',
      participantIds: ['a', 'b'],
    );
    final json = draft.toJson(requestId: 'r1');
    expect(json['clientRequestId'], 'r1');
    expect(json['category'], 'TRANSPORT');
    expect(json['splitMethod'], 'SHARES');
    expect(json['shares'], [
      {'participantId': 'a', 'weight': 1},
      {'participantId': 'b', 'weight': 1},
    ]);
  });

  test('an edited exact split sends the version and per-person amounts', () {
    const draft = ExpenseDraft(
      title: 'Dinner',
      category: ExpenseCategory.food,
      amountMinor: 300000,
      payerId: 'a',
      participantIds: ['a'],
      exactMinor: {'a': 300000},
    );
    final json = draft.toJson(requestId: 'r1', existing: expense('EXACT', []));
    expect(json.containsKey('clientRequestId'), isFalse);
    expect(json['version'], 3);
    expect(json['shares'], [
      {'participantId': 'a', 'amountMinor': 300000},
    ]);
  });

  test('money is parsed into minor units', () {
    expect(parseMoney('1.250.000', 0), 1250000);
    expect(parseMoney('12,5', 2), 1250);
    expect(parseMoney('abc', 0), isNull);
    expect(parseMoney('', 2), isNull);
  });

  test('ledger reads balances and the finalized state', () {
    final ledger = ExpenseLedger.fromJson({
      'revision': 7,
      'currency': 'VND',
      'currencyScale': 0,
      'editable': true,
      'ledgerState': 'FINALIZED',
      'me': {'participantId': 'a', 'householdNetRoundedMinor': -50000},
      'budget': {'budgetMinor': null},
    });
    expect(ledger.revision, 7);
    expect(ledger.myNetMinor, -50000);
    expect(ledger.canChange, isFalse);
    expect(ledger.budgetMinor, isNull);
  });

  test('request ids are v4 UUIDs', () {
    expect(
      newRequestId(),
      matches(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ),
    );
  });
}
