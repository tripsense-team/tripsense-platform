export const PENDING_AI_PROMPT_STORAGE_KEY = "tripsense:initial-ai-prompt";
export const PENDING_AI_PROMPT_TTL_MS = 5 * 60 * 1000;
export const MAX_AI_PROMPT_LENGTH = 2500;

export interface PendingAiPromptPayload {
  prompt: string;
  tripId?: string | null;
  createdAt: number;
}

function safeRemoveStorageItem(): void {
  if (typeof window === "undefined") return;
  try {
    window.sessionStorage.removeItem(PENDING_AI_PROMPT_STORAGE_KEY);
  } catch {
    // Ignore storage access failures in restricted browsing contexts.
  }
}

/**
 * Stores a one-time AI prompt handoff across route navigation with trip scoping and TTL.
 */
export function setPendingAiPrompt(
  prompt: string,
  tripId?: string | null,
  nowMs: number = Date.now(),
): void {
  if (typeof window === "undefined") return;
  const trimmed = prompt.trim();
  if (!trimmed) return;

  const payload: PendingAiPromptPayload = {
    prompt: trimmed,
    tripId: tripId ?? null,
    createdAt: nowMs,
  };
  try {
    window.sessionStorage.setItem(
      PENDING_AI_PROMPT_STORAGE_KEY,
      JSON.stringify(payload),
    );
  } catch {
    // Ignore storage quota / privacy-mode errors gracefully.
  }
}

function readRawPendingAiPrompt(
  nowMs: number,
): PendingAiPromptPayload | null {
  if (typeof window === "undefined") return null;
  let raw: string | null = null;
  try {
    raw = window.sessionStorage.getItem(PENDING_AI_PROMPT_STORAGE_KEY);
  } catch {
    return null;
  }
  if (!raw || !raw.trim()) {
    return null;
  }

  try {
    const parsed = JSON.parse(raw) as Partial<PendingAiPromptPayload>;
    if (parsed && typeof parsed === "object" && typeof parsed.prompt === "string") {
      const trimmed = parsed.prompt.trim();
      const createdAt =
        typeof parsed.createdAt === "number" && Number.isFinite(parsed.createdAt)
          ? parsed.createdAt
          : nowMs;
      if (!trimmed || nowMs - createdAt > PENDING_AI_PROMPT_TTL_MS) {
        safeRemoveStorageItem();
        return null;
      }
      return {
        prompt: trimmed,
        tripId: typeof parsed.tripId === "string" ? parsed.tripId : null,
        createdAt,
      };
    }
  } catch {
    // Support legacy plain-string handoff payloads written directly to sessionStorage.
  }

  return {
    prompt: raw.trim(),
    tripId: null,
    createdAt: nowMs,
  };
}

/**
 * Inspects whether a valid pending AI prompt exists for the target trip without consuming it.
 */
export function peekPendingAiPrompt(
  expectedTripId?: string | null,
  nowMs: number = Date.now(),
): PendingAiPromptPayload | null {
  const payload = readRawPendingAiPrompt(nowMs);
  if (!payload) return null;

  if (payload.tripId && payload.tripId !== expectedTripId) {
    return null;
  }
  return payload;
}

/**
 * Atomically consumes a matching pending AI prompt right before dispatching `sendMessage`.
 */
export function consumePendingAiPrompt(
  expectedTripId?: string | null,
  nowMs: number = Date.now(),
): PendingAiPromptPayload | null {
  const payload = peekPendingAiPrompt(expectedTripId, nowMs);
  if (!payload) return null;
  safeRemoveStorageItem();
  return payload;
}
