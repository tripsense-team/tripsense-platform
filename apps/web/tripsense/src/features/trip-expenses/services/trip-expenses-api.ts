import { apiClient, ApiError, type ApiClientOptions } from "@/services/api-client";
import type { ApiResponse } from "@/features/auth/types";
import type {
  CreateParticipantPayload,
  CommentPage,
  ExpenseComment,
  FinalizationDto,
  FinalizationPage,
  CreateSettlementPayload,
  ExpenseCategory,
  ExpenseDto,
  ExpenseLedgerOverviewDto,
  ExpensePageDto,
  ExpenseParticipantDto,
  HouseholdStatementDto,
  SettlementDto,
  UpdateParticipantPayload,
  UpsertExpensePayload,
} from "../types";

// A timeout does not prove a mutation failed. Callers retain their idempotency key for retries.
async function expenseRequest<T>(path: string, options: ApiClientOptions = {}): Promise<T> {
  const timeout = AbortSignal.timeout(20_000);
  try {
    return await apiClient<T>(path, { ...options, signal: options.signal ? AbortSignal.any([options.signal, timeout]) : timeout });
  } catch (error) {
    if (timeout.aborted) throw new ApiError("Expense request timed out", 408, { code: "EXPENSE_REQUEST_TIMEOUT" });
    throw error;
  }
}

export const tripExpensesApi = {
  async comments(tripId: string, expenseId: string | null, cursor?: string): Promise<CommentPage> {
    const path = expenseId ? 'expenses/' + encodeURIComponent(expenseId) : 'expense-ledger';
    const res = await expenseRequest<ApiResponse<CommentPage>>('/api/trips/' + encodeURIComponent(tripId) + '/' + path + '/comments' + (cursor ? '?cursor=' + encodeURIComponent(cursor) : ''));
    return res.data;
  },
  async createComment(tripId: string, expenseId: string | null, content: string, clientRequestId: string): Promise<ExpenseComment> {
    const path = expenseId ? 'expenses/' + encodeURIComponent(expenseId) : 'expense-ledger';
    const res = await expenseRequest<ApiResponse<ExpenseComment>>('/api/trips/' + encodeURIComponent(tripId) + '/' + path + '/comments', { method: 'POST', body: JSON.stringify({content,clientRequestId}) });
    return res.data;
  },
  async updateComment(tripId: string, id: string, version: number, content: string): Promise<ExpenseComment> {
    const res = await expenseRequest<ApiResponse<ExpenseComment>>('/api/trips/' + encodeURIComponent(tripId) + '/expense-comments/' + encodeURIComponent(id), { method:'PATCH', body:JSON.stringify({version,content}) });
    return res.data;
  },
  async deleteComment(tripId: string, id: string, version: number): Promise<void> {
    await expenseRequest('/api/trips/' + encodeURIComponent(tripId) + '/expense-comments/' + encodeURIComponent(id) + '?version=' + version, {method:'DELETE'});
  },
  async finalize(tripId: string, expectedRevision: number, clientRequestId: string): Promise<FinalizationDto> {
    const res = await expenseRequest<ApiResponse<FinalizationDto>>('/api/trips/' + encodeURIComponent(tripId) + '/expense-ledger/finalizations', {method:'POST',body:JSON.stringify({expectedRevision,clientRequestId})});
    return res.data;
  },
  async finalizations(tripId: string, cursor?: string): Promise<FinalizationPage> {
    const res = await expenseRequest<ApiResponse<FinalizationPage>>('/api/trips/' + encodeURIComponent(tripId) + '/expense-ledger/finalizations' + (cursor ? '?cursor=' + encodeURIComponent(cursor) : ''));
    return res.data;
  },
  async finalization(tripId: string, id: string): Promise<FinalizationDto> {
    const res = await expenseRequest<ApiResponse<FinalizationDto>>('/api/trips/' + encodeURIComponent(tripId) + '/expense-ledger/finalizations/' + encodeURIComponent(id));
    return res.data;
  },
  async reopen(tripId: string, expectedRevision: number, reason: string): Promise<ExpenseLedgerOverviewDto> {
    const res = await expenseRequest<ApiResponse<ExpenseLedgerOverviewDto>>('/api/trips/' + encodeURIComponent(tripId) + '/expense-ledger/reopen', {method:'POST',body:JSON.stringify({expectedRevision,reason})});
    return res.data;
  },
  async getOverview(tripId: string): Promise<ExpenseLedgerOverviewDto> {
    const res = await expenseRequest<ApiResponse<ExpenseLedgerOverviewDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expense-ledger`,
    );
    return res.data;
  },

  async createParticipant(
    tripId: string,
    payload: CreateParticipantPayload,
  ): Promise<ExpenseParticipantDto> {
    const res = await expenseRequest<ApiResponse<ExpenseParticipantDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expense-participants`,
      {
        method: "POST",
        body: JSON.stringify(payload),
      },
    );
    return res.data;
  },

  async updateParticipant(
    tripId: string,
    participantId: string,
    payload: UpdateParticipantPayload,
  ): Promise<ExpenseParticipantDto> {
    const res = await expenseRequest<ApiResponse<ExpenseParticipantDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expense-participants/${encodeURIComponent(participantId)}`,
      {
        method: "PATCH",
        body: JSON.stringify(payload),
      },
    );
    return res.data;
  },

  async deleteParticipant(tripId: string, participantId: string): Promise<void> {
    await expenseRequest<ApiResponse<void>>(
      `/api/trips/${encodeURIComponent(tripId)}/expense-participants/${encodeURIComponent(participantId)}`,
      { method: "DELETE" },
    );
  },

  async previewExpense(
    tripId: string,
    payload: UpsertExpensePayload,
    signal?: AbortSignal,
    editingExpenseId?: string,
  ): Promise<ExpenseDto> {
    const res = await expenseRequest<ApiResponse<ExpenseDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expenses${editingExpenseId ? `/${encodeURIComponent(editingExpenseId)}` : ""}/preview`,
      {
        method: "POST",
        body: JSON.stringify(payload),
        signal,
      },
    );
    return res.data;
  },

  async createExpense(tripId: string, payload: UpsertExpensePayload): Promise<ExpenseDto> {
    const res = await expenseRequest<ApiResponse<ExpenseDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expenses`,
      {
        method: "POST",
        body: JSON.stringify(payload),
      },
    );
    return res.data;
  },

  async listExpenses(
    tripId: string,
    params?: {
      category?: ExpenseCategory;
      participantId?: string;
      cursor?: string | number;
      limit?: number;
    },
  ): Promise<ExpensePageDto> {
    const query = new URLSearchParams();
    if (params?.category) query.set("category", params.category);
    if (params?.participantId) query.set("participantId", params.participantId);
    if (params?.cursor !== undefined) query.set("cursor", String(params.cursor));
    if (params?.limit !== undefined) query.set("limit", String(params.limit));
    const qs = query.toString();
    const res = await expenseRequest<ApiResponse<ExpensePageDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expenses${qs ? `?${qs}` : ""}`,
    );
    return res.data;
  },

  async updateExpense(
    tripId: string,
    expenseId: string,
    payload: UpsertExpensePayload,
  ): Promise<ExpenseDto> {
    const res = await expenseRequest<ApiResponse<ExpenseDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expenses/${encodeURIComponent(expenseId)}`,
      {
        method: "PATCH",
        body: JSON.stringify(payload),
      },
    );
    return res.data;
  },

  async deleteExpense(tripId: string, expenseId: string, version: number): Promise<void> {
    await expenseRequest<ApiResponse<void>>(
      `/api/trips/${encodeURIComponent(tripId)}/expenses/${encodeURIComponent(expenseId)}?version=${encodeURIComponent(String(version))}`,
      { method: "DELETE" },
    );
  },

  async getParticipantStatement(
    tripId: string,
    participantId: string,
  ): Promise<HouseholdStatementDto> {
    const res = await expenseRequest<ApiResponse<HouseholdStatementDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/expense-participants/${encodeURIComponent(participantId)}/statement`,
    );
    return res.data;
  },

  async createSettlement(
    tripId: string,
    payload: CreateSettlementPayload,
  ): Promise<SettlementDto> {
    const res = await expenseRequest<ApiResponse<SettlementDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/settlements`,
      {
        method: "POST",
        body: JSON.stringify(payload),
      },
    );
    return res.data;
  },

  async confirmSettlement(tripId: string, settlementId: string): Promise<SettlementDto> {
    const res = await expenseRequest<ApiResponse<SettlementDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/settlements/${encodeURIComponent(settlementId)}/confirm`,
      { method: "POST" },
    );
    return res.data;
  },

  async rejectSettlement(
    tripId: string,
    settlementId: string,
    note?: string,
  ): Promise<SettlementDto> {
    const res = await expenseRequest<ApiResponse<SettlementDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/settlements/${encodeURIComponent(settlementId)}/reject`,
      {
        method: "POST",
        body: JSON.stringify(note ? { note } : {}),
      },
    );
    return res.data;
  },

  async cancelSettlement(tripId: string, settlementId: string): Promise<SettlementDto> {
    const res = await expenseRequest<ApiResponse<SettlementDto>>(
      `/api/trips/${encodeURIComponent(tripId)}/settlements/${encodeURIComponent(settlementId)}/cancel`,
      { method: "POST" },
    );
    return res.data;
  },
};
