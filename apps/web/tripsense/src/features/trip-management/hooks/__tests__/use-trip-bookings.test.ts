import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  classifyBookingsForTrip,
  doesBookingMatchTripStrict,
  isBookingActiveAndUnexpired,
  pickBestMatchingTripId,
  useTripBookings,
  type TripBookingCardItem,
  type UseTripBookingsResult,
} from "../use-trip-bookings";
import type { TripResponse } from "../../types";

const mockHotelApi = vi.fn();
const mockLinkHotelBookingToTrip = vi.fn();
const mockGetMyRestaurantReservations = vi.fn();
const mockLinkRestaurantReservationToTrip = vi.fn();
const mockGetMyRentalBookings = vi.fn();
const mockLinkRentalBookingToTrip = vi.fn();
const mockFetchTrips = vi.fn();
let mockIsAuthenticated = true;
let mockStoreTrips: TripResponse[] = [];

vi.mock("@/features/hotels/services/hotels-api", () => ({
  hotelApi: (...args: unknown[]) => mockHotelApi(...args),
}));

vi.mock("@/features/hotels/services/hotel-service-adapter", () => ({
  linkHotelBookingToTrip: (...args: unknown[]) =>
    mockLinkHotelBookingToTrip(...args),
}));

vi.mock("@/features/partner/services/partner-api", () => ({
  getMyRestaurantReservations: (...args: unknown[]) =>
    mockGetMyRestaurantReservations(...args),
  linkRestaurantReservationToTrip: (...args: unknown[]) =>
    mockLinkRestaurantReservationToTrip(...args),
}));

vi.mock("@/features/partner/services/rental-api", () => ({
  getMyRentalBookings: (...args: unknown[]) =>
    mockGetMyRentalBookings(...args),
  linkRentalBookingToTrip: (...args: unknown[]) =>
    mockLinkRentalBookingToTrip(...args),
}));

vi.mock("@/features/auth/store/use-auth-store", () => ({
  useAuthStore: (selector: (state: { isAuthenticated: boolean }) => unknown) =>
    selector({ isAuthenticated: mockIsAuthenticated }),
}));

vi.mock("../../store/use-trip-store", () => ({
  useTripStore: (
    selector: (state: {
      trips: TripResponse[];
      hasFetched: boolean;
      fetchTrips: () => Promise<void>;
    }) => unknown,
  ) =>
    selector({
      trips: mockStoreTrips,
      hasFetched: true,
      fetchTrips: mockFetchTrips,
    }),
}));

const sampleTrip = {
  id: "trip-dn-1",
  name: "Da Nang Getaway",
  destinationName: "Đà Nẵng",
  startDate: "2026-12-10",
  endDate: "2026-12-13",
} as TripResponse;

const hanoiTrip = {
  id: "trip-hn-1",
  name: "Hanoi Spring",
  destinationName: "Hà Nội",
  startDate: "2027-03-01",
  endDate: "2027-03-04",
} as TripResponse;

async function flushEffects() {
  await act(async () => {
    await Promise.resolve();
    await new Promise((r) => setTimeout(r, 0));
  });
}

describe("doesBookingMatchTripStrict", () => {
  it("matches only when both destination and dates (±1 day) match", () => {
    expect(
      doesBookingMatchTripStrict(sampleTrip, {
        startDate: "2026-12-09",
        endDate: "2026-12-10",
        destination: "Đà Nẵng",
        searchableText: "My Khe Ocean Hotel",
      }),
    ).toBe(true);

    expect(
      doesBookingMatchTripStrict(sampleTrip, {
        startDate: "2026-12-14",
        endDate: "2026-12-15",
        searchableText: "Da Nang Beach Resort",
      }),
    ).toBe(true);
  });

  it("rejects overlapping dates when destination does not match", () => {
    expect(
      doesBookingMatchTripStrict(
        {
          startDate: sampleTrip.startDate,
          endDate: sampleTrip.endDate,
          destinationName: "New Delhi",
        },
        {
          startDate: "2026-12-10",
          endDate: "2026-12-12",
          destination: "Đà Nẵng",
          searchableText: "Muong Thanh Luxury Da Nang",
        },
      ),
    ).toBe(false);
  });

  it("rejects same destination when booking dates are outside trip dates", () => {
    expect(
      doesBookingMatchTripStrict(sampleTrip, {
        startDate: "2027-01-20",
        endDate: "2027-01-22",
        destination: "Đà Nẵng",
        searchableText: "My Khe Ocean Hotel Da Nang",
      }),
    ).toBe(false);
  });

  it("rejects flexible-date trips for heuristic auto-matching", () => {
    expect(
      doesBookingMatchTripStrict(
        {
          ...sampleTrip,
          notes: "Travel preference: 3 days flexible (Tháng 12)",
        },
        {
          startDate: "2026-12-10",
          endDate: "2026-12-12",
          destination: "Đà Nẵng",
          searchableText: "M Hotel Da Nang",
        },
      ),
    ).toBe(false);
  });
});

describe("pickBestMatchingTripId & classifyBookingsForTrip", () => {
  it("assigns an overlapping auto booking to at most one best-scoring trip", () => {
    const tripDecEarly: TripResponse = {
      ...sampleTrip,
      id: "trip-dn-early",
      startDate: "2026-12-08",
      endDate: "2026-12-10",
    };
    const tripDecExact: TripResponse = {
      ...sampleTrip,
      id: "trip-dn-exact",
      startDate: "2026-12-10",
      endDate: "2026-12-12",
    };

    const booking: TripBookingCardItem = {
      id: "hotel:hb-1",
      rawId: "hb-1",
      vertical: "HOTEL",
      title: "M Hotel Da Nang",
      dateLabel: "10/12/2026 → 12/12/2026",
      startDateIso: "2026-12-10",
      endDateIso: "2026-12-12",
      status: "CONFIRMED",
      destination: "Đà Nẵng",
      tripLinkStatus: "AUTO",
      assignmentMode: "UNASSIGNED",
      matchesTrip: false,
      href: "/reservations?tab=hotels",
    };

    expect(
      pickBestMatchingTripId(booking, [tripDecEarly, tripDecExact]),
    ).toBe("trip-dn-exact");

    const onEarly = classifyBookingsForTrip([booking], tripDecEarly, [
      tripDecEarly,
      tripDecExact,
    ]);
    expect(onEarly.tripBookings).toHaveLength(0);
    expect(onEarly.otherBookings).toHaveLength(1);

    const onExact = classifyBookingsForTrip([booking], tripDecExact, [
      tripDecEarly,
      tripDecExact,
    ]);
    expect(onExact.tripBookings).toHaveLength(1);
    expect(onExact.tripBookings[0].assignmentMode).toBe("AUTO_MATCHED");
  });

  it("respects explicit UNLINKED status even when destination and dates match", () => {
    const unlinkedBooking: TripBookingCardItem = {
      id: "hotel:hb-unlinked",
      rawId: "hb-unlinked",
      vertical: "HOTEL",
      title: "M Hotel Da Nang",
      dateLabel: "10/12/2026 → 12/12/2026",
      startDateIso: "2026-12-10",
      endDateIso: "2026-12-12",
      status: "HELD",
      destination: "Đà Nẵng",
      tripId: null,
      tripLinkStatus: "UNLINKED",
      assignmentMode: "UNASSIGNED",
      matchesTrip: false,
      href: "/reservations?tab=hotels",
    };

    const classified = classifyBookingsForTrip(
      [unlinkedBooking],
      sampleTrip,
      [sampleTrip],
    );
    expect(classified.tripBookings).toHaveLength(0);
    expect(classified.unassignedBookings).toHaveLength(1);
    expect(classified.unassignedBookings[0].assignmentMode).toBe("UNASSIGNED");
  });
});

describe("isBookingActiveAndUnexpired", () => {
  const nowMs = Date.parse("2026-12-10T10:00:00Z");

  it("filters out EXPIRED, CANCELLED, REJECTED, CHECKED_OUT, RETURNED and expired HELD holds", () => {
    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "HOTEL",
          status: "EXPIRED",
          startDateIso: "2026-12-12",
          endDateIso: "2026-12-14",
        },
        nowMs,
      ),
    ).toBe(false);

    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "HOTEL",
          status: "HELD",
          startDateIso: "2026-12-12",
          endDateIso: "2026-12-14",
          expiresAtIso: "2026-12-10T09:00:00Z",
        },
        nowMs,
      ),
    ).toBe(false);

    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "RENTAL",
          status: "RETURNED",
          startDateIso: "2026-12-11T08:00:00Z",
          endDateIso: "2026-12-12T18:00:00Z",
        },
        nowMs,
      ),
    ).toBe(false);
  });

  it("filters out past-date bookings while retaining active and in-use bookings", () => {
    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "HOTEL",
          status: "CONFIRMED",
          startDateIso: "2026-10-18",
          endDateIso: "2026-10-19",
        },
        nowMs,
      ),
    ).toBe(false);

    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "HOTEL",
          status: "CONFIRMED",
          startDateIso: "2026-12-10",
          endDateIso: "2026-12-12",
        },
        nowMs,
      ),
    ).toBe(true);

    expect(
      isBookingActiveAndUnexpired(
        {
          vertical: "RENTAL",
          status: "IN_USE",
          startDateIso: "2026-12-08T08:00:00Z",
          endDateIso: "2026-12-10T09:00:00Z",
        },
        nowMs,
      ),
    ).toBe(true);
  });
});

describe("useTripBookings", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.useFakeTimers({ shouldAdvanceTime: true });
    vi.setSystemTime(new Date("2026-12-10T10:00:00Z"));
    mockIsAuthenticated = true;
    mockStoreTrips = [sampleTrip, hanoiTrip];
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it("extracts paginated restaurant responses, classifies linked/auto/unassigned/other buckets, and tolerates partial errors", async () => {
    mockHotelApi.mockResolvedValue([
      {
        id: "hb-1",
        property_name: "M Hotel Da Nang",
        room_name: "Ocean Deluxe",
        check_in: "2026-12-10",
        check_out: "2026-12-12",
        status: "CONFIRMED",
        total: 3200000,
        currency: "VND",
        destination: "Đà Nẵng",
        trip_id: "trip-dn-1",
        trip_link_status: "LINKED",
      },
      {
        id: "hb-expired",
        property_name: "Muong Thanh Luxury Da Nang",
        room_name: "City View",
        check_in: "2026-10-18",
        check_out: "2026-10-19",
        status: "EXPIRED",
        total: 10000,
        currency: "VND",
      },
      {
        id: "hb-other",
        property_name: "Hanoi Old Quarter Stay",
        room_name: "Standard",
        check_in: "2027-03-01",
        check_out: "2027-03-03",
        status: "CONFIRMED",
        total: 1500000,
        currency: "VND",
        destination: "Hà Nội",
      },
      {
        id: "hb-unassigned",
        property_name: "Dalat Pine Resort",
        room_name: "Forest Room",
        check_in: "2027-06-10",
        check_out: "2027-06-12",
        status: "HELD",
        total: 2200000,
        currency: "VND",
        destination: "Đà Lạt",
      },
    ]);
    mockGetMyRestaurantReservations.mockResolvedValue({
      content: [
        {
          id: "rr-1",
          businessName: "Bếp Cuốn Đà Nẵng",
          startAt: "2026-12-11T19:00:00Z",
          adults: 2,
          children: 0,
          state: "PENDING",
          destination: "Đà Nẵng",
        },
      ],
      totalElements: 1,
    });
    mockGetMyRentalBookings.mockRejectedValue(
      new Error("Rental service temporarily unavailable"),
    );

    let latest: UseTripBookingsResult | null = null;
    function Harness() {
      latest = useTripBookings(sampleTrip, true);
      return null;
    }

    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(React.createElement(Harness));
    });
    await flushEffects();

    expect(latest).not.toBeNull();
    expect(latest!.loading).toBe(false);
    expect(latest!.error).toBeNull();
    expect(latest!.tripBookings.map((b) => b.id)).toEqual([
      "restaurant:rr-1",
      "hotel:hb-1",
    ]);
    expect(latest!.unassignedBookings.map((b) => b.id)).toEqual([
      "hotel:hb-unassigned",
    ]);
    expect(latest!.otherBookings.map((b) => b.id)).toEqual(["hotel:hb-other"]);

    await act(async () => {
      root.unmount();
    });
  });

  it("links an unassigned booking to the trip and unlinks an assigned booking cleanly", async () => {
    mockHotelApi.mockResolvedValue([
      {
        id: "hb-1",
        property_name: "Sapa Misty Lodge",
        room_name: "Mountain View",
        check_in: "2027-04-01",
        check_out: "2027-04-03",
        status: "HELD",
        total: 1900000,
        currency: "VND",
        destination: "Sa Pa",
        trip_id: null,
        trip_link_status: "AUTO",
      },
    ]);
    mockGetMyRestaurantReservations.mockResolvedValue({ content: [] });
    mockGetMyRentalBookings.mockResolvedValue([]);
    mockLinkHotelBookingToTrip.mockResolvedValue({
      id: "hb-1",
      trip_id: "trip-dn-1",
      trip_link_status: "LINKED",
    });

    let latest: UseTripBookingsResult | null = null;
    function Harness() {
      latest = useTripBookings(sampleTrip, true, [sampleTrip]);
      return null;
    }

    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(React.createElement(Harness));
    });
    await flushEffects();

    expect(latest!.unassignedBookings.map((b) => b.id)).toEqual(["hotel:hb-1"]);
    expect(latest!.tripBookings).toEqual([]);

    await act(async () => {
      await latest!.linkBookingToTrip(latest!.unassignedBookings[0]);
    });

    expect(mockLinkHotelBookingToTrip).toHaveBeenCalledWith("hb-1", {
      tripId: "trip-dn-1",
      mode: "LINK",
    });
    expect(latest!.tripBookings.map((b) => b.id)).toEqual(["hotel:hb-1"]);
    expect(latest!.unassignedBookings).toEqual([]);

    await act(async () => {
      await latest!.unlinkBookingFromTrip(latest!.tripBookings[0]);
    });

    expect(mockLinkHotelBookingToTrip).toHaveBeenLastCalledWith("hb-1", {
      tripId: null,
      mode: "UNLINK",
    });
    expect(latest!.tripBookings).toEqual([]);
    expect(latest!.unassignedBookings.map((b) => b.id)).toEqual(["hotel:hb-1"]);

    await act(async () => {
      root.unmount();
    });
  });

  it("surfaces a sanitized error when all three booking sources fail", async () => {
    mockHotelApi.mockRejectedValue(new Error("SQLSTATE 500 internal error"));
    mockGetMyRestaurantReservations.mockRejectedValue(
      new Error("ECONNREFUSED"),
    );
    mockGetMyRentalBookings.mockRejectedValue(new Error("timeout"));

    let latest: UseTripBookingsResult | null = null;
    function Harness() {
      latest = useTripBookings(sampleTrip, true);
      return null;
    }

    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(React.createElement(Harness));
    });
    await flushEffects();

    expect(latest!.loading).toBe(false);
    expect(latest!.tripBookings).toEqual([]);
    expect(latest!.error).toBeTruthy();
    expect(latest!.error).not.toContain("SQLSTATE");

    await act(async () => {
      root.unmount();
    });
  });
});
