import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import type { CreateTripRequest } from "../../types";
import { CreateTripDialog } from "../create-trip-dialog";

vi.mock("@/components/ui/dialog", () => ({
  Dialog: ({
    children,
    open,
  }: {
    children: React.ReactNode;
    open?: boolean;
  }) => (open ? <div data-testid="mock-dialog">{children}</div> : null),
  DialogContent: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
  DialogTitle: ({ children }: { children: React.ReactNode }) => (
    <h2>{children}</h2>
  ),
  DialogDescription: ({ children }: { children: React.ReactNode }) => (
    <p>{children}</p>
  ),
}));

vi.mock("next/image", () => ({
  default: (props: Record<string, unknown>) => (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={String(props.src || "")} alt={String(props.alt || "")} />
  ),
}));

vi.mock("@/features/auth/store/use-auth-store", () => ({
  useAuthStore: (selector: (s: { user: { id: string; name: string } }) => unknown) =>
    selector({ user: { id: "user-1", name: "Minh Nguyen" } }),
}));

vi.mock("@/features/profile", () => ({
  useUserProfile: () => ({ data: { displayName: "Minh Nguyen" } }),
}));

function makeDraft(overrides: Partial<CreateTripRequest> = {}): CreateTripRequest {
  return {
    name: "",
    destinationName: "",
    startDate: "2026-12-24",
    endDate: "2026-12-25",
    travelerCount: 2,
    budgetAmount: null,
    budgetCurrency: "VND",
    notes: "",
    ...overrides,
  };
}

function Harness({
  initialDraft = makeDraft(),
  onSubmit = vi.fn(),
}: {
  initialDraft?: CreateTripRequest;
  onSubmit?: (draft: CreateTripRequest) => void;
}) {
  const [draft, setDraft] = React.useState<CreateTripRequest>(initialDraft);
  return (
    <I18nProvider initialLocale="vi">
      <CreateTripDialog
        open={true}
        draft={draft}
        submitting={false}
        onOpenChange={() => {}}
        onDraftChange={setDraft}
        onSubmit={(e) => {
          e.preventDefault();
          onSubmit(draft);
        }}
      />
    </I18nProvider>
  );
}

describe("CreateTripDialog", () => {
  it("hides red destination error on initial open and computes real day/night summary instead of hardcoded 3-5 days", async () => {
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(<Harness />);
    });

    // No aggressive upfront error text on fresh open
    expect(container.textContent).not.toContain(
      "Vui lòng nhập điểm đến để tạo chuyến đi.",
    );
    // Computes actual 2 days / 1 night from Dec 24 -> Dec 25, never hardcoded "3-5 ngày"
    expect(container.textContent).toContain("2 ngày · 1 đêm");
    expect(container.textContent).not.toContain("3-5 ngày");
    expect(container.textContent).not.toContain("SỞ THÍCH CHUYẾN ĐI");
    expect(container.textContent).toContain("Ghi chú chuyến đi (Tùy chọn)");
    expect(container.innerHTML).not.toContain("1559592413-7cec4d0cae2b");

    // Attempting submit with empty destination reveals single validation message
    const form = container.querySelector("form") as HTMLFormElement;
    await act(async () => {
      form.dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
    });
    expect(container.textContent).toContain(
      "Vui lòng nhập điểm đến để tạo chuyến đi.",
    );

    await act(async () => {
      root.unmount();
    });
  });

  it("supports working Flexible mode, destination quick chips, traveler stepper, and budget presets", async () => {
    const onSubmit = vi.fn();
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(<Harness onSubmit={onSubmit} />);
    });

    // Click quick destination chip ("Đà Nẵng")
    const daNangChip = Array.from(container.querySelectorAll("button")).find(
      (btn) => btn.textContent?.includes("Đà Nẵng"),
    );
    expect(daNangChip).toBeTruthy();
    await act(async () => {
      daNangChip?.click();
    });

    // Switch to Flexible mode
    const flexibleBtn = container.querySelector(
      '[data-testid="create-trip-timing-flexible"]',
    ) as HTMLButtonElement | null;
    expect(flexibleBtn).not.toBeNull();
    await act(async () => {
      flexibleBtn?.click();
    });

    expect(
      container.querySelector('[data-testid="create-trip-flexible-panel"]'),
    ).not.toBeNull();

    // Increase travelers from 2 -> 3
    const incBtn = container.querySelector(
      'button[aria-label="Tăng số người"]',
    ) as HTMLButtonElement | null;
    await act(async () => {
      incBtn?.click();
    });

    // Select 5tr budget preset
    const budget5m = Array.from(container.querySelectorAll("button")).find(
      (btn) => btn.textContent?.trim() === "5tr",
    );
    await act(async () => {
      budget5m?.click();
    });

    // Verify clearing destination also clears auto-generated trip name
    const clearBtn = container.querySelector(
      'button[aria-label="Xóa tìm kiếm"]',
    ) as HTMLButtonElement | null;
    expect(clearBtn).not.toBeNull();
    await act(async () => {
      clearBtn?.click();
    });
    const tripNameInput = container.querySelector(
      'input[placeholder="Tên chuyến đi"]',
    ) as HTMLInputElement | null;
    expect(tripNameInput?.value).toBe("");

    // Re-select Đà Nẵng before submitting
    const daNangChipAgain = Array.from(container.querySelectorAll("button")).find(
      (btn) => btn.textContent?.includes("Đà Nẵng"),
    );
    await act(async () => {
      daNangChipAgain?.click();
    });

    // Submit form
    const form = container.querySelector("form") as HTMLFormElement;
    await act(async () => {
      form.dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
    });

    expect(onSubmit).toHaveBeenCalledTimes(1);
    const submitted = onSubmit.mock.calls[0][0] as CreateTripRequest;
    expect(submitted.destinationName).toBe("Đà Nẵng");
    expect(submitted.name).toBe("Chuyến đi Đà Nẵng");
    expect(submitted.travelerCount).toBe(3);
    expect(submitted.budgetAmount).toBe(5_000_000);
    expect(submitted.notes).toContain("Travel preference: 3 days flexible");

    await act(async () => {
      root.unmount();
    });
  });
});
