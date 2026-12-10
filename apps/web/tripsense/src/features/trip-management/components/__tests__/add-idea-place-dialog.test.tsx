import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import type { TripResponse } from "../../types";
import { AddIdeaPlaceDialog } from "../add-idea-place-dialog";

const mockSearchPlaces = vi.fn();
const mockListSavedPlaces = vi.fn();
const mockAddPlaceToTrip = vi.fn();
const mockDispatchTripIdeasUpdated = vi.fn();

vi.mock("@/components/ui/dialog", () => ({
  Dialog: ({
    children,
    open,
  }: {
    children: React.ReactNode;
    open?: boolean;
  }) => (open ? <div data-testid="mock-idea-dialog">{children}</div> : null),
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
}));

vi.mock("@/features/places/services/places-api", () => ({
  searchPlaces: (...args: unknown[]) => mockSearchPlaces(...args),
}));

vi.mock("@/features/place-actions/services/place-actions-api", () => ({
  listSavedPlaces: (...args: unknown[]) => mockListSavedPlaces(...args),
  addPlaceToTrip: (...args: unknown[]) => mockAddPlaceToTrip(...args),
}));

vi.mock("../../hooks/use-trip-ideas", () => ({
  dispatchTripIdeasUpdated: (...args: unknown[]) =>
    mockDispatchTripIdeasUpdated(...args),
}));

const sampleTrip = {
  id: "trip-dn-1",
  name: "Chuyến đi Đà Nẵng",
  destinationName: "Da Nang",
} as TripResponse;

async function flush() {
  await act(async () => {
    await Promise.resolve();
    await new Promise((r) => setTimeout(r, 0));
  });
}

describe("AddIdeaPlaceDialog", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mockSearchPlaces.mockResolvedValue({
      success: true,
      data: [
        {
          id: "place-1",
          name: "Bà Nà Hills",
          address: "Hòa Vang, Đà Nẵng",
          categories: ["Attraction"],
          photos: [],
        },
        {
          id: "place-existing",
          name: "Cầu Rồng",
          address: "Hải Châu, Đà Nẵng",
          categories: ["Landmark"],
          photos: [],
        },
      ],
    });
    mockListSavedPlaces.mockResolvedValue({
      content: [
        {
          place: {
            id: "saved-1",
            name: "Chùa Linh Ứng",
            address: "Sơn Trà, Đà Nẵng",
            categories: ["Temple"],
            photos: [],
          },
        },
      ],
    });
    mockAddPlaceToTrip.mockResolvedValue(undefined);
  });

  it("loads places, disables existing ideas, and saves newly selected place via addPlaceToTrip", async () => {
    const onIdeaAdded = vi.fn();
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <AddIdeaPlaceDialog
            open={true}
            trip={sampleTrip}
            existingIdeaRefs={["place-existing"]}
            onOpenChange={() => {}}
            onIdeaAdded={onIdeaAdded}
          />
        </I18nProvider>,
      );
    });
    await flush();

    expect(mockSearchPlaces).toHaveBeenCalled();
    expect(container.textContent).toContain("Bà Nà Hills");
    expect(container.textContent).toContain("Cầu Rồng");

    const existingBtn = container.querySelector(
      '[data-testid="add-idea-place-btn-place-existing"]',
    ) as HTMLButtonElement | null;
    expect(existingBtn?.disabled).toBe(true);
    expect(existingBtn?.textContent).toContain("Đã thêm");

    const addBtn = container.querySelector(
      '[data-testid="add-idea-place-btn-place-1"]',
    ) as HTMLButtonElement | null;
    expect(addBtn?.disabled).toBe(false);

    await act(async () => {
      addBtn?.click();
    });
    await flush();

    expect(mockAddPlaceToTrip).toHaveBeenCalledWith("trip-dn-1", "place-1");
    expect(mockDispatchTripIdeasUpdated).toHaveBeenCalledWith(
      "trip-dn-1",
      "place-1",
    );
    expect(onIdeaAdded).toHaveBeenCalledWith(
      expect.objectContaining({ id: "place-1" }),
    );
    expect(
      (
        container.querySelector(
          '[data-testid="add-idea-place-btn-place-1"]',
        ) as HTMLButtonElement | null
      )?.disabled,
    ).toBe(true);

    // Switch to Saved tab
    const savedTab = container.querySelector(
      '[data-testid="add-idea-tab-saved"]',
    ) as HTMLButtonElement | null;
    await act(async () => {
      savedTab?.click();
    });
    await flush();

    expect(mockListSavedPlaces).toHaveBeenCalled();
    expect(container.textContent).toContain("Chùa Linh Ứng");

    await act(async () => {
      root.unmount();
    });
  });
});
