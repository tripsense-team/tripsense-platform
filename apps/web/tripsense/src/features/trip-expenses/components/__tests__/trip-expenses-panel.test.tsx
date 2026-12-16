import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import { TripExpensesPanel } from "../trip-expenses-panel";
import type { ExpenseDto, ExpenseLedgerOverviewDto } from "../../types";

const mockGetOverview = vi.fn();
const mockListExpenses = vi.fn();
const mockPreviewExpense = vi.fn();
const mockCreateExpense = vi.fn();
const mockDeleteExpense = vi.fn();

vi.mock("../../services/trip-expenses-api", () => ({
  tripExpensesApi: {
    getOverview: (...args: unknown[]) => mockGetOverview(...args),
    listExpenses: (...args: unknown[]) => mockListExpenses(...args),
    previewExpense: (...args: unknown[]) => mockPreviewExpense(...args),
    createExpense: (...args: unknown[]) => mockCreateExpense(...args),
    deleteExpense: (...args: unknown[]) => mockDeleteExpense(...args),
    createParticipant: vi.fn(),
    updateParticipant: vi.fn(),
    deleteParticipant: vi.fn(),
    updateExpense: vi.fn(),
    getParticipantStatement: vi.fn(),
    createSettlement: vi.fn(),
    confirmSettlement: vi.fn(),
    rejectSettlement: vi.fn(),
    cancelSettlement: vi.fn(),
  },
}));

vi.mock("@/features/auth/store/use-auth-store", () => ({
  useAuthStore: (selector: (s: { user: { id: string; fullName: string } }) => unknown) =>
    selector({ user: { id: "u-an", fullName: "An" } }),
}));

vi.mock("@/components/ui/dialog", () => ({
  Dialog: ({ children, open }: { children: React.ReactNode; open?: boolean }) =>
    open ? <div data-testid="mock-dialog">{children}</div> : null,
  DialogContent: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
  DialogHeader: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
  DialogTitle: ({ children }: { children: React.ReactNode }) => (
    <h2>{children}</h2>
  ),
  DialogDescription: ({ children }: { children: React.ReactNode }) => (
    <p>{children}</p>
  ),
  DialogFooter: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
}));

const sampleOverview: ExpenseLedgerOverviewDto = {
  revision: 2,
  currency: "VND",
  currencyScale: 0,
  transferRoundingMinor: 1000,
  editable: true,
  totalGroupSpentMinor: 1_700_000,
  participants: [
    {
      id: "p-an",
      kind: "MEMBER",
      userId: "u-an",
      displayName: "An",
      ageGroup: "ADULT",
      defaultWeight: "1",
      settleViaParticipantId: null,
      managedByUserId: null,
      status: "ACTIVE",
      sortOrder: 1,
    },
    {
      id: "p-binh",
      kind: "MEMBER",
      userId: "u-binh",
      displayName: "Bình",
      ageGroup: "ADULT",
      defaultWeight: "1",
      settleViaParticipantId: null,
      managedByUserId: null,
      status: "ACTIVE",
      sortOrder: 2,
    },
  ],
  households: [
    {
      representativeParticipantId: "p-an",
      memberParticipantIds: ["p-an"],
      paidMinor: 1_700_000,
      owedMinor: 850_000,
      sentConfirmedMinor: 0,
      receivedConfirmedMinor: 0,
      pendingNetMinor: 0,
      netExactMinor: 850_000,
      netRoundedMinor: 850_000,
      roundingDeltaMinor: 0,
    },
    {
      representativeParticipantId: "p-binh",
      memberParticipantIds: ["p-binh"],
      paidMinor: 0,
      owedMinor: 850_000,
      sentConfirmedMinor: 0,
      receivedConfirmedMinor: 0,
      pendingNetMinor: 0,
      netExactMinor: -850_000,
      netRoundedMinor: -850_000,
      roundingDeltaMinor: 0,
    },
  ],
  plan: {
    algorithm: "EXACT_DP",
    transfers: [
      {
        fromParticipantId: "p-binh",
        toParticipantId: "p-an",
        amountMinor: 850_000,
      },
    ],
  },
  settlements: [],
  me: {
    participantId: "p-an",
    representativeParticipantId: "p-an",
    householdNetRoundedMinor: 850_000,
    householdNetExactMinor: 850_000,
    isOwner: true,
  },
};

const sampleExpense: ExpenseDto = {
  id: "exp-1",
  version: 0,
  title: "Hải sản",
  category: "FOOD",
  amountMinor: 1_700_000,
  currency: "VND",
  spentAt: "2026-12-13T12:00:00Z",
  visibility: "GROUP",
  splitMethod: "SHARES",
  payerParticipantId: "p-an",
  createdByUserId: "u-an",
  note: null,
  shares: [
    {
      participantId: "p-an",
      weight: "1",
      shareMinor: 850_000,
      roundingAdjustmentMinor: 0,
      explanation: [],
    },
    {
      participantId: "p-binh",
      weight: "1",
      shareMinor: 850_000,
      roundingAdjustmentMinor: 0,
      explanation: [],
    },
  ],
  items: [],
  createdAt: "2026-12-13T12:00:00Z",
  updatedAt: "2026-12-13T12:00:00Z",
};

describe("TripExpensesPanel & Senior Mode", () => {
  let container: HTMLDivElement;

  beforeEach(() => {
    container = document.createElement("div");
    document.body.appendChild(container);
    window.localStorage.clear();

    mockGetOverview.mockResolvedValue(sampleOverview);
    mockListExpenses.mockResolvedValue({ items: [sampleExpense], nextCursor: null });
    mockPreviewExpense.mockResolvedValue({
      ...sampleExpense,
      id: null,
      version: null,
      amountMinor: 200_000,
      shares: [
        {
          participantId: "p-an",
          weight: "1",
          shareMinor: 100_000,
          roundingAdjustmentMinor: 0,
          explanation: [],
        },
        {
          participantId: "p-binh",
          weight: "1",
          shareMinor: 100_000,
          roundingAdjustmentMinor: 0,
          explanation: [],
        },
      ],
    });
    mockCreateExpense.mockResolvedValue({
      ...sampleExpense,
      id: "exp-2",
      title: "Ăn uống",
      amountMinor: 200_000,
    });
  });

  afterEach(() => {
    container.remove();
    vi.clearAllMocks();
  });

  async function renderPanel() {
    const qc = new QueryClient({
      defaultOptions: { queries: { retry: false } },
    });
    const root = createRoot(container);
    await act(async () => {
      root.render(
        <QueryClientProvider client={qc}>
          <I18nProvider initialLocale="vi">
            <TripExpensesPanel tripId="trip-1" tripTitle="Đà Nẵng" />
          </I18nProvider>
        </QueryClientProvider>,
      );
    });
    await act(async () => {
      await new Promise((r) => setTimeout(r, 20));
    });
    return root;
  }

  it("renders standard summary, expense list, and switches cleanly to Senior Easy Mode 4-step wizard", async () => {
    const root = await renderPanel();

    expect(container.textContent).toContain("1.700.000 đ");
    expect(container.textContent).toContain("Hải sản");
    expect(container.textContent).toContain("850.000 đ");
    expect(container.textContent).not.toContain("Sao chép gửi Zalo");

    // Toggle Easy Mode ON
    const switchBtn = container.querySelector(
      'button[role="switch"]',
    ) as HTMLButtonElement;
    expect(switchBtn).toBeTruthy();

    await act(async () => {
      switchBtn.click();
    });

    const seniorHome = container.querySelector(
      '[data-testid="senior-expense-home"]',
    );
    expect(seniorHome).toBeTruthy();
    // Safe read-only list: no Delete buttons exposed on the main senior view
    expect(
      seniorHome?.querySelectorAll('button[aria-label="Xóa"]').length ?? 0,
    ).toBe(0);
    expect(container.textContent).toContain("Ghi khoản tiền mới");
    expect(container.textContent).not.toContain("Sao chép gửi Zalo");

    // Start 4-step wizard
    const addBigBtn = Array.from(container.querySelectorAll("button")).find(
      (b) => b.textContent?.includes("Ghi khoản tiền mới"),
    ) as HTMLButtonElement;
    await act(async () => {
      addBigBtn.click();
    });

    expect(
      container.querySelector('[data-testid="senior-expense-wizard"]'),
    ).toBeTruthy();
    expect(container.textContent).toContain("Bước 1 / 4");

    // Step 1 -> Step 2
    const next1 = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Tiếp tục"),
    ) as HTMLButtonElement;
    await act(async () => {
      next1.click();
    });
    expect(container.textContent).toContain("Bước 2 / 4");

    // Tap +100.000 đ quick increment twice -> 200.000 đ + Vietnamese words
    const add100k = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("+100.000 đ"),
    ) as HTMLButtonElement;
    await act(async () => {
      add100k.click();
    });
    await act(async () => {
      add100k.click();
    });
    expect(container.textContent).toContain("hai trăm nghìn đồng");

    // Step 2 -> Step 3
    const next2 = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Tiếp tục"),
    ) as HTMLButtonElement;
    await act(async () => {
      next2.click();
    });
    expect(container.textContent).toContain("Bước 3 / 4");

    // Step 3 -> Step 4 (triggers single preview call)
    const next3 = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Tiếp tục"),
    ) as HTMLButtonElement;
    await act(async () => {
      next3.click();
    });
    await act(async () => {
      await new Promise((r) => setTimeout(r, 10));
    });

    expect(mockPreviewExpense).toHaveBeenCalledTimes(1);
    expect(container.textContent).toContain("Bước 4 / 4");
    expect(container.textContent).toContain("Phần của bạn: 100.000 đ");

    // Save -> shows 10s Undo banner
    const saveBtn = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Lưu"),
    ) as HTMLButtonElement;
    await act(async () => {
      saveBtn.click();
    });
    await act(async () => {
      await new Promise((r) => setTimeout(r, 10));
    });

    expect(mockCreateExpense).toHaveBeenCalledTimes(1);
    expect(container.textContent).toContain("Hoàn tác");

    await act(async () => {
      root.unmount();
    });
  });

  it("loads older expenses without losing the first page", async () => {
    const firstPage=Array.from({length:100},(_,index)=>({...sampleExpense,id:`page-one-${index}`,title:`Khoản ${index}`}));
    mockListExpenses.mockImplementation((_tripId,params)=>Promise.resolve(params.cursor
      ? {items:[{...sampleExpense,id:"old-expense",title:"Khoản chi cũ số 101"}],nextCursor:null}
      : {items:firstPage,nextCursor:"100"}));
    const root=await renderPanel();
    try {
      const loadMore=[...container.querySelectorAll("button")].find(b=>b.textContent?.includes("Xem thêm khoản chi cũ"))!;
      expect(loadMore).toBeTruthy();
      await act(async()=>loadMore.click());
      await act(async()=>{await new Promise(r=>setTimeout(r,20));});
      expect(container.textContent).toContain("Khoản chi cũ số 101");
      expect(container.textContent).toContain("Khoản 0");
      expect([...container.querySelectorAll("button")].some(b=>b.textContent?.includes("Xem thêm khoản chi cũ"))).toBe(false);
      expect(mockListExpenses).toHaveBeenLastCalledWith("trip-1",{limit:100,cursor:"100"});
    } finally {await act(async()=>root.unmount());}
  });
});
