import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  consumePendingAiPrompt,
  peekPendingAiPrompt,
  PENDING_AI_PROMPT_STORAGE_KEY,
  PENDING_AI_PROMPT_TTL_MS,
  setPendingAiPrompt,
} from "../pending-ai-prompt";

describe("pending-ai-prompt", () => {
  beforeEach(() => {
    window.sessionStorage.clear();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it("peeks without deleting and atomically consumes once", () => {
    setPendingAiPrompt("Lên lịch trình 3 ngày ở Đà Nẵng", "trip-dn-1", 1_000);

    const peeked1 = peekPendingAiPrompt("trip-dn-1", 1_100);
    const peeked2 = peekPendingAiPrompt("trip-dn-1", 1_200);
    expect(peeked1?.prompt).toBe("Lên lịch trình 3 ngày ở Đà Nẵng");
    expect(peeked2?.prompt).toBe("Lên lịch trình 3 ngày ở Đà Nẵng");

    const consumed = consumePendingAiPrompt("trip-dn-1", 1_300);
    expect(consumed?.prompt).toBe("Lên lịch trình 3 ngày ở Đà Nẵng");
    expect(peekPendingAiPrompt("trip-dn-1", 1_400)).toBeNull();
    expect(consumePendingAiPrompt("trip-dn-1", 1_400)).toBeNull();
  });

  it("does not dispatch or consume prompt scoped to a different tripId", () => {
    setPendingAiPrompt("Gợi ý ăn tối ở Đà Nẵng", "trip-dn-1", 1_000);

    expect(peekPendingAiPrompt("trip-hn-2", 1_100)).toBeNull();
    expect(consumePendingAiPrompt("trip-hn-2", 1_100)).toBeNull();

    // Still preserved for the intended trip
    expect(consumePendingAiPrompt("trip-dn-1", 1_200)?.prompt).toBe(
      "Gợi ý ăn tối ở Đà Nẵng",
    );
  });

  it("expires and clears stale prompts past TTL", () => {
    setPendingAiPrompt("Prompt đã quá hạn", "trip-dn-1", 1_000);

    const expiredAt = 1_000 + PENDING_AI_PROMPT_TTL_MS + 1;
    expect(peekPendingAiPrompt("trip-dn-1", expiredAt)).toBeNull();
    expect(
      window.sessionStorage.getItem(PENDING_AI_PROMPT_STORAGE_KEY),
    ).toBeNull();
  });

  it("supports legacy plain-string sessionStorage entries", () => {
    window.sessionStorage.setItem(
      PENDING_AI_PROMPT_STORAGE_KEY,
      "  Legacy itinerary prompt  ",
    );

    const consumed = consumePendingAiPrompt("trip-any", 5_000);
    expect(consumed?.prompt).toBe("Legacy itinerary prompt");
    expect(
      window.sessionStorage.getItem(PENDING_AI_PROMPT_STORAGE_KEY),
    ).toBeNull();
  });

  it("dispatches pending prompt exactly once under React StrictMode and delayed history load", async () => {
    vi.useFakeTimers();
    setPendingAiPrompt("Lên lịch trình ẩm thực Đà Nẵng", "trip-dn-1");
    const mockSendMessage = vi.fn();
    const mockSyncTripContext = vi.fn();

    function Harness({
      chatId,
      tripIdParam,
      isHistoryLoading,
    }: {
      chatId: string;
      tripIdParam: string;
      isHistoryLoading: boolean;
    }) {
      const sendMessageRef = React.useRef(mockSendMessage);
      const dispatchedRef = React.useRef<string | null>(null);

      React.useEffect(() => {
        if (!tripIdParam || isHistoryLoading) return;
        const dispatchKey = `${chatId}:${tripIdParam}`;
        if (dispatchedRef.current === dispatchKey) return;
        if (!peekPendingAiPrompt(tripIdParam)) return;

        const timer = window.setTimeout(() => {
          if (dispatchedRef.current === dispatchKey) return;
          const payload = consumePendingAiPrompt(tripIdParam);
          if (!payload) return;
          dispatchedRef.current = dispatchKey;
          mockSyncTripContext({ tripId: tripIdParam });
          sendMessageRef.current({
            parts: [{ text: payload.prompt, type: "text" }],
            role: "user",
          });
        }, 60);

        return () => window.clearTimeout(timer);
      }, [chatId, tripIdParam, isHistoryLoading]);

      return null;
    }

    const container = document.createElement("div");
    const root = createRoot(container);

    // Mount with isHistoryLoading=true inside React.StrictMode
    await act(async () => {
      root.render(
        React.createElement(
          React.StrictMode,
          null,
          React.createElement(Harness, {
            chatId: "chat-1",
            tripIdParam: "trip-dn-1",
            isHistoryLoading: true,
          }),
        ),
      );
    });
    await act(async () => {
      vi.advanceTimersByTime(100);
    });
    expect(mockSendMessage).not.toHaveBeenCalled();

    // Finish loading history inside React.StrictMode
    await act(async () => {
      root.render(
        React.createElement(
          React.StrictMode,
          null,
          React.createElement(Harness, {
            chatId: "chat-1",
            tripIdParam: "trip-dn-1",
            isHistoryLoading: false,
          }),
        ),
      );
    });
    await act(async () => {
      vi.advanceTimersByTime(100);
    });

    expect(mockSyncTripContext).toHaveBeenCalledWith({ tripId: "trip-dn-1" });
    expect(mockSendMessage).toHaveBeenCalledTimes(1);
    expect(mockSendMessage).toHaveBeenCalledWith({
      parts: [{ text: "Lên lịch trình ẩm thực Đà Nẵng", type: "text" }],
      role: "user",
    });

    await act(async () => {
      root.unmount();
    });
  });
});
