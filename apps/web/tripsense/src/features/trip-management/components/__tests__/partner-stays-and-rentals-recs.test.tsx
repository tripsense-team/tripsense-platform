import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import { MindtripItineraryView } from "../mindtrip-itinerary-view";
import { TripBookingsPanel, TripIdeasPanel } from "../panels";
import type {
  ItineraryResponse,
  PartnerHotelRecommendationDto,
  PartnerRentalRecommendationDto,
  PartnerRestaurantRecommendationDto,
  TripResponse,
} from "../../types";

vi.mock("@/components/ui/dropdown-menu", () => ({
  DropdownMenu: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
  DropdownMenuTrigger: ({ children }: { children: React.ReactNode }) => (
    <div>{children}</div>
  ),
  DropdownMenuContent: ({ children }: { children: React.ReactNode }) => (
    <div data-testid="mock-dropdown-content">{children}</div>
  ),
  DropdownMenuItem: ({
    children,
    onClick,
    ...rest
  }: {
    children: React.ReactNode;
    onClick?: () => void;
    [key: string]: unknown;
  }) => (
    <button type="button" onClick={onClick} {...rest}>
      {children}
    </button>
  ),
  DropdownMenuSeparator: () => <hr />,
}));

vi.mock("@/components/ui/dialog", () => ({
  Dialog: ({
    children,
    open,
  }: {
    children: React.ReactNode;
    open?: boolean;
  }) => (open ? <div data-testid="mock-dialog">{children}</div> : null),
  DialogContent: ({
    children,
    ...rest
  }: {
    children: React.ReactNode;
    [key: string]: unknown;
  }) => <div {...rest}>{children}</div>,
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

vi.mock("@/features/partner/components/hotel-reservation-dialog", () => ({
  HotelReservationDialog: ({
    hotel,
    open,
  }: {
    hotel: { displayName: string };
    open: boolean;
  }) =>
    open ? (
      <div data-testid="mock-hotel-reservation-dialog">{hotel.displayName}</div>
    ) : null,
}));

vi.mock("@/features/partner/components/rental-reservation-dialog", () => ({
  RentalReservationDialog: ({
    rentalItem,
    defaultPickupAt,
    defaultReturnAt,
    open,
  }: {
    rentalItem: { name: string };
    defaultPickupAt?: string;
    defaultReturnAt?: string;
    open: boolean;
  }) =>
    open ? (
      <div
        data-testid="mock-rental-reservation-dialog"
        data-pickup={defaultPickupAt || ""}
        data-return={defaultReturnAt || ""}
      >
        {rentalItem.name}
      </div>
    ) : null,
}));

vi.mock("@/features/partner/components/restaurant-reservation-dialog", () => ({
  RestaurantReservationDialog: ({
    businessId,
    restaurantName,
    defaultDate,
    defaultTime,
    defaultPartySize,
    menu,
    open,
  }: {
    businessId: string;
    restaurantName: string;
    defaultDate?: string | null;
    defaultTime?: string | null;
    defaultPartySize?: number | null;
    menu?: unknown[];
    open: boolean;
  }) =>
    open ? (
      <div
        data-testid="mock-restaurant-reservation-dialog"
        data-business-id={businessId}
        data-date={defaultDate || ""}
        data-time={defaultTime || ""}
        data-party-size={String(defaultPartySize ?? "")}
        data-menu-count={String(menu?.length ?? 0)}
      >
        {restaurantName}
      </div>
    ) : null,
}));

const sampleTrip = {
  id: "trip-dn-recs",
  name: "Chuyến đi Đà Nẵng",
  destinationName: "Đà Nẵng",
  startDate: "2026-12-10",
  endDate: "2026-12-12",
  travelerCount: 2,
  budgetAmount: 6000000,
  budgetCurrency: "VND",
  status: "DRAFT",
  visibility: "PRIVATE",
  ownerId: "user-1",
} as unknown as TripResponse;

const itineraryWithReferenceHotel: ItineraryResponse = {
  tripId: "trip-dn-recs",
  revision: 3,
  days: [
    {
      id: "day-1",
      dayNumber: 1,
      date: "2026-12-10",
      version: 1,
      items: [
        {
          id: "item-meal",
          dayId: "day-1",
          placeId: null,
          placeRef: "ref-meal",
          type: "MEAL",
          title: "Mì Quảng Thi",
          startTime: "08:00:00",
          endTime: "09:00:00",
          durationMinutes: 60,
          notes: null,
          status: "PLANNED",
          sortOrder: 100,
          placeNameSnapshot: "Mì Quảng Thi",
          placeAddressSnapshot: "Đà Nẵng",
          latSnapshot: 16.06,
          lngSnapshot: 108.22,
          version: 1,
          warnings: [],
        },
        {
          id: "item-ref-hotel",
          dayId: "day-1",
          placeId: null,
          placeRef: "ref-non-partner-hotel",
          type: "HOTEL",
          title: "External Reference Hotel",
          startTime: "14:00:00",
          endTime: "15:00:00",
          durationMinutes: 60,
          notes: null,
          status: "PLANNED",
          sortOrder: 200,
          placeNameSnapshot: "External Reference Hotel",
          placeAddressSnapshot: "Mỹ Khê, Đà Nẵng",
          latSnapshot: 16.05,
          lngSnapshot: 108.24,
          version: 2,
          warnings: [],
        },
      ],
    },
    {
      id: "day-2",
      dayNumber: 2,
      date: "2026-12-11",
      version: 1,
      items: [],
    },
  ],
};

const partnerHotels: PartnerHotelRecommendationDto[] = [
  {
    hotel: {
      id: "hotel-partner-1",
      ownerUserId: "owner-h1",
      displayName: "M Hotel Đà Nẵng",
      address: "286 Võ Nguyên Giáp, Đà Nẵng",
      destination: "Đà Nẵng",
      placeId: "place-m-hotel",
      checkInTime: "14:00",
      checkOutTime: "12:00",
      verifiedPartner: true,
      acceptingNew: true,
      badgeLabel: "Verified Partner",
      propertyId: "prop-1",
      hasDirectInventory: true,
      minPricePerNight: 950000,
    },
    estimatedTripTotal: 1900000,
    budgetFit: "WITHIN_BUDGET",
    availableForTripDates: true,
    matchScore: 95,
    matchReasons: ["DESTINATION_MATCH", "WITHIN_BUDGET", "VERIFIED_PARTNER"],
  },
];

const partnerRentals: PartnerRentalRecommendationDto[] = [
  {
    rental: {
      id: "rental-biz-1",
      ownerUserId: "owner-r1",
      displayName: "Da Nang Scooter Fleet",
      address: "120 Nguyễn Văn Linh, Đà Nẵng",
      destination: "Đà Nẵng",
      openingHours: "07:00 - 21:00",
      verifiedPartner: true,
      acceptingNew: true,
      hasDirectInventory: true,
      minPricePerDay: 130000,
      items: [
        {
          id: "rental-item-lead",
          businessId: "rental-biz-1",
          name: "Honda Lead 125cc",
          category: "MOTORBIKE_SCOOTER",
          images: [],
          pricePerDay: 130000,
          depositAmount: 500000,
          totalInventory: 6,
          deliveryAvailable: true,
          pickupOption: "BOTH",
          specifications: {},
          active: true,
          createdAt: "2026-12-01T00:00:00Z",
          updatedAt: "2026-12-01T00:00:00Z",
        },
      ],
    },
    featuredItem: {
      id: "rental-item-lead",
      businessId: "rental-biz-1",
      name: "Honda Lead 125cc",
      category: "MOTORBIKE_SCOOTER",
      images: [],
      pricePerDay: 130000,
      depositAmount: 500000,
      totalInventory: 6,
      deliveryAvailable: true,
      pickupOption: "BOTH",
      specifications: {},
      active: true,
      createdAt: "2026-12-01T00:00:00Z",
      updatedAt: "2026-12-01T00:00:00Z",
    },
    estimatedTripTotal: 390000,
    budgetFit: "VALUE_PICK",
    matchScore: 90,
    matchReasons: ["DESTINATION_MATCH", "DELIVERY_AVAILABLE", "VERIFIED_PARTNER"],
  },
];

const partnerRestaurants: PartnerRestaurantRecommendationDto[] = [
  {
    restaurant: {
      id: "rest-partner-1",
      ownerUserId: "owner-rest-1",
      displayName: "Bếp Biển Mỹ Khê",
      address: "112 Võ Nguyên Giáp, Đà Nẵng",
      destination: "Đà Nẵng",
      openingHours: "10:00 - 22:30",
      placeId: "place-bep-bien",
      cuisineTags: ["Hải sản", "Bữa tối gia đình"],
      verifiedPartner: true,
      acceptingNew: true,
      badgeLabel: "Verified Partner",
      menu: [
        {
          id: "dish-1",
          name: "Gỏi cá trích",
          price: 145000,
          currency: "VND",
          imageUrl: "https://res.cloudinary.com/demo/goi-ca.jpg",
          available: true,
          displayOrder: 1,
        },
        {
          id: "dish-2",
          name: "Lẩu hải sản đặc biệt",
          price: 320000,
          currency: "VND",
          imageUrl: "https://res.cloudinary.com/demo/lau-hai-san.jpg",
          available: true,
          displayOrder: 2,
        },
      ],
    },
    featuredDishes: [
      {
        id: "dish-1",
        name: "Gỏi cá trích",
        price: 145000,
        currency: "VND",
        imageUrl: "https://res.cloudinary.com/demo/goi-ca.jpg",
        available: true,
        displayOrder: 1,
      },
      {
        id: "dish-2",
        name: "Lẩu hải sản đặc biệt",
        price: 320000,
        currency: "VND",
        imageUrl: "https://res.cloudinary.com/demo/lau-hai-san.jpg",
        available: true,
        displayOrder: 2,
      },
    ],
    minDishPrice: 145000,
    maxDishPrice: 320000,
    matchScore: 92,
    matchReasons: ["DESTINATION_MATCH", "VERIFIED_PARTNER", "HAS_MENU_PHOTOS"],
  },
];

describe("Partner Stays & Vehicle Rentals Recommendations UX", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    try {
      window.sessionStorage?.clear();
    } catch {
      // Ignore jsdom storage quirk
    }
  });

  it("shows hotel alternative strip only on non-bookable hotel cards and swaps on 1-click", async () => {
    const onSwapHotelItem = vi.fn().mockResolvedValue(undefined);
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <MindtripItineraryView
            trip={sampleTrip}
            itinerary={itineraryWithReferenceHotel}
            photoUrls={{}}
            bookableHotelsByItemId={{}}
            initialEngagement={{}}
            partnerHotels={partnerHotels}
            partnerRentals={partnerRentals}
            partnerNightsCount={2}
            partnerRentalDaysCount={3}
            onSwapHotelItem={onSwapHotelItem}
          />
        </I18nProvider>,
      );
    });

    // Meal item must NOT show hotel alternative strip
    expect(
      container.querySelector('[data-testid="hotel-alt-strip-item-meal"]'),
    ).toBeNull();
    // Reference hotel item MUST show subtle 1-line alternative strip
    expect(
      container.querySelector('[data-testid="hotel-alt-strip-item-ref-hotel"]'),
    ).not.toBeNull();
    // Mobility strip MUST appear at top of itinerary
    expect(
      container.querySelector('[data-testid="itinerary-mobility-strip"]'),
    ).not.toBeNull();

    // Open hotel alternatives dialog and trigger 1-click swap
    await act(async () => {
      (
        container.querySelector(
          '[data-testid="hotel-alt-open-item-ref-hotel"]',
        ) as HTMLButtonElement | null
      )?.click();
    });

    expect(
      container.querySelector('[data-testid="partner-hotel-alternatives-dialog"]'),
    ).not.toBeNull();

    await act(async () => {
      (
        container.querySelector(
          '[data-testid="partner-hotel-swap-btn-hotel-partner-1"]',
        ) as HTMLButtonElement | null
      )?.click();
    });

    expect(onSwapHotelItem).toHaveBeenCalledTimes(1);
    expect(onSwapHotelItem).toHaveBeenCalledWith(
      itineraryWithReferenceHotel.days[0],
      itineraryWithReferenceHotel.days[0].items[1],
      partnerHotels[0].hotel,
    );

    // Dismissing mobility strip removes it immediately
    await act(async () => {
      (
        container.querySelector(
          '[data-testid="itinerary-mobility-dismiss-btn"]',
        ) as HTMLButtonElement | null
      )?.click();
    });
    expect(
      container.querySelector('[data-testid="itinerary-mobility-strip"]'),
    ).toBeNull();

    await act(async () => {
      root.unmount();
    });
  });

  it("shows Day 1 stay suggestion on multi-day trips without hotel items and stays silent on 0 supply", async () => {
    const noHotelItinerary: ItineraryResponse = {
      ...itineraryWithReferenceHotel,
      days: [
        {
          ...itineraryWithReferenceHotel.days[0],
          items: [itineraryWithReferenceHotel.days[0].items[0]],
        },
        itineraryWithReferenceHotel.days[1],
      ],
    };

    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <MindtripItineraryView
            trip={sampleTrip}
            itinerary={noHotelItinerary}
            photoUrls={{}}
            bookableHotelsByItemId={{}}
            initialEngagement={{}}
            partnerHotels={partnerHotels}
            partnerRentals={[]}
          />
        </I18nProvider>,
      );
    });

    expect(
      container.querySelector('[data-testid="itinerary-day1-stay-hint"]'),
    ).not.toBeNull();

    // Zero supply: render NONE of the recommendation strips
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <MindtripItineraryView
            trip={sampleTrip}
            itinerary={noHotelItinerary}
            photoUrls={{}}
            bookableHotelsByItemId={{}}
            initialEngagement={{}}
            partnerHotels={[]}
            partnerRentals={[]}
          />
        </I18nProvider>,
      );
    });

    expect(
      container.querySelector('[data-testid="itinerary-day1-stay-hint"]'),
    ).toBeNull();
    expect(
      container.querySelector('[data-testid="itinerary-mobility-strip"]'),
    ).toBeNull();

    await act(async () => {
      root.unmount();
    });
  });

  it("renders Booking Readiness checklist in TripBookingsPanel and hides Stay section once hotel is booked", async () => {
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <TripBookingsPanel
            trip={sampleTrip}
            tripBookings={[]}
            otherBookingsCount={0}
            partnerHotels={partnerHotels}
            partnerRentals={partnerRentals}
            nightsCount={2}
            rentalDaysCount={3}
          />
        </I18nProvider>,
      );
    });

    // Suggestions are collapsed by default on a trip with no bookings
    expect(
      container.querySelector('[data-testid="trip-bookings-empty"]'),
    ).not.toBeNull();
    expect(
      container.querySelector('[data-testid="bookings-readiness-hotels"]'),
    ).toBeNull();

    // Expanding the optional suggestions toggle reveals partner hotels & rentals
    await act(async () => {
      (
        container.querySelector(
          '[data-testid="bookings-partner-suggestions-toggle"]',
        ) as HTMLButtonElement | null
      )?.click();
    });

    expect(
      container.querySelector('[data-testid="bookings-readiness-hotels"]'),
    ).not.toBeNull();
    expect(
      container.querySelector('[data-testid="bookings-readiness-rentals"]'),
    ).not.toBeNull();

    // Opening rental booking pre-fills trip startDate & endDate
    await act(async () => {
      (
        container.querySelector(
          '[data-testid="bookings-rec-rental-book-rental-item-lead"]',
        ) as HTMLButtonElement | null
      )?.click();
    });
    const rentalDialog = container.querySelector(
      '[data-testid="mock-rental-reservation-dialog"]',
    );
    expect(rentalDialog?.getAttribute("data-pickup")).toBe("2026-12-10");
    expect(rentalDialog?.getAttribute("data-return")).toBe("2026-12-12");

    // Once hotel booking exists, Stay readiness auto-hides while Rental remains
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <TripBookingsPanel
            trip={sampleTrip}
            tripBookings={[
              {
                id: "hotel:1",
                vertical: "HOTEL",
                title: "M Hotel Đà Nẵng",
                dateLabel: "10/12/2026 → 12/12/2026",
                status: "CONFIRMED",
                matchesTrip: true,
                href: "/reservations?tab=hotels",
              },
            ]}
            otherBookingsCount={0}
            partnerHotels={partnerHotels}
            partnerRentals={partnerRentals}
            nightsCount={2}
            rentalDaysCount={3}
          />
        </I18nProvider>,
      );
    });

    expect(
      container.querySelector('[data-testid="bookings-readiness-hotels"]'),
    ).toBeNull();
    expect(
      container.querySelector('[data-testid="bookings-readiness-rentals"]'),
    ).not.toBeNull();

    await act(async () => {
      root.unmount();
    });
  });

  it("keeps TripIdeasPanel focused on place ideas without direct booking shelf", async () => {
    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <TripIdeasPanel
            trip={sampleTrip}
            ideas={[]}
            ideaPhotoUrls={{}}
            days={itineraryWithReferenceHotel.days}
            onAddIdea={vi.fn()}
          />
        </I18nProvider>,
      );
    });

    expect(
      container.querySelector('[data-testid="trip-ideas-empty"]'),
    ).not.toBeNull();
    expect(
      container.querySelector('[data-testid="trip-ideas-partner-shelf"]'),
    ).toBeNull();

    await act(async () => {
      root.unmount();
    });
  });

  it("shows inline Book table CTA on matched partner MEAL card and zero-spam menu action on reference MEAL card (Level 1)", async () => {
    const onSwapRestaurantItem = vi.fn().mockResolvedValue(undefined);
    const itineraryWithPartnerAndRefMeals: ItineraryResponse = {
      ...itineraryWithReferenceHotel,
      days: [
        {
          ...itineraryWithReferenceHotel.days[0],
          items: [
            itineraryWithReferenceHotel.days[0].items[0],
            {
              id: "item-partner-dinner",
              dayId: "day-1",
              placeId: null,
              placeRef: "place-bep-bien",
              type: "MEAL",
              title: "Bếp Biển Mỹ Khê",
              startTime: "19:00:00",
              endTime: "20:30:00",
              durationMinutes: 90,
              notes: null,
              status: "PLANNED",
              sortOrder: 300,
              placeNameSnapshot: "Bếp Biển Mỹ Khê",
              placeAddressSnapshot: "112 Võ Nguyên Giáp, Đà Nẵng",
              latSnapshot: 16.05,
              lngSnapshot: 108.25,
              version: 1,
              warnings: [],
            },
          ],
        },
      ],
    };

    const container = document.createElement("div");
    const root = createRoot(container);

    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <MindtripItineraryView
            trip={{ ...sampleTrip, travelerCount: 4 } as unknown as TripResponse}
            itinerary={itineraryWithPartnerAndRefMeals}
            photoUrls={{}}
            bookableHotelsByItemId={{}}
            bookableRestaurantsByItemId={{
              "item-partner-dinner": partnerRestaurants[0].restaurant,
            }}
            initialEngagement={{}}
            partnerHotels={[]}
            partnerRentals={[]}
            partnerRestaurants={partnerRestaurants}
            onSwapRestaurantItem={onSwapRestaurantItem}
          />
        </I18nProvider>,
      );
    });

    // Matched partner MEAL shows inline Book table CTA
    const bookBtn = container.querySelector(
      '[data-testid="book-restaurant-cta-item-partner-dinner"]',
    ) as HTMLButtonElement | null;
    expect(bookBtn).not.toBeNull();

    // Reference MEAL ("Mì Quảng Thi") has NO inline CTA and NO inline alt banner (Level 1)
    expect(
      container.querySelector('[data-testid="book-restaurant-cta-item-meal"]'),
    ).toBeNull();
    expect(
      container.querySelector('[data-testid="hotel-alt-strip-item-meal"]'),
    ).toBeNull();

    // Clicking matched partner MEAL CTA opens RestaurantReservationDialog pre-filled with day date, time, partySize & menu
    await act(async () => {
      bookBtn?.click();
    });
    const resDialog = container.querySelector(
      '[data-testid="mock-restaurant-reservation-dialog"]',
    );
    expect(resDialog?.getAttribute("data-business-id")).toBe("rest-partner-1");
    expect(resDialog?.getAttribute("data-date")).toBe("2026-12-10");
    expect(resDialog?.getAttribute("data-time")).toBe("19:00:00");
    expect(resDialog?.getAttribute("data-party-size")).toBe("4");
    expect(resDialog?.getAttribute("data-menu-count")).toBe("2");

    // Reference MEAL's ••• menu provides quiet "Find bookable restaurants nearby" action -> opens picker -> swaps meal
    const findMenuBtn = container.querySelector(
      '[data-testid="meal-find-partner-restaurants-item-meal"]',
    ) as HTMLButtonElement | null;
    expect(findMenuBtn).not.toBeNull();

    await act(async () => {
      findMenuBtn?.click();
    });
    expect(
      container.querySelector('[data-testid="partner-restaurant-picker-dialog"]'),
    ).not.toBeNull();

    await act(async () => {
      (
        container.querySelector(
          '[data-testid="partner-restaurant-swap-btn-rest-partner-1"]',
        ) as HTMLButtonElement | null
      )?.click();
    });
    expect(onSwapRestaurantItem).toHaveBeenCalledWith(
      itineraryWithPartnerAndRefMeals.days[0],
      itineraryWithPartnerAndRefMeals.days[0].items[0],
      partnerRestaurants[0].restaurant,
    );

    await act(async () => {
      root.unmount();
    });
  });

  it("renders optional non-pressuring Dining section inside TripBookingsPanel toggle", async () => {
    const container = document.createElement("div");
    const root = createRoot(container);

    // TripBookingsPanel hides dining recommendations behind collapsed-by-default toggle without "Chưa đặt" warning badge
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <TripBookingsPanel
            trip={sampleTrip}
            tripBookings={[]}
            otherBookingsCount={0}
            partnerHotels={partnerHotels}
            partnerRentals={partnerRentals}
            partnerRestaurants={partnerRestaurants}
            nightsCount={2}
            rentalDaysCount={3}
          />
        </I18nProvider>,
      );
    });

    await act(async () => {
      (
        container.querySelector(
          '[data-testid="bookings-partner-suggestions-toggle"]',
        ) as HTMLButtonElement | null
      )?.click();
    });

    const optionalDining = container.querySelector(
      '[data-testid="bookings-optional-dining"]',
    );
    expect(optionalDining).not.toBeNull();
    expect(optionalDining?.textContent).toContain("Tùy chọn");
    expect(optionalDining?.textContent).not.toContain("Chưa đặt");
    expect(optionalDining?.querySelector("a")?.getAttribute("href")).toBe(
      "/services?category=restaurants",
    );

    // Once user has a restaurant booking, optional dining section hides automatically
    await act(async () => {
      root.render(
        <I18nProvider initialLocale="vi">
          <TripBookingsPanel
            trip={sampleTrip}
            tripBookings={[
              {
                id: "restaurant:1",
                vertical: "RESTAURANT",
                title: "Bếp Biển Mỹ Khê",
                dateLabel: "10/12/2026 19:00",
                status: "CONFIRMED",
                matchesTrip: true,
                href: "/reservations?tab=restaurants",
              },
            ]}
            otherBookingsCount={0}
            partnerHotels={partnerHotels}
            partnerRentals={partnerRentals}
            partnerRestaurants={partnerRestaurants}
            nightsCount={2}
            rentalDaysCount={3}
          />
        </I18nProvider>,
      );
    });

    expect(
      container.querySelector('[data-testid="bookings-optional-dining"]'),
    ).toBeNull();

    await act(async () => {
      root.unmount();
    });
  });
});
