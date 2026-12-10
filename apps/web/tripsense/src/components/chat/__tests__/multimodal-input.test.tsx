import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import { MAX_AI_PROMPT_LENGTH } from "@/lib/pending-ai-prompt";
import { MultimodalInput } from "../multimodal-input";

const mockToastError = vi.fn();

vi.mock("sonner", () => ({
  toast: {
    error: (...args: unknown[]) => mockToastError(...args),
    success: vi.fn(),
  },
}));

vi.mock("@/features/auth", () => ({
  useAuthStore: (selector: (s: { isAuthenticated: boolean }) => unknown) =>
    selector({ isAuthenticated: true }),
}));

describe("MultimodalInput", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("sets textarea maxLength, shows counter only near limit, and blocks oversized submission", async () => {
    const sendMessage = vi.fn();
    const setInput = vi.fn();
    const container = document.createElement("div");
    const root = createRoot(container);

    // Normal short message: no counter shown, submit works
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="en">
          <MultimodalInput
            input="Plan a trip to Da Nang"
            setInput={setInput}
            status="ready"
            stop={vi.fn()}
            messages={[]}
            sendMessage={sendMessage}
            selectedModelId="gemini-3.8-flash"
            onModelChange={vi.fn()}
          />
        </I18nProvider>,
      );
    });

    const textarea = container.querySelector("textarea");
    expect(textarea?.getAttribute("maxlength")).toBe(
      String(MAX_AI_PROMPT_LENGTH),
    );
    expect(
      container.querySelector('[data-testid="chat-prompt-length-counter"]'),
    ).toBeNull();

    const submitBtn = container.querySelector(
      'button[title="Send message (Enter)"]',
    ) as HTMLButtonElement | null;
    expect(submitBtn).not.toBeNull();
    await act(async () => {
      submitBtn!.click();
    });
    expect(sendMessage).toHaveBeenCalledTimes(1);

    // Near limit: counter shown; over limit: blocks submit + shows toast error
    const oversized = "a".repeat(MAX_AI_PROMPT_LENGTH + 10);
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="en">
          <MultimodalInput
            input={oversized}
            setInput={setInput}
            status="ready"
            stop={vi.fn()}
            messages={[]}
            sendMessage={sendMessage}
            selectedModelId="gemini-3.8-flash"
            onModelChange={vi.fn()}
          />
        </I18nProvider>,
      );
    });

    const counter = container.querySelector(
      '[data-testid="chat-prompt-length-counter"]',
    );
    expect(counter?.textContent).toBe(
      `${oversized.length}/${MAX_AI_PROMPT_LENGTH}`,
    );

    const submitOversizedBtn = container.querySelector(
      'button[title="Send message (Enter)"]',
    ) as HTMLButtonElement | null;
    await act(async () => {
      submitOversizedBtn!.click();
    });

    expect(sendMessage).toHaveBeenCalledTimes(1);
    expect(mockToastError).toHaveBeenCalledWith(
      expect.stringContaining(String(MAX_AI_PROMPT_LENGTH)),
    );

    await act(async () => {
      root.unmount();
    });
  });
});
