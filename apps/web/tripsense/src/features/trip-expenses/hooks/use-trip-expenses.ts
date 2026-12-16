"use client";

import * as React from "react";
import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { tripExpensesApi } from "../services/trip-expenses-api";
import type {
  CreateParticipantPayload,
  CreateSettlementPayload,
  TripExpenseRealtimeEvent,
  UpdateParticipantPayload,
  UpsertExpensePayload,
} from "../types";

export function tripExpenseKeys(tripId: string) {
  return {
    all: ["trip-expenses", tripId] as const,
    overview: ["trip-expenses", tripId, "overview"] as const,
    list: ["trip-expenses", tripId, "list", "pages"] as const,
    statement: (participantId: string) =>
      ["trip-expenses", tripId, "statement", participantId] as const,
  };
}

export function useTripExpenses(tripId: string | null | undefined, enabled = true) {
  const safeTripId = tripId ?? "";
  const queryClient = useQueryClient();
  const keys = React.useMemo(() => tripExpenseKeys(safeTripId), [safeTripId]);
  const isEnabled = Boolean(safeTripId) && enabled;

  const overviewQuery = useQuery({
    queryKey: keys.overview,
    queryFn: () => tripExpensesApi.getOverview(safeTripId),
    enabled: isEnabled,
    staleTime: 15_000,
  });

  const expensesQuery = useInfiniteQuery({
    queryKey: keys.list,
    queryFn: ({ pageParam }) => tripExpensesApi.listExpenses(safeTripId, { limit: 100, cursor: pageParam }),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: page => page.nextCursor ?? undefined,
    enabled: isEnabled,
    staleTime: 15_000,
  });

  const revisionRef = React.useRef<number>(0);
  const settlementRequestIds = React.useRef(new Map<string, string>());
  React.useEffect(() => {
    if (overviewQuery.data?.revision !== undefined) {
      revisionRef.current = overviewQuery.data.revision;
    }
  }, [overviewQuery.data?.revision]);

  const invalidateAll = React.useCallback(() => {
    if (!safeTripId) return;
    void queryClient.invalidateQueries({ queryKey: keys.all });
  }, [queryClient, safeTripId, keys.all]);

  // Listen to SSE "trip-expense" and reconnect events broadcast from useCollaborativeItinerarySync
  React.useEffect(() => {
    if (!isEnabled || typeof window === "undefined") return;

    const handleRealtimeEvent = (raw: Event) => {
      const custom = raw as CustomEvent<TripExpenseRealtimeEvent>;
      const detail = custom.detail;
      if (!detail || detail.tripId !== safeTripId) return;
      if (detail.ledgerRevision > revisionRef.current) {
        invalidateAll();
      }
    };

    const handleResync = (raw: Event) => {
      const custom = raw as CustomEvent<{ tripId?: string }>;
      if (!custom.detail?.tripId || custom.detail.tripId === safeTripId) {
        invalidateAll();
      }
    };

    const handleComment = (raw: Event) => {
      const event = (raw as CustomEvent<{ tripId: string; expenseId: string | null }>).detail;
      if (event?.tripId !== safeTripId) return;
      void queryClient.invalidateQueries({ queryKey: event.expenseId ? keys.list : keys.overview });
    };

    window.addEventListener("tripsense:trip-expense", handleRealtimeEvent);
    window.addEventListener("tripsense:expense-comment", handleComment);
    window.addEventListener("tripsense:trip-engagement-resync", handleResync);
    return () => {
      window.removeEventListener("tripsense:trip-expense", handleRealtimeEvent);
      window.removeEventListener("tripsense:expense-comment", handleComment);
      window.removeEventListener("tripsense:trip-engagement-resync", handleResync);
    };
  }, [isEnabled, safeTripId, invalidateAll, queryClient, keys]);

  const createParticipantMutation = useMutation({
    mutationFn: (payload: CreateParticipantPayload) =>
      tripExpensesApi.createParticipant(safeTripId, payload),
    onSuccess: invalidateAll,
  });

  const updateParticipantMutation = useMutation({
    mutationFn: ({
      participantId,
      payload,
    }: {
      participantId: string;
      payload: UpdateParticipantPayload;
    }) => tripExpensesApi.updateParticipant(safeTripId, participantId, payload),
    onSuccess: invalidateAll,
  });

  const deleteParticipantMutation = useMutation({
    mutationFn: (participantId: string) =>
      tripExpensesApi.deleteParticipant(safeTripId, participantId),
    onSuccess: invalidateAll,
  });

  const createExpenseMutation = useMutation({
    mutationFn: (payload: UpsertExpensePayload) =>
      tripExpensesApi.createExpense(safeTripId, payload),
    onSuccess: invalidateAll,
  });

  const updateExpenseMutation = useMutation({
    mutationFn: ({
      expenseId,
      payload,
    }: {
      expenseId: string;
      payload: UpsertExpensePayload;
    }) => tripExpensesApi.updateExpense(safeTripId, expenseId, payload),
    onSuccess: invalidateAll,
  });

  const deleteExpenseMutation = useMutation({
    mutationFn: ({ expenseId, version }: { expenseId: string; version: number }) =>
      tripExpensesApi.deleteExpense(safeTripId, expenseId, version),
    onSuccess: invalidateAll,
  });

  const createSettlementMutation = useMutation({
    mutationFn: async (payload: CreateSettlementPayload) => {
      const key = JSON.stringify({ ...payload, clientRequestId: undefined });
      const requestId = settlementRequestIds.current.get(key) ?? payload.clientRequestId;
      settlementRequestIds.current.set(key, requestId);
      const result = await tripExpensesApi.createSettlement(safeTripId, { ...payload, clientRequestId: requestId });
      settlementRequestIds.current.delete(key);
      return result;
    },
    onSuccess: invalidateAll,
  });

  const confirmSettlementMutation = useMutation({
    mutationFn: (settlementId: string) =>
      tripExpensesApi.confirmSettlement(safeTripId, settlementId),
    onSuccess: invalidateAll,
  });

  const rejectSettlementMutation = useMutation({
    mutationFn: ({ settlementId, note }: { settlementId: string; note?: string }) =>
      tripExpensesApi.rejectSettlement(safeTripId, settlementId, note),
    onSuccess: invalidateAll,
  });

  const cancelSettlementMutation = useMutation({
    mutationFn: (settlementId: string) =>
      tripExpensesApi.cancelSettlement(safeTripId, settlementId),
    onSuccess: invalidateAll,
  });

  return {
    overview: overviewQuery.data ?? null,
    expenses: expensesQuery.data?.pages.flatMap(page => page.items) ?? [],
    hasMoreExpenses: expensesQuery.hasNextPage,
    loadMoreExpenses: expensesQuery.fetchNextPage,
    isLoadingMoreExpenses: expensesQuery.isFetchingNextPage,
    loadMoreExpensesError: expensesQuery.isFetchNextPageError ? expensesQuery.error : null,
    isLoading: overviewQuery.isLoading || expensesQuery.isLoading,
    error: overviewQuery.error ?? (expensesQuery.isFetchNextPageError ? null : expensesQuery.error) ?? null,
    refetch: invalidateAll,
    createParticipant: createParticipantMutation.mutateAsync,
    updateParticipant: updateParticipantMutation.mutateAsync,
    deleteParticipant: deleteParticipantMutation.mutateAsync,
    createExpense: createExpenseMutation.mutateAsync,
    updateExpense: updateExpenseMutation.mutateAsync,
    deleteExpense: deleteExpenseMutation.mutateAsync,
    createSettlement: createSettlementMutation.mutateAsync,
    confirmSettlement: confirmSettlementMutation.mutateAsync,
    rejectSettlement: rejectSettlementMutation.mutateAsync,
    cancelSettlement: cancelSettlementMutation.mutateAsync,
    isMutating:
      createExpenseMutation.isPending ||
      updateExpenseMutation.isPending ||
      deleteExpenseMutation.isPending ||
      createSettlementMutation.isPending ||
      confirmSettlementMutation.isPending,
  };
}

export function useHouseholdStatement(
  tripId: string | null | undefined,
  participantId: string | null | undefined,
) {
  const safeTripId = tripId ?? "";
  const safeParticipantId = participantId ?? "";
  return useQuery({
    queryKey: tripExpenseKeys(safeTripId).statement(safeParticipantId),
    queryFn: () => tripExpensesApi.getParticipantStatement(safeTripId, safeParticipantId),
    enabled: Boolean(safeTripId) && Boolean(safeParticipantId),
  });
}
