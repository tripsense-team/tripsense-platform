import { authenticatedFetch } from "@/services/api-client";
import { shareVisibleStream } from "@/services/shared-visible-stream";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import type {
  CollaborationChangeEvent,
  TripItemEngagementEvent,
} from "../types";
import type { TripExpenseRealtimeEvent } from "@/features/trip-expenses";
import type { ExpenseCommentEvent } from "@/features/trip-expenses/types";

export interface CollaborationEventCallbacks {
  onConnected?: (revision: number) => void;
  onEvent: (event: CollaborationChangeEvent) => void;
  onEngagementEvent?: (event: TripItemEngagementEvent) => void;
  onExpenseEvent?: (event: TripExpenseRealtimeEvent) => void;
  onExpenseCommentEvent?: (event: ExpenseCommentEvent) => void;
  onResyncRequired: () => void | Promise<void>;
}

export async function streamCollaborationEvents(
  tripId: string,
  afterRevision: number,
  callbacks: CollaborationEventCallbacks,
  signal: AbortSignal,
): Promise<void> {
  const auth = useAuthStore.getState();
  return shareVisibleStream<string>({
    key: `trip-collaboration:${auth.user?.id ?? "guest"}:${auth.authVersion}:${tripId}`,
    signal,
    receive: (frame) => parseCollaborationEventFrame(frame, callbacks),
    remember: (frame) => /^event:\s*trip\.connected$/m.test(frame),
    resume: () => { void callbacks.onResyncRequired(); },
    run: (transportSignal, emit) => readCollaborationEvents(
      tripId, afterRevision, emit, transportSignal,
    ),
  });
}

async function readCollaborationEvents(
  tripId: string,
  afterRevision: number,
  emit: (frame: string) => void,
  signal: AbortSignal,
): Promise<void> {
  const response = await authenticatedFetch(
    `/api/trips/${encodeURIComponent(tripId)}/collaboration/events?afterRevision=${afterRevision}`,
    {
      headers: {
        Accept: "text/event-stream",
        "Last-Event-ID": String(afterRevision),
      },
      signal,
    },
  );

  if (response.status === 410) {
    emit("event: trip.resync-required\ndata: {}");
    return;
  }
  if (!response.ok || !response.body) {
    throw new Error("Collaboration stream is unavailable");
  }

  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let buffer = "";

  while (!signal.aborted) {
    const { done, value } = await reader.read();
    if (done) return;
    buffer += decoder.decode(value, { stream: true }).replace(/\r\n/g, "\n");

    let boundary = buffer.indexOf("\n\n");
    while (boundary >= 0) {
      const frame = buffer.slice(0, boundary);
      buffer = buffer.slice(boundary + 2);
      emit(frame);
      boundary = buffer.indexOf("\n\n");
    }
  }
}

export function parseCollaborationEventFrame(
  frame: string,
  callbacks: CollaborationEventCallbacks,
): void {
  if (!frame) return;
  let eventName = "message";
  const data: string[] = [];
  for (const line of frame.split("\n")) {
    if (line.startsWith("event:")) eventName = line.slice(6).trim();
    if (line.startsWith("data:")) data.push(line.slice(5).trimStart());
  }
  if (data.length === 0) return;

  const parsed = JSON.parse(data.join("\n")) as unknown;
  if (eventName === "trip.resync-required") {
    void callbacks.onResyncRequired();
    return;
  }
  if (eventName === "trip-expense-comment" && parsed && typeof parsed === "object") {
    const event = parsed as ExpenseCommentEvent;
    if (event.type === "COMMENT_CHANGED" && typeof event.tripId === "string" && typeof event.commentId === "string") {
      callbacks.onExpenseCommentEvent?.(event);
    }
    return;
  }
  if (eventName === "trip.connected") {
    const revision = Number((parsed as { revision?: unknown }).revision ?? 0);
    callbacks.onConnected?.(revision);
    return;
  }
  if (eventName === "trip-change" && isCollaborationEvent(parsed)) {
    callbacks.onEvent(parsed);
    return;
  }
  if (eventName === "trip-engagement" && isEngagementEvent(parsed)) {
    callbacks.onEngagementEvent?.(parsed);
    return;
  }
  if (eventName === "trip-expense" && isExpenseEvent(parsed)) {
    callbacks.onExpenseEvent?.(parsed);
  }
}

function isExpenseEvent(value: unknown): value is TripExpenseRealtimeEvent {
  if (!value || typeof value !== "object") return false;
  const candidate = value as Partial<TripExpenseRealtimeEvent>;
  return (
    typeof candidate.eventId === "string" &&
    candidate.type === "EXPENSE_LEDGER_CHANGED" &&
    typeof candidate.tripId === "string" &&
    typeof candidate.ledgerRevision === "number"
  );
}

function isEngagementEvent(value: unknown): value is TripItemEngagementEvent {
  if (!value || typeof value !== "object") return false;
  const candidate = value as Partial<TripItemEngagementEvent>;
  return (
    typeof candidate.eventId === "string" &&
    typeof candidate.tripId === "string" &&
    typeof candidate.itemId === "string" &&
    typeof candidate.kind === "string"
  );
}

function isCollaborationEvent(value: unknown): value is CollaborationChangeEvent {
  if (!value || typeof value !== "object") return false;
  const candidate = value as Partial<CollaborationChangeEvent>;
  return (
    typeof candidate.eventId === "string" &&
    typeof candidate.tripId === "string" &&
    typeof candidate.revision === "number" &&
    typeof candidate.type === "string"
  );
}
