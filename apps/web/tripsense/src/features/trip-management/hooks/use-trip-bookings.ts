"use client";

import * as React from "react";
import { toast } from "sonner";
import { hotelApi } from "@/features/hotels/services/hotels-api";
import { linkHotelBookingToTrip } from "@/features/hotels/services/hotel-service-adapter";
import type { HotelBooking } from "@/features/hotels/types";
import {
  getMyRestaurantReservations,
  linkRestaurantReservationToTrip,
} from "@/features/partner/services/partner-api";
import {
  getMyRentalBookings,
  linkRentalBookingToTrip,
} from "@/features/partner/services/rental-api";
import type {
  RentalBookingOrderDto,
  RestaurantReservationDto,
} from "@/features/partner/types";
import { BOOKING_ACTIVITY_CHANGED_EVENT } from "@/features/reservations/services/reservations-activity-api";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { useTranslation } from "@/i18n";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { useTripStore } from "../store/use-trip-store";
import type { TripResponse } from "../types";
import { parseFlexiblePreferenceFromNotes } from "../utils/date";
import { normalizeSearchText } from "../utils/search";

export type TripBookingVertical = "HOTEL" | "RESTAURANT" | "RENTAL";

export type TripLinkStatus = "AUTO" | "LINKED" | "UNLINKED";

export type TripBookingAssignmentMode =
  | "LINKED"
  | "AUTO_MATCHED"
  | "UNASSIGNED"
  | "OTHER_TRIP";

export type TripMatchSummary = Pick<
  TripResponse,
  "id" | "startDate" | "endDate" | "destinationName"
> & {
  notes?: string | null;
};

export interface TripBookingCardItem {
  id: string;
  rawId?: string;
  vertical: TripBookingVertical;
  title: string;
  subtitle?: string;
  dateLabel: string;
  startDateIso?: string;
  endDateIso?: string;
  status: string;
  totalAmount?: number | null;
  currency?: string;
  expiresAtIso?: string;
  tripId?: string | null;
  tripLinkStatus?: TripLinkStatus;
  destination?: string | null;
  address?: string | null;
  assignmentMode?: TripBookingAssignmentMode;
  matchesTrip: boolean;
  href: string;
}

export interface UseTripBookingsResult {
  tripBookings: TripBookingCardItem[];
  unassignedBookings: TripBookingCardItem[];
  otherBookings: TripBookingCardItem[];
  loading: boolean;
  error: string | null;
  mutatingBookingId: string | null;
  linkBookingToTrip: (
    booking: TripBookingCardItem,
    targetTripId?: string,
  ) => Promise<void>;
  unlinkBookingFromTrip: (booking: TripBookingCardItem) => Promise<void>;
  refetch: () => void;
}

const DAY_MS = 24 * 60 * 60 * 1000;

const TERMINAL_OR_EXPIRED_STATUSES = new Set([
  "EXPIRED",
  "CANCELLED",
  "REJECTED",
  "NO_SHOW",
  "CHECKED_OUT",
  "RETURNED",
]);

function parseDateMs(value?: string | null): number | null {
  if (!value) return null;
  const isoDay = value.slice(0, 10);
  const parsed = Date.parse(`${isoDay}T00:00:00Z`);
  return Number.isNaN(parsed) ? null : parsed;
}

function normalizeDestinationTerm(value?: string | null): string {
  const normalized = normalizeSearchText(value || "");
  if (!normalized) return "";
  const primary = normalized.split(",")[0]?.trim();
  return primary || normalized;
}

function extractRestaurantList(value: unknown): RestaurantReservationDto[] {
  if (Array.isArray(value)) {
    return value as RestaurantReservationDto[];
  }
  if (
    value &&
    typeof value === "object" &&
    Array.isArray((value as { content?: unknown }).content)
  ) {
    return (value as { content: RestaurantReservationDto[] }).content;
  }
  return [];
}

function normalizeLinkStatus(
  value?: string | null,
  tripId?: string | null,
): TripLinkStatus {
  const upper = (value || "").toUpperCase();
  if (upper === "LINKED" || upper === "UNLINKED" || upper === "AUTO") {
    return upper;
  }
  return tripId ? "LINKED" : "AUTO";
}

export function isBookingActiveAndUnexpired(
  candidate: {
    vertical: TripBookingVertical;
    status?: string | null;
    startDateIso?: string | null;
    endDateIso?: string | null;
    expiresAtIso?: string | null;
  },
  nowMs: number = Date.now(),
): boolean {
  const normalizedStatus = (candidate.status || "").toUpperCase();
  if (TERMINAL_OR_EXPIRED_STATUSES.has(normalizedStatus)) {
    return false;
  }

  if (normalizedStatus === "HELD" && candidate.expiresAtIso) {
    const expiresMs = Date.parse(candidate.expiresAtIso);
    if (!Number.isNaN(expiresMs) && expiresMs <= nowMs) {
      return false;
    }
  }

  const nowDate = new Date(nowMs);
  const todayUtcMs = Date.UTC(
    nowDate.getFullYear(),
    nowDate.getMonth(),
    nowDate.getDate(),
  );

  if (candidate.vertical === "RENTAL") {
    if (normalizedStatus === "IN_USE") {
      return true;
    }
    const returnRaw = candidate.endDateIso ?? candidate.startDateIso;
    if (!returnRaw) return true;
    if (returnRaw.includes("T")) {
      const returnMs = Date.parse(returnRaw);
      if (!Number.isNaN(returnMs)) {
        return returnMs >= nowMs;
      }
    }
    const returnDayMs = parseDateMs(returnRaw);
    return returnDayMs === null || returnDayMs >= todayUtcMs;
  }

  if (candidate.vertical === "RESTAURANT") {
    const startDayMs = parseDateMs(candidate.startDateIso);
    return startDayMs === null || startDayMs >= todayUtcMs;
  }

  // HOTEL: active until end of check-out date
  const endDayMs = parseDateMs(candidate.endDateIso ?? candidate.startDateIso);
  return endDayMs === null || endDayMs >= todayUtcMs;
}

function formatShortIsoDate(value?: string | null): string {
  if (!value) return "";
  const isoDay = value.slice(0, 10);
  const parts = isoDay.split("-");
  if (parts.length !== 3) return isoDay;
  return `${parts[2]}/${parts[1]}/${parts[0]}`;
}

export interface BookingMatchCandidate {
  startDate?: string | null;
  endDate?: string | null;
  destination?: string | null;
  address?: string | null;
  searchableText?: string | null;
}

/**
 * Strict destination AND date-window (±1 day buffer) matching for fixed-date trips.
 * Flexible-date trips return false so unlinked bookings never attach heuristically.
 */
export function doesBookingMatchTripStrict(
  trip: Pick<TripResponse, "startDate" | "endDate" | "destinationName"> & {
    notes?: string | null;
  },
  candidate: BookingMatchCandidate,
): boolean {
  if (parseFlexiblePreferenceFromNotes(trip.notes)) {
    return false;
  }

  const tripStart = parseDateMs(trip.startDate);
  const tripEnd = parseDateMs(trip.endDate) ?? tripStart;
  const bookingStart = parseDateMs(candidate.startDate);
  const bookingEnd = parseDateMs(candidate.endDate) ?? bookingStart;

  if (
    tripStart === null ||
    tripEnd === null ||
    bookingStart === null ||
    bookingEnd === null
  ) {
    return false;
  }

  const overlapsDate =
    bookingStart <= tripEnd + DAY_MS && bookingEnd >= tripStart - DAY_MS;
  if (!overlapsDate) {
    return false;
  }

  const tripDest = normalizeDestinationTerm(trip.destinationName);
  if (tripDest.length < 3) {
    return false;
  }

  const normalizedLocation = normalizeSearchText(
    [candidate.destination, candidate.address, candidate.searchableText]
      .filter(Boolean)
      .join(" "),
  );
  if (normalizedLocation.includes(tripDest)) {
    return true;
  }

  const bookingCity = normalizeDestinationTerm(candidate.destination);
  return bookingCity.length >= 3 && tripDest.includes(bookingCity);
}

export const doesBookingMatchTrip = doesBookingMatchTripStrict;

function scoreMatchForTrip(
  trip: TripMatchSummary,
  candidate: BookingMatchCandidate,
): number {
  const tripStart = parseDateMs(trip.startDate) ?? 0;
  const tripEnd = parseDateMs(trip.endDate) ?? tripStart;
  const bookingStart = parseDateMs(candidate.startDate) ?? 0;
  const bookingEnd = parseDateMs(candidate.endDate) ?? bookingStart;

  const exactOverlap = bookingStart <= tripEnd && bookingEnd >= tripStart;
  const overlapStart = Math.max(bookingStart, tripStart);
  const overlapEnd = Math.min(bookingEnd, tripEnd);
  const overlapDays = Math.max(0, Math.round((overlapEnd - overlapStart) / DAY_MS) + 1);

  const tripDest = normalizeDestinationTerm(trip.destinationName);
  const bookingDest = normalizeDestinationTerm(candidate.destination);
  const exactCityMatch =
    Boolean(tripDest && bookingDest) &&
    (bookingDest.includes(tripDest) || tripDest.includes(bookingDest));

  const startDistanceDays = Math.round(Math.abs(tripStart - bookingStart) / DAY_MS);

  return (
    (exactOverlap ? 10_000 : 0) +
    (exactCityMatch ? 1_000 : 0) +
    overlapDays * 50 -
    startDistanceDays
  );
}

/**
 * Picks at most one best-matching trip ID for an unassigned AUTO booking across all user trips.
 */
export function pickBestMatchingTripId(
  booking: Pick<
    TripBookingCardItem,
    | "tripId"
    | "tripLinkStatus"
    | "startDateIso"
    | "endDateIso"
    | "destination"
    | "address"
    | "title"
    | "subtitle"
  >,
  trips: TripMatchSummary[],
): string | null {
  const linkStatus = normalizeLinkStatus(booking.tripLinkStatus, booking.tripId);
  if (linkStatus === "UNLINKED") {
    return null;
  }
  if (booking.tripId) {
    return booking.tripId;
  }

  const candidate: BookingMatchCandidate = {
    startDate: booking.startDateIso,
    endDate: booking.endDateIso,
    destination: booking.destination,
    address: booking.address,
    searchableText: `${booking.title} ${booking.subtitle ?? ""}`,
  };

  let bestTripId: string | null = null;
  let bestScore = Number.NEGATIVE_INFINITY;

  for (const t of trips) {
    if (!doesBookingMatchTripStrict(t, candidate)) continue;
    const score = scoreMatchForTrip(t, candidate);
    if (
      score > bestScore ||
      (score === bestScore && bestTripId !== null && t.id < bestTripId)
    ) {
      bestScore = score;
      bestTripId = t.id;
    }
  }

  return bestTripId;
}

export interface ClassifiedTripBookings {
  tripBookings: TripBookingCardItem[];
  unassignedBookings: TripBookingCardItem[];
  otherBookings: TripBookingCardItem[];
}

/**
 * Partitions active bookings into 3 mutually exclusive buckets for the active trip.
 */
export function classifyBookingsForTrip(
  rawItems: TripBookingCardItem[],
  currentTrip: TripMatchSummary,
  allTrips: TripMatchSummary[],
): ClassifiedTripBookings {
  const mergedTrips = new Map<string, TripMatchSummary>();
  for (const t of allTrips) {
    mergedTrips.set(t.id, t);
  }
  mergedTrips.set(currentTrip.id, currentTrip);
  const candidateTrips = Array.from(mergedTrips.values());

  const tripBookings: TripBookingCardItem[] = [];
  const unassignedBookings: TripBookingCardItem[] = [];
  const otherBookings: TripBookingCardItem[] = [];

  for (const item of rawItems) {
    const linkStatus = normalizeLinkStatus(item.tripLinkStatus, item.tripId);

    if (linkStatus === "UNLINKED") {
      unassignedBookings.push({
        ...item,
        tripLinkStatus: "UNLINKED",
        assignmentMode: "UNASSIGNED",
        matchesTrip: false,
      });
      continue;
    }

    if (item.tripId) {
      if (item.tripId === currentTrip.id) {
        tripBookings.push({
          ...item,
          tripLinkStatus: "LINKED",
          assignmentMode: "LINKED",
          matchesTrip: true,
        });
      } else {
        otherBookings.push({
          ...item,
          tripLinkStatus: "LINKED",
          assignmentMode: "OTHER_TRIP",
          matchesTrip: false,
        });
      }
      continue;
    }

    const bestTripId = pickBestMatchingTripId(item, candidateTrips);
    if (bestTripId === currentTrip.id) {
      tripBookings.push({
        ...item,
        tripLinkStatus: "AUTO",
        assignmentMode: "AUTO_MATCHED",
        matchesTrip: true,
      });
    } else if (bestTripId !== null) {
      otherBookings.push({
        ...item,
        tripLinkStatus: "AUTO",
        assignmentMode: "OTHER_TRIP",
        matchesTrip: false,
      });
    } else {
      unassignedBookings.push({
        ...item,
        tripLinkStatus: "AUTO",
        assignmentMode: "UNASSIGNED",
        matchesTrip: false,
      });
    }
  }

  return { tripBookings, unassignedBookings, otherBookings };
}

function mapHotelBooking(booking: HotelBooking): TripBookingCardItem {
  const checkIn = formatShortIsoDate(booking.check_in);
  const checkOut = formatShortIsoDate(booking.check_out);
  const linkStatus = normalizeLinkStatus(
    booking.trip_link_status,
    booking.trip_id,
  );
  return {
    id: `hotel:${booking.id}`,
    rawId: booking.id,
    vertical: "HOTEL",
    title: booking.property_name || booking.room_name || "Hotel Stay",
    subtitle: booking.room_name || undefined,
    dateLabel: checkOut ? `${checkIn} → ${checkOut}` : checkIn,
    startDateIso: booking.check_in,
    endDateIso: booking.check_out,
    status: booking.status,
    totalAmount: booking.total,
    currency: booking.currency || "VND",
    expiresAtIso: booking.expires_at,
    tripId: booking.trip_id ?? null,
    tripLinkStatus: linkStatus,
    destination: booking.destination ?? null,
    address: booking.address ?? null,
    assignmentMode: "UNASSIGNED",
    matchesTrip: false,
    href: "/reservations?tab=hotels",
  };
}

function mapRestaurantReservation(
  reservation: RestaurantReservationDto,
): TripBookingCardItem {
  const datePart = formatShortIsoDate(reservation.startAt);
  const timeMatch = reservation.startAt?.match(/T(\d{2}:\d{2})/);
  const name =
    reservation.businessNameSnapshot || reservation.businessName || "Restaurant";
  const partySize = (reservation.adults || 0) + (reservation.children || 0);
  const linkStatus = normalizeLinkStatus(
    reservation.tripLinkStatus,
    reservation.tripId,
  );
  return {
    id: `restaurant:${reservation.id}`,
    rawId: reservation.id,
    vertical: "RESTAURANT",
    title: name,
    subtitle: partySize > 0 ? `${partySize}` : undefined,
    dateLabel: timeMatch ? `${datePart} · ${timeMatch[1]}` : datePart,
    startDateIso: reservation.startAt,
    endDateIso: reservation.startAt,
    status: reservation.state,
    tripId: reservation.tripId ?? null,
    tripLinkStatus: linkStatus,
    destination: reservation.destination ?? null,
    address: reservation.address ?? null,
    assignmentMode: "UNASSIGNED",
    matchesTrip: false,
    href: "/reservations?tab=restaurants",
  };
}

function mapRentalBooking(rental: RentalBookingOrderDto): TripBookingCardItem {
  const pickup = formatShortIsoDate(rental.pickupAt);
  const ret = formatShortIsoDate(rental.returnAt);
  const linkStatus = normalizeLinkStatus(rental.tripLinkStatus, rental.tripId);
  return {
    id: `rental:${rental.id}`,
    rawId: rental.id,
    vertical: "RENTAL",
    title: rental.rentalItemName || rental.businessName || "Rental",
    subtitle: rental.businessName || undefined,
    dateLabel: ret ? `${pickup} → ${ret}` : pickup,
    startDateIso: rental.pickupAt,
    endDateIso: rental.returnAt,
    status: rental.status,
    totalAmount: rental.totalAmount,
    currency: "VND",
    tripId: rental.tripId ?? null,
    tripLinkStatus: linkStatus,
    destination: rental.destination ?? null,
    address: rental.address ?? rental.deliveryAddress ?? null,
    assignmentMode: "UNASSIGNED",
    matchesTrip: false,
    href: "/reservations?tab=rentals",
  };
}

export function useTripBookings(
  trip: TripMatchSummary | null,
  enabled = true,
  allUserTrips?: TripMatchSummary[],
): UseTripBookingsResult {
  const { t } = useTranslation();
  const isAuthenticated = useAuthStore((state) => state.isAuthenticated);
  const storeTrips = useTripStore((state) => state.trips);
  const storeHasFetched = useTripStore((state) => state.hasFetched);
  const storeFetchTrips = useTripStore((state) => state.fetchTrips);

  const activeKey =
    trip && enabled && isAuthenticated
      ? `${trip.id}:${trip.startDate}:${trip.endDate}:${trip.destinationName}:${trip.notes ?? ""}`
      : null;

  const [state, setState] = React.useState<{
    key: string;
    items: TripBookingCardItem[];
    error: string | null;
  } | null>(null);
  const [refreshTick, setRefreshTick] = React.useState(0);
  const [mutatingBookingId, setMutatingBookingId] = React.useState<
    string | null
  >(null);
  const suppressSelfEventRef = React.useRef(false);

  const refetch = React.useCallback(() => {
    setRefreshTick((n) => n + 1);
  }, []);

  React.useEffect(() => {
    if (
      allUserTrips !== undefined ||
      !enabled ||
      !isAuthenticated ||
      storeHasFetched ||
      typeof storeFetchTrips !== "function"
    ) {
      return;
    }
    void storeFetchTrips();
  }, [
    allUserTrips,
    enabled,
    isAuthenticated,
    storeHasFetched,
    storeFetchTrips,
  ]);

  React.useEffect(() => {
    if (typeof window === "undefined") return;
    const handleChanged = () => {
      if (suppressSelfEventRef.current) return;
      setRefreshTick((n) => n + 1);
    };
    window.addEventListener(BOOKING_ACTIVITY_CHANGED_EVENT, handleChanged);
    return () => {
      window.removeEventListener(BOOKING_ACTIVITY_CHANGED_EVENT, handleChanged);
    };
  }, []);

  React.useEffect(() => {
    if (!trip || !activeKey) return;

    let cancelled = false;
    Promise.allSettled([
      typeof hotelApi === "function"
        ? hotelApi<HotelBooking[]>("/bookings")
        : Promise.resolve([]),
      typeof getMyRestaurantReservations === "function"
        ? getMyRestaurantReservations(0, 100)
        : Promise.resolve([]),
      typeof getMyRentalBookings === "function"
        ? getMyRentalBookings()
        : Promise.resolve([]),
    ]).then(([hotelsRes, restaurantsRes, rentalsRes]) => {
      if (cancelled) return;

      const allFailed =
        hotelsRes.status === "rejected" &&
        restaurantsRes.status === "rejected" &&
        rentalsRes.status === "rejected";

      if (allFailed) {
        setState({
          key: activeKey,
          items: [],
          error: getSafeErrorMessage(hotelsRes.reason),
        });
        return;
      }

      const items: TripBookingCardItem[] = [];
      if (hotelsRes.status === "fulfilled" && Array.isArray(hotelsRes.value)) {
        for (const booking of hotelsRes.value) {
          items.push(mapHotelBooking(booking));
        }
      }
      if (restaurantsRes.status === "fulfilled") {
        for (const res of extractRestaurantList(restaurantsRes.value)) {
          items.push(mapRestaurantReservation(res));
        }
      }
      if (rentalsRes.status === "fulfilled" && Array.isArray(rentalsRes.value)) {
        for (const rental of rentalsRes.value) {
          items.push(mapRentalBooking(rental));
        }
      }

      const activeItems = items.filter((item) =>
        isBookingActiveAndUnexpired(item),
      );

      activeItems.sort((a, b) =>
        (b.startDateIso || "").localeCompare(a.startDateIso || ""),
      );

      setState({
        key: activeKey,
        items: activeItems,
        error: null,
      });
    });

    return () => {
      cancelled = true;
    };
  }, [trip, activeKey, refreshTick]);

  const effectiveTrips = React.useMemo(
    () => allUserTrips ?? storeTrips,
    [allUserTrips, storeTrips],
  );

  const loading = Boolean(activeKey && state?.key !== activeKey);
  const resolvedItems = React.useMemo(
    () => (activeKey && state?.key === activeKey ? state.items : []),
    [activeKey, state],
  );

  const { tripBookings, unassignedBookings, otherBookings } = React.useMemo(() => {
    if (!trip || resolvedItems.length === 0) {
      return {
        tripBookings: [] as TripBookingCardItem[],
        unassignedBookings: [] as TripBookingCardItem[],
        otherBookings: [] as TripBookingCardItem[],
      };
    }
    return classifyBookingsForTrip(resolvedItems, trip, effectiveTrips);
  }, [resolvedItems, trip, effectiveTrips]);

  const mutateTripLink = React.useCallback(
    async (
      booking: TripBookingCardItem,
      targetTripId: string | null,
      mode: "LINK" | "UNLINK",
    ) => {
      if (mutatingBookingId) return;
      setMutatingBookingId(booking.id);
      const targetRawId =
        booking.rawId ??
        booking.id.replace(/^(hotel|restaurant|rental):/, "");
      try {
        if (booking.vertical === "HOTEL") {
          await linkHotelBookingToTrip(targetRawId, {
            tripId: targetTripId,
            mode,
          });
        } else if (booking.vertical === "RESTAURANT") {
          await linkRestaurantReservationToTrip(targetRawId, {
            tripId: targetTripId,
            mode,
          });
        } else {
          await linkRentalBookingToTrip(targetRawId, {
            tripId: targetTripId,
            mode,
          });
        }

        const nextLinkStatus: TripLinkStatus =
          mode === "LINK" ? "LINKED" : "UNLINKED";
        setState((prev) =>
          prev
            ? {
                ...prev,
                items: prev.items.map((item) =>
                  item.id === booking.id
                    ? {
                        ...item,
                        tripId: mode === "LINK" ? targetTripId : null,
                        tripLinkStatus: nextLinkStatus,
                      }
                    : item,
                ),
              }
            : prev,
        );

        toast.success(
          mode === "LINK"
            ? t("trip.panels.bookingLinkedSuccess")
            : t("trip.panels.bookingUnlinkedSuccess"),
        );

        if (typeof window !== "undefined") {
          suppressSelfEventRef.current = true;
          try {
            window.dispatchEvent(new Event(BOOKING_ACTIVITY_CHANGED_EVENT));
          } finally {
            suppressSelfEventRef.current = false;
          }
        }
      } catch (err) {
        toast.error(getSafeErrorMessage(err));
      } finally {
        setMutatingBookingId(null);
      }
    },
    [mutatingBookingId, t],
  );

  const linkBookingToTrip = React.useCallback(
    async (booking: TripBookingCardItem, targetTripId?: string) => {
      const resolvedTripId = targetTripId ?? trip?.id;
      if (!resolvedTripId) return;
      await mutateTripLink(booking, resolvedTripId, "LINK");
    },
    [mutateTripLink, trip?.id],
  );

  const unlinkBookingFromTrip = React.useCallback(
    async (booking: TripBookingCardItem) => {
      await mutateTripLink(booking, null, "UNLINK");
    },
    [mutateTripLink],
  );

  return {
    tripBookings,
    unassignedBookings,
    otherBookings,
    loading,
    error: activeKey && state?.key === activeKey ? state.error : null,
    mutatingBookingId,
    linkBookingToTrip,
    unlinkBookingFromTrip,
    refetch,
  };
}
