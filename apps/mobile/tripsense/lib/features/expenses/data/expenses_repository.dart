import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/gateway_client.dart';
import '../domain/expenses.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>(
  (ref) => ExpensesRepository(ref.watch(gatewayClientProvider)),
);

/// A v4 UUID. The backend uses it to drop a repeated create after a retry.
String newRequestId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

class ExpensesRepository {
  ExpensesRepository(this._dio);

  final Dio _dio;

  String _trip(String id) => '/api/trips/${Uri.encodeComponent(id)}';

  Future<ExpenseLedger> ledger(String tripId) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${_trip(tripId)}/expense-ledger',
    );
    return ExpenseLedger.fromJson(asJsonMap(response.data?['data']));
  });

  Future<List<Expense>> expenses(String tripId) => guardApi(() async {
    final all = <Expense>[];
    String? cursor;
    // Bounded, so a cursor that never ends cannot loop forever.
    for (var page = 0; page < 50; page++) {
      final response = await _dio.get<Map<String, dynamic>>(
        '${_trip(tripId)}/expenses',
        queryParameters: {'limit': 50, 'cursor': ?cursor},
      );
      final data = asJsonMap(response.data?['data']);
      all.addAll(asJsonList(data['items']).map(Expense.fromJson));
      final next = data['nextCursor']?.toString();
      if (next == null || next.isEmpty || next == cursor) break;
      cursor = next;
    }
    return all;
  });

  Future<void> save(
    String tripId,
    ExpenseDraft draft, {
    required String requestId,
    Expense? existing,
  }) => guardApi(() async {
    final body = draft.toJson(requestId: requestId, existing: existing);
    if (existing == null) {
      await _dio.post<Object?>('${_trip(tripId)}/expenses', data: body);
    } else {
      await _dio.patch<Object?>(
        '${_trip(tripId)}/expenses/${existing.id}',
        data: body,
      );
    }
  });

  Future<void> delete(String tripId, Expense expense) => guardApi(() async {
    await _dio.delete<Object?>(
      '${_trip(tripId)}/expenses/${expense.id}',
      queryParameters: {'version': expense.version},
    );
  });

  Future<void> addCompanion(String tripId, String name) => guardApi(() async {
    await _dio.post<Object?>(
      '${_trip(tripId)}/expense-participants',
      data: {'displayName': name},
    );
  });

  Future<void> removeCompanion(String tripId, String participantId) =>
      guardApi(() async {
        await _dio.delete<Object?>(
          '${_trip(tripId)}/expense-participants/$participantId',
        );
      });

  Future<void> recordSettlement(String tripId, SuggestedTransfer t) =>
      guardApi(() async {
        await _dio.post<Object?>(
          '${_trip(tripId)}/settlements',
          data: {
            'clientRequestId': newRequestId(),
            'fromParticipantId': t.from,
            'toParticipantId': t.to,
            'amountMinor': t.amountMinor,
          },
        );
      });

  /// [action] is one of `confirm`, `reject`, `cancel`.
  Future<void> resolveSettlement(String tripId, String id, String action) =>
      guardApi(() async {
        await _dio.post<Object?>(
          '${_trip(tripId)}/settlements/$id/$action',
          data: action == 'reject' ? <String, Object?>{} : null,
        );
      });

  Future<void> finalize(String tripId, int revision) => guardApi(() async {
    await _dio.post<Object?>(
      '${_trip(tripId)}/expense-ledger/finalizations',
      data: {'clientRequestId': newRequestId(), 'expectedRevision': revision},
    );
  });

  Future<void> reopen(String tripId, int revision, String reason) =>
      guardApi(() async {
        await _dio.post<Object?>(
          '${_trip(tripId)}/expense-ledger/reopen',
          data: {'expectedRevision': revision, 'reason': reason},
        );
      });
}
