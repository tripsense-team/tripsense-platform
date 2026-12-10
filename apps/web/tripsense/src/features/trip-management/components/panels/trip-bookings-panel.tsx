"use client";

import * as React from "react";
import Link from "next/link";
import {
  ArrowUpRight,
  BedDouble,
  Bike,
  CalendarDays,
  Car,
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Clock,
  Hotel,
  Link2,
  Loader2,
  MapPin,
  Pin,
  RefreshCw,
  ShieldCheck,
  Sparkles,
  Truck,
  Unlink2,
  Utensils,
} from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { trackEvent } from "@/lib/analytics";
import { HotelReservationDialog } from "@/features/partner/components/hotel-reservation-dialog";
import { RentalReservationDialog } from "@/features/partner/components/rental-reservation-dialog";
import { RestaurantReservationDialog } from "@/features/partner/components/restaurant-reservation-dialog";
import type {
  PublicHotelListingDto,
  PublicRentalListingDto,
  PublicRestaurantListingDto,
  RentalItemDto,
} from "@/features/partner/types";
import type {
  TripBookingCardItem,
  TripBookingVertical,
} from "../../hooks/use-trip-bookings";
import type {
  PartnerHotelRecommendationDto,
  PartnerRentalRecommendationDto,
  PartnerRestaurantRecommendationDto,
  TripResponse,
} from "../../types";
import {
  RestaurantDishPhotoStrip,
  classifyRentalFilter,
  formatRestaurantPriceRange,
  formatVndPrice,
  getBudgetFitBadge,
} from "../partner-recommendations";

export interface TripBookingsPanelProps {
  trip?: TripResponse | null;
  tripBookings: TripBookingCardItem[];
  unassignedBookings?: TripBookingCardItem[];
  otherBookingsCount: number;
  loading?: boolean;
  error?: string | null;
  mutatingBookingId?: string | null;
  onRetry?: () => void;
  onLinkBookingToTrip?: (booking: TripBookingCardItem) => void;
  onUnlinkBookingFromTrip?: (booking: TripBookingCardItem) => void;
  partnerHotels?: PartnerHotelRecommendationDto[];
  partnerRentals?: PartnerRentalRecommendationDto[];
  partnerRestaurants?: PartnerRestaurantRecommendationDto[];
  partnerHotelPhotoUrls?: Record<string, string>;
  nightsCount?: number;
  rentalDaysCount?: number;
  className?: string;
}

function getVerticalMeta(vertical: TripBookingVertical) {
  switch (vertical) {
    case "HOTEL":
      return {
        icon: Hotel,
        tone: "bg-primary/10 text-primary border-primary/20",
      };
    case "RESTAURANT":
      return {
        icon: Utensils,
        tone: "bg-amber-500/10 text-amber-600 dark:text-amber-400 border-amber-500/20",
      };
    case "RENTAL":
      return {
        icon: Car,
        tone: "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border-emerald-500/20",
      };
  }
}

function getStatusBadgeTone(status: string): string {
  const normalized = (status || "").toUpperCase();
  if (
    normalized === "CONFIRMED" ||
    normalized === "COMPLETED" ||
    normalized === "CHECKED_IN" ||
    normalized === "IN_USE" ||
    normalized === "CHECKED_OUT"
  ) {
    return "bg-emerald-500/10 text-emerald-700 dark:text-emerald-400 border-emerald-500/20";
  }
  if (
    normalized === "CANCELLED" ||
    normalized === "REJECTED" ||
    normalized === "EXPIRED" ||
    normalized === "NO_SHOW"
  ) {
    return "bg-destructive/10 text-destructive border-destructive/20";
  }
  return "bg-amber-500/10 text-amber-700 dark:text-amber-400 border-amber-500/20";
}

function getStatusBadgeLabel(
  status: string,
  t: (key: string, params?: Record<string, string | number>) => string,
): string {
  switch ((status || "").toUpperCase()) {
    case "CONFIRMED":
      return t("trip.panels.bookingStatus.confirmed");
    case "HELD":
      return t("trip.panels.bookingStatus.held");
    case "PENDING":
      return t("trip.panels.bookingStatus.pending");
    case "REQUESTED":
      return t("trip.panels.bookingStatus.requested");
    case "CHECKED_IN":
      return t("trip.panels.bookingStatus.checkedIn");
    case "IN_USE":
      return t("trip.panels.bookingStatus.inUse");
    case "EXPIRED":
      return t("trip.panels.bookingStatus.expired");
    case "CANCELLED":
      return t("trip.panels.bookingStatus.cancelled");
    case "REJECTED":
      return t("trip.panels.bookingStatus.rejected");
    default:
      return status;
  }
}

function getPartnerConfirmationHint(
  status: string,
  vertical: TripBookingVertical,
  t: (key: string, params?: Record<string, string | number>) => string,
): { tone: "pending" | "confirmed" | "active"; text: string } | null {
  const normalized = (status || "").toUpperCase();
  if (
    normalized === "HELD" ||
    normalized === "PENDING" ||
    normalized === "REQUESTED"
  ) {
    const key =
      vertical === "HOTEL"
        ? "trip.panels.bookingConfirmationHint.awaitingPartnerHotel"
        : vertical === "RESTAURANT"
          ? "trip.panels.bookingConfirmationHint.awaitingPartnerRestaurant"
          : "trip.panels.bookingConfirmationHint.awaitingPartnerRental";
    return { tone: "pending", text: t(key) };
  }
  if (normalized === "CONFIRMED") {
    return {
      tone: "confirmed",
      text: t("trip.panels.bookingConfirmationHint.confirmedReady"),
    };
  }
  if (normalized === "CHECKED_IN" || normalized === "IN_USE") {
    return {
      tone: "active",
      text: t("trip.panels.bookingConfirmationHint.inProgress"),
    };
  }
  return null;
}

export function TripBookingsPanel({
  trip,
  tripBookings,
  unassignedBookings = [],
  otherBookingsCount,
  loading = false,
  error = null,
  mutatingBookingId = null,
  onRetry,
  onLinkBookingToTrip,
  onUnlinkBookingFromTrip,
  partnerHotels = [],
  partnerRentals = [],
  partnerRestaurants = [],
  partnerHotelPhotoUrls = {},
  nightsCount = 1,
  rentalDaysCount = 1,
  className,
}: TripBookingsPanelProps) {
  const { locale, t } = useTranslation();
  const [bookingHotel, setBookingHotel] =
    React.useState<PublicHotelListingDto | null>(null);
  const [bookingRental, setBookingRental] = React.useState<{
    rental: PublicRentalListingDto;
    item: RentalItemDto;
  } | null>(null);
  const [bookingRestaurant, setBookingRestaurant] =
    React.useState<PublicRestaurantListingDto | null>(null);
  const [expandedSuggestionsTripKey, setExpandedSuggestionsTripKey] =
    React.useState<string | null>(null);
  const [expandedUnassignedTripKey, setExpandedUnassignedTripKey] =
    React.useState<string | null>(null);
  const currentSuggestionsKey = trip?.id ?? "__default__";
  const showSuggestions = expandedSuggestionsTripKey === currentSuggestionsKey;
  const showUnassigned = expandedUnassignedTripKey === currentSuggestionsKey;

  const hasHotelBooking = React.useMemo(
    () =>
      tripBookings.some(
        (b) =>
          b.vertical === "HOTEL" &&
          !["CANCELLED", "REJECTED", "EXPIRED"].includes(
            (b.status || "").toUpperCase(),
          ),
      ),
    [tripBookings],
  );

  const hasRentalBooking = React.useMemo(
    () =>
      tripBookings.some(
        (b) =>
          b.vertical === "RENTAL" &&
          !["CANCELLED", "REJECTED", "EXPIRED"].includes(
            (b.status || "").toUpperCase(),
          ),
      ),
    [tripBookings],
  );

  const hasRestaurantBooking = React.useMemo(
    () =>
      tripBookings.some(
        (b) =>
          b.vertical === "RESTAURANT" &&
          !["CANCELLED", "REJECTED", "EXPIRED"].includes(
            (b.status || "").toUpperCase(),
          ),
      ),
    [tripBookings],
  );

  const showHotelReadiness = !hasHotelBooking && partnerHotels.length > 0;
  const showRentalReadiness = !hasRentalBooking && partnerRentals.length > 0;
  const showOptionalDining =
    !hasRestaurantBooking && partnerRestaurants.length > 0;
  const hasPartnerSuggestions =
    showHotelReadiness || showRentalReadiness || showOptionalDining;

  const trackedRef = React.useRef<string | null>(null);
  React.useEffect(() => {
    if (!showSuggestions) return;
    const count =
      (showHotelReadiness ? partnerHotels.length : 0) +
      (showRentalReadiness ? partnerRentals.length : 0);
    const key = `${trip?.id ?? "none"}:${showHotelReadiness}:${showRentalReadiness}`;
    if (count > 0 && trackedRef.current !== key) {
      trackedRef.current = key;
      trackEvent("trip_partner_rec_viewed", {
        surface: "bookings_checklist",
        vertical:
          showHotelReadiness && showRentalReadiness
            ? "both"
            : showHotelReadiness
              ? "hotel"
              : "rental",
        match_count: count,
      });
    }
  }, [
    showSuggestions,
    trip?.id,
    showHotelReadiness,
    showRentalReadiness,
    partnerHotels.length,
    partnerRentals.length,
  ]);

  if (loading) {
    return (
      <div className={cn("py-12 flex items-center justify-center gap-2 text-xs text-muted-foreground", className)}>
        <Loader2 className="size-4 animate-spin text-primary" />
        <span>{t("common.loading")}</span>
      </div>
    );
  }

  return (
    <div className={cn("space-y-4", className)} data-testid="trip-bookings-panel">
      <div className="flex items-center justify-between gap-2">
        <div>
          <h3 className="text-sm font-bold text-foreground">
            {t("trip.panels.bookingsTitle")}
          </h3>
          <p className="text-xs text-muted-foreground">
            {t("trip.panels.bookingsSubtitle")}
          </p>
        </div>
        <Button
          asChild
          variant="outline"
          size="sm"
          className="h-8 rounded-full px-3 text-xs font-semibold gap-1 shrink-0"
        >
          <Link href="/reservations">
            <span>{t("trip.panels.allReservations")}</span>
            <ArrowUpRight className="size-3.5" />
          </Link>
        </Button>
      </div>

      {error && (
        <div className="flex items-center justify-between gap-2 rounded-2xl border border-destructive/25 bg-destructive/5 px-3.5 py-2.5 text-xs text-destructive">
          <span>{error}</span>
          {onRetry && (
            <Button
              type="button"
              variant="ghost"
              size="sm"
              onClick={onRetry}
              className="h-7 px-2 text-xs text-destructive hover:text-destructive"
            >
              <RefreshCw className="size-3 mr-1" />
              {t("common.retry")}
            </Button>
          )}
        </div>
      )}

      {tripBookings.length === 0 ? (
        <div
          className="rounded-2xl border border-dashed border-border/80 bg-card/50 p-6 text-center space-y-3"
          data-testid="trip-bookings-empty"
        >
          <div className="mx-auto flex size-11 items-center justify-center rounded-2xl bg-primary/10 text-primary">
            <Hotel className="size-5" />
          </div>
          <div className="space-y-1">
            <p className="text-sm font-semibold text-foreground">
              {t("trip.panels.bookingsEmptyTitle")}
            </p>
            <p className="text-xs text-muted-foreground max-w-sm mx-auto leading-relaxed">
              {t("trip.panels.bookingsEmptyDesc")}
            </p>
          </div>
          <div className="flex flex-wrap items-center justify-center gap-2 pt-1">
            <Button
              asChild
              size="sm"
              className="h-8 rounded-full px-4 text-xs font-semibold"
            >
              <Link href="/hotels">{t("trip.panels.browseHotels")}</Link>
            </Button>
            <Button
              asChild
              variant="outline"
              size="sm"
              className="h-8 rounded-full px-4 text-xs font-semibold"
            >
              <Link href="/services">{t("trip.panels.browseServices")}</Link>
            </Button>
          </div>
        </div>
      ) : (
        <div className="space-y-2.5">
          {tripBookings.map((booking) => {
            const meta = getVerticalMeta(booking.vertical);
            const Icon = meta.icon;
            const confirmationHint = getPartnerConfirmationHint(
              booking.status,
              booking.vertical,
              t,
            );
            const isMutating = mutatingBookingId === booking.id;
            const showActions = Boolean(
              (booking.assignmentMode === "AUTO_MATCHED" &&
                onLinkBookingToTrip) ||
                onUnlinkBookingFromTrip,
            );

            return (
              <div
                key={booking.id}
                data-testid={`trip-booking-card-${booking.id}`}
                className="rounded-2xl border border-border/75 bg-card p-3.5 transition-all hover:border-border hover:shadow-xs space-y-2.5"
              >
                <Link
                  href={booking.href}
                  className="group flex items-center justify-between gap-3 min-w-0"
                >
                  <div className="flex items-center gap-3 min-w-0">
                    <div
                      className={cn(
                        "flex size-10 shrink-0 items-center justify-center rounded-xl border",
                        meta.tone,
                      )}
                    >
                      <Icon className="size-4" />
                    </div>
                    <div className="min-w-0 space-y-0.5">
                      <div className="flex flex-wrap items-center gap-1.5 min-w-0">
                        <p className="text-sm font-semibold text-foreground truncate group-hover:text-primary transition-colors">
                          {booking.title}
                        </p>
                        <Badge
                          variant="outline"
                          className={cn(
                            "text-xs font-medium px-2 py-0 rounded-full shrink-0",
                            getStatusBadgeTone(booking.status),
                          )}
                        >
                          {getStatusBadgeLabel(booking.status, t)}
                        </Badge>
                        {booking.assignmentMode === "AUTO_MATCHED" && (
                          <Badge
                            variant="outline"
                            className="text-micro font-medium px-2 py-0 rounded-full shrink-0 border-border/70 bg-muted/45 text-muted-foreground"
                          >
                            {t("trip.panels.bookingAutoMatchedBadge")}
                          </Badge>
                        )}
                      </div>
                      <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs text-muted-foreground">
                        <span className="inline-flex items-center gap-1">
                          <CalendarDays className="size-3 shrink-0" />
                          {booking.dateLabel}
                        </span>
                        {booking.subtitle && (
                          <span className="truncate">
                            ·{" "}
                            {booking.vertical === "RESTAURANT"
                              ? t("trip.panels.bookingGuests", {
                                  count: booking.subtitle,
                                })
                              : booking.subtitle}
                          </span>
                        )}
                      </div>
                    </div>
                  </div>

                  <div className="flex items-center gap-2 shrink-0">
                    {typeof booking.totalAmount === "number" &&
                      booking.totalAmount > 0 && (
                        <span className="text-xs font-semibold text-foreground tabular-nums hidden sm:inline">
                          {booking.totalAmount.toLocaleString(
                            locale === "vi" ? "vi-VN" : "en-US",
                          )}{" "}
                          {booking.currency || "VND"}
                        </span>
                      )}
                    <ArrowUpRight className="size-4 text-muted-foreground group-hover:text-foreground transition-colors" />
                  </div>
                </Link>

                {(confirmationHint || showActions) && (
                  <div className="flex flex-wrap items-center justify-between gap-2 pt-2 border-t border-border/50">
                    {confirmationHint ? (
                      <p
                        data-testid={`booking-confirmation-hint-${booking.id}`}
                        className={cn(
                          "inline-flex items-center gap-1.5 text-xs leading-snug",
                          confirmationHint.tone === "pending"
                            ? "text-amber-700 dark:text-amber-400"
                            : "text-emerald-700 dark:text-emerald-400",
                        )}
                      >
                        {confirmationHint.tone === "pending" ? (
                          <Clock className="size-3.5 shrink-0" />
                        ) : (
                          <CheckCircle2 className="size-3.5 shrink-0" />
                        )}
                        <span>{confirmationHint.text}</span>
                      </p>
                    ) : (
                      <span />
                    )}

                    {showActions && (
                      <div className="flex items-center gap-1.5 shrink-0">
                        {booking.assignmentMode === "AUTO_MATCHED" &&
                          onLinkBookingToTrip && (
                            <Button
                              type="button"
                              variant="outline"
                              size="sm"
                              disabled={isMutating}
                              data-testid={`pin-booking-btn-${booking.id}`}
                              onClick={() => onLinkBookingToTrip(booking)}
                              className="h-7 rounded-full px-2.5 text-xs font-medium gap-1 cursor-pointer"
                            >
                              {isMutating ? (
                                <Loader2 className="size-3 animate-spin" />
                              ) : (
                                <Pin className="size-3" />
                              )}
                              <span>{t("trip.panels.pinToTrip")}</span>
                            </Button>
                          )}
                        {onUnlinkBookingFromTrip && (
                          <Button
                            type="button"
                            variant="ghost"
                            size="sm"
                            disabled={isMutating}
                            data-testid={`unlink-booking-btn-${booking.id}`}
                            onClick={() => onUnlinkBookingFromTrip(booking)}
                            className="h-7 rounded-full px-2.5 text-xs font-medium text-muted-foreground hover:text-destructive gap-1 cursor-pointer"
                          >
                            {isMutating ? (
                              <Loader2 className="size-3 animate-spin" />
                            ) : (
                              <Unlink2 className="size-3" />
                            )}
                            <span>{t("trip.panels.notThisTrip")}</span>
                          </Button>
                        )}
                      </div>
                    )}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}

      {/* Optional collapsed-by-default partner suggestions (calm, non-pushy UX) */}
      {hasPartnerSuggestions && (
        <div
          className="rounded-2xl border border-border/70 bg-card/60 overflow-hidden"
          data-testid="trip-bookings-partner-suggestions"
        >
          <button
            type="button"
            data-testid="bookings-partner-suggestions-toggle"
            onClick={() =>
              setExpandedSuggestionsTripKey((prev) =>
                prev === currentSuggestionsKey ? null : currentSuggestionsKey,
              )
            }
            className="flex w-full items-center justify-between gap-3 px-4 py-3 text-left hover:bg-muted/40 transition-colors cursor-pointer"
          >
            <div className="flex items-center gap-2.5 min-w-0">
              <Sparkles className="size-4 text-primary shrink-0" />
              <div className="min-w-0">
                <p className="text-xs font-semibold text-foreground truncate">
                  {trip?.destinationName
                    ? t("trip.panels.partnerSuggestionsToggleTitleDest", {
                        destination: trip.destinationName,
                      })
                    : t("trip.panels.partnerSuggestionsToggleTitle")}
                </p>
                <p className="text-xs text-muted-foreground truncate">
                  {[
                    showHotelReadiness
                      ? t("trip.panels.partnerCountHotels", {
                          count: partnerHotels.length,
                        })
                      : null,
                    showRentalReadiness
                      ? t("trip.panels.partnerCountRentals", {
                          count: partnerRentals.length,
                        })
                      : null,
                    showOptionalDining
                      ? t("trip.panels.partnerCountRestaurants", {
                          count: partnerRestaurants.length,
                        })
                      : null,
                  ]
                    .filter(Boolean)
                    .join(" · ")}
                </p>
              </div>
            </div>
            <span className="inline-flex items-center gap-1 rounded-full border border-border/70 bg-background px-2.5 py-1 text-xs font-semibold text-foreground shrink-0">
              <span>
                {showSuggestions
                  ? t("trip.panels.hideSuggestions")
                  : t("trip.panels.viewSuggestions")}
              </span>
              {showSuggestions ? (
                <ChevronUp className="size-3.5" />
              ) : (
                <ChevronDown className="size-3.5" />
              )}
            </span>
          </button>

          {showSuggestions && (
            <div
              className="space-y-4 border-t border-border/60 p-4"
              data-testid="trip-bookings-partner-readiness"
            >
              {showHotelReadiness && (
                <div className="space-y-2.5" data-testid="bookings-readiness-hotels">
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2">
                      <BedDouble className="size-4 text-primary" />
                      <h4 className="text-xs font-bold uppercase tracking-wider text-foreground">
                        {t("trip.partnerRecs.readinessStayTitle")}
                      </h4>
                    </div>
                    <Link
                      href="/hotels"
                      className="text-xs font-semibold text-primary hover:underline"
                    >
                      {t("trip.panels.browseHotels")}
                    </Link>
                  </div>

                  <div className="space-y-2">
                    {partnerHotels.slice(0, 3).map((entry) => {
                      const { hotel } = entry;
                      const photoUrl = partnerHotelPhotoUrls[hotel.id];
                      const fitBadge = getBudgetFitBadge(entry.budgetFit, t);

                      return (
                        <div
                          key={hotel.id}
                          data-testid={`bookings-rec-hotel-${hotel.id}`}
                          className="flex items-center justify-between gap-3 rounded-2xl border border-border/75 bg-card p-3 shadow-2xs hover:border-border transition-colors"
                        >
                          <div className="flex items-center gap-3 min-w-0 flex-1">
                            <div className="size-12 rounded-xl overflow-hidden bg-muted border border-border/50 shrink-0 flex items-center justify-center">
                              {photoUrl ? (
                                // eslint-disable-next-line @next/next/no-img-element
                                <img
                                  src={photoUrl}
                                  alt={hotel.displayName}
                                  loading="lazy"
                                  className="h-full w-full object-cover"
                                />
                              ) : (
                                <BedDouble className="size-4 text-muted-foreground/60" />
                              )}
                            </div>
                            <div className="min-w-0 flex-1 space-y-0.5">
                              <div className="flex items-center gap-1.5 min-w-0">
                                <p className="text-xs sm:text-sm font-semibold text-foreground truncate">
                                  {hotel.displayName}
                                </p>
                                {hotel.verifiedPartner && (
                                  <ShieldCheck className="size-3.5 text-emerald-600 shrink-0" />
                                )}
                              </div>
                              <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-micro text-muted-foreground">
                                {hotel.minPricePerNight ? (
                                  <span className="font-semibold text-foreground tabular-nums">
                                    {t("trip.partnerRecs.priceFromPerNight", {
                                      price: formatVndPrice(
                                        hotel.minPricePerNight,
                                        locale,
                                      ),
                                    })}
                                  </span>
                                ) : null}
                                {nightsCount > 1 && entry.estimatedTripTotal > 0 ? (
                                  <span className="tabular-nums">
                                    ·{" "}
                                    {t("trip.partnerRecs.estimatedNightsTotal", {
                                      nights: nightsCount,
                                      total: formatVndPrice(
                                        entry.estimatedTripTotal,
                                        locale,
                                      ),
                                    })}
                                  </span>
                                ) : null}
                                {fitBadge && (
                                  <span
                                    className={cn(
                                      "inline-flex items-center gap-0.5 rounded-full border px-1.5 py-0 text-micro font-medium",
                                      fitBadge.tone,
                                    )}
                                  >
                                    <Sparkles className="size-2.5" />
                                    {fitBadge.label}
                                  </span>
                                )}
                              </div>
                            </div>
                          </div>

                          <Button
                            type="button"
                            size="sm"
                            data-testid={`bookings-rec-hotel-book-${hotel.id}`}
                            onClick={() => {
                              trackEvent("trip_partner_booking_started", {
                                surface: "bookings_checklist",
                                vertical: "hotel",
                              });
                              setBookingHotel(hotel);
                            }}
                            className="h-8 rounded-full px-3 text-xs font-semibold shrink-0 cursor-pointer"
                          >
                            {t("trip.bookAction")}
                          </Button>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              {showRentalReadiness && (
                <div className="space-y-2.5" data-testid="bookings-readiness-rentals">
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2">
                      <Car className="size-4 text-emerald-600 dark:text-emerald-400" />
                      <h4 className="text-xs font-bold uppercase tracking-wider text-foreground">
                        {t("trip.partnerRecs.readinessMobilityTitle")}
                      </h4>
                    </div>
                    <Link
                      href="/services?category=rentals"
                      className="text-xs font-semibold text-primary hover:underline"
                    >
                      {t("trip.panels.browseServices")}
                    </Link>
                  </div>

                  <div className="space-y-2">
                    {partnerRentals.slice(0, 3).map((entry) => {
                      const { rental, featuredItem } = entry;
                      const thumb =
                        featuredItem.thumbnailUrl || featuredItem.images?.[0];
                      const isMotorbike =
                        classifyRentalFilter(featuredItem.category) === "MOTORBIKE";

                      return (
                        <div
                          key={featuredItem.id}
                          data-testid={`bookings-rec-rental-${featuredItem.id}`}
                          className="flex items-center justify-between gap-3 rounded-2xl border border-border/75 bg-card p-3 shadow-2xs hover:border-border transition-colors"
                        >
                          <div className="flex items-center gap-3 min-w-0 flex-1">
                            <div className="size-12 rounded-xl overflow-hidden bg-muted border border-border/50 shrink-0 flex items-center justify-center">
                              {thumb ? (
                                // eslint-disable-next-line @next/next/no-img-element
                                <img
                                  src={thumb}
                                  alt={featuredItem.name}
                                  loading="lazy"
                                  className="h-full w-full object-cover"
                                />
                              ) : isMotorbike ? (
                                <Bike className="size-4 text-muted-foreground/60" />
                              ) : (
                                <Car className="size-4 text-muted-foreground/60" />
                              )}
                            </div>
                            <div className="min-w-0 flex-1 space-y-0.5">
                              <div className="flex items-center gap-1.5 min-w-0">
                                <p className="text-xs sm:text-sm font-semibold text-foreground truncate">
                                  {featuredItem.name}
                                </p>
                                {rental.verifiedPartner && (
                                  <ShieldCheck className="size-3.5 text-emerald-600 shrink-0" />
                                )}
                              </div>
                              <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-micro text-muted-foreground">
                                <span className="font-semibold text-foreground tabular-nums">
                                  {t("trip.partnerRecs.pricePerDay", {
                                    price: formatVndPrice(
                                      featuredItem.pricePerDay,
                                      locale,
                                    ),
                                  })}
                                </span>
                                {rentalDaysCount > 1 &&
                                  entry.estimatedTripTotal > 0 && (
                                    <span className="tabular-nums">
                                      ·{" "}
                                      {t("trip.partnerRecs.estimatedDaysTotal", {
                                        days: rentalDaysCount,
                                        total: formatVndPrice(
                                          entry.estimatedTripTotal,
                                          locale,
                                        ),
                                      })}
                                    </span>
                                  )}
                                {featuredItem.deliveryAvailable && (
                                  <span className="inline-flex items-center gap-0.5 text-emerald-700 dark:text-emerald-400">
                                    <Truck className="size-3" />
                                    {t("trip.partnerRecs.deliveryAvailable")}
                                  </span>
                                )}
                                {rental.address && !featuredItem.deliveryAvailable && (
                                  <span className="inline-flex items-center gap-0.5 truncate max-w-[160px]">
                                    <MapPin className="size-3 shrink-0" />
                                    <span className="truncate">{rental.displayName}</span>
                                  </span>
                                )}
                              </div>
                            </div>
                          </div>

                          <Button
                            type="button"
                            size="sm"
                            data-testid={`bookings-rec-rental-book-${featuredItem.id}`}
                            onClick={() => {
                              trackEvent("trip_partner_booking_started", {
                                surface: "bookings_checklist",
                                vertical: "rental",
                              });
                              setBookingRental({ rental, item: featuredItem });
                            }}
                            className="h-8 rounded-full px-3 text-xs font-semibold shrink-0 cursor-pointer"
                          >
                            {t("trip.partnerRecs.bookVehicle")}
                          </Button>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              {showOptionalDining && (
                <div
                  className="space-y-2.5 pt-2 border-t border-border/50"
                  data-testid="bookings-optional-dining"
                >
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2 min-w-0">
                      <Utensils className="size-4 text-amber-600 dark:text-amber-400 shrink-0" />
                      <h4 className="text-xs font-bold uppercase tracking-wider text-foreground truncate">
                        {t("trip.partnerRecs.optionalDiningTitle")}
                      </h4>
                      <Badge
                        variant="outline"
                        className="rounded-full text-micro font-medium bg-muted text-muted-foreground border-border/70 shrink-0"
                      >
                        {t("trip.partnerRecs.optionalBadge")}
                      </Badge>
                    </div>
                    <Link
                      href="/services?category=restaurants"
                      className="text-xs font-semibold text-primary hover:underline shrink-0"
                    >
                      {t("trip.partnerRecs.browseRestaurants")}
                    </Link>
                  </div>
                  <p className="text-xs text-muted-foreground">
                    {t("trip.partnerRecs.optionalDiningSubtitle")}
                  </p>

                  <div className="space-y-2">
                    {partnerRestaurants.slice(0, 2).map((entry) => {
                      const { restaurant, featuredDishes } = entry;
                      const priceRange = formatRestaurantPriceRange(
                        entry.minDishPrice,
                        entry.maxDishPrice,
                        locale,
                      );

                      return (
                        <div
                          key={restaurant.id}
                          data-testid={`bookings-rec-restaurant-${restaurant.id}`}
                          className="flex items-center justify-between gap-3 rounded-2xl border border-border/75 bg-card p-3 shadow-2xs hover:border-border transition-colors"
                        >
                          <div className="flex items-center gap-3 min-w-0 flex-1">
                            <RestaurantDishPhotoStrip
                              dishes={featuredDishes}
                              restaurantName={restaurant.displayName}
                              size="sm"
                            />
                            <div className="min-w-0 flex-1 space-y-0.5">
                              <div className="flex items-center gap-1.5 min-w-0">
                                <p className="text-xs sm:text-sm font-semibold text-foreground truncate">
                                  {restaurant.displayName}
                                </p>
                                {restaurant.verifiedPartner && (
                                  <ShieldCheck className="size-3.5 text-emerald-600 shrink-0" />
                                )}
                              </div>
                              <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-micro text-muted-foreground">
                                {priceRange && (
                                  <span className="font-semibold text-foreground tabular-nums">
                                    {priceRange}
                                  </span>
                                )}
                                {(restaurant.cuisineTags ?? []).slice(0, 2).map((tag) => (
                                  <span
                                    key={tag}
                                    className="inline-flex items-center rounded-full border border-border/60 bg-muted/40 px-1.5 py-0 text-micro"
                                  >
                                    {tag}
                                  </span>
                                ))}
                              </div>
                            </div>
                          </div>

                          <Button
                            type="button"
                            size="sm"
                            variant="outline"
                            data-testid={`bookings-rec-restaurant-book-${restaurant.id}`}
                            onClick={() => {
                              trackEvent("trip_partner_booking_started", {
                                surface: "bookings_optional_dining",
                                vertical: "restaurant",
                              });
                              setBookingRestaurant(restaurant);
                            }}
                            className="h-8 rounded-full px-3 text-xs font-semibold shrink-0 cursor-pointer"
                          >
                            {t("trip.partnerRecs.bookTableAction")}
                          </Button>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>
          )}
        </div>
      )}

      {unassignedBookings.length > 0 && (
        <div
          className="rounded-2xl border border-border/70 bg-card/60 overflow-hidden"
          data-testid="trip-bookings-unassigned-section"
        >
          <button
            type="button"
            data-testid="bookings-unassigned-toggle"
            onClick={() =>
              setExpandedUnassignedTripKey((prev) =>
                prev === currentSuggestionsKey ? null : currentSuggestionsKey,
              )
            }
            className="flex w-full items-center justify-between gap-3 px-4 py-3 text-left hover:bg-muted/40 transition-colors cursor-pointer"
          >
            <div className="flex items-center gap-2.5 min-w-0">
              <Link2 className="size-4 text-muted-foreground shrink-0" />
              <div className="min-w-0">
                <p className="text-xs font-semibold text-foreground truncate">
                  {t("trip.panels.unassignedBookingsTitle", {
                    count: unassignedBookings.length,
                  })}
                </p>
                <p className="text-micro text-muted-foreground truncate">
                  {t("trip.panels.unassignedBookingsSubtitle")}
                </p>
              </div>
            </div>
            <div className="flex items-center gap-1.5 text-xs font-medium text-primary shrink-0">
              <span>
                {showUnassigned ? t("common.collapse") : t("common.expand")}
              </span>
              {showUnassigned ? (
                <ChevronUp className="size-4" />
              ) : (
                <ChevronDown className="size-4" />
              )}
            </div>
          </button>

          {showUnassigned && (
            <div className="border-t border-border/60 p-3 space-y-2">
              {unassignedBookings.map((booking) => {
                const meta = getVerticalMeta(booking.vertical);
                const Icon = meta.icon;
                const isMutating = mutatingBookingId === booking.id;
                const confirmationHint = getPartnerConfirmationHint(
                  booking.status,
                  booking.vertical,
                  t,
                );
                return (
                  <div
                    key={booking.id}
                    data-testid={`unassigned-booking-card-${booking.id}`}
                    className="rounded-xl border border-border/70 bg-background p-3 space-y-2"
                  >
                    <div className="flex items-center justify-between gap-2.5">
                      <Link
                        href={booking.href}
                        className="group flex items-center gap-2.5 min-w-0 flex-1"
                      >
                        <div
                          className={cn(
                            "flex size-9 shrink-0 items-center justify-center rounded-lg border",
                            meta.tone,
                          )}
                        >
                          <Icon className="size-4" />
                        </div>
                        <div className="min-w-0 space-y-0.5">
                          <div className="flex flex-wrap items-center gap-1.5 min-w-0">
                            <p className="text-xs font-semibold text-foreground truncate group-hover:text-primary transition-colors">
                              {booking.title}
                            </p>
                            <Badge
                              variant="outline"
                              className={cn(
                                "text-micro font-medium px-2 py-0 rounded-full shrink-0",
                                getStatusBadgeTone(booking.status),
                              )}
                            >
                              {getStatusBadgeLabel(booking.status, t)}
                            </Badge>
                          </div>
                          <p className="text-micro text-muted-foreground truncate">
                            {booking.dateLabel}
                            {booking.destination
                              ? ` · ${booking.destination}`
                              : ""}
                          </p>
                        </div>
                      </Link>

                      {onLinkBookingToTrip && (
                        <Button
                          type="button"
                          size="sm"
                          variant="outline"
                          disabled={isMutating}
                          data-testid={`link-booking-btn-${booking.id}`}
                          onClick={() => onLinkBookingToTrip(booking)}
                          className="h-8 rounded-full px-3 text-xs font-semibold gap-1 shrink-0 cursor-pointer"
                        >
                          {isMutating ? (
                            <Loader2 className="size-3 animate-spin" />
                          ) : (
                            <Link2 className="size-3" />
                          )}
                          <span>{t("trip.panels.linkToThisTrip")}</span>
                        </Button>
                      )}
                    </div>
                    {confirmationHint && (
                      <p
                        className={cn(
                          "inline-flex items-center gap-1.5 text-micro leading-snug",
                          confirmationHint.tone === "pending"
                            ? "text-amber-700 dark:text-amber-400"
                            : "text-emerald-700 dark:text-emerald-400",
                        )}
                      >
                        {confirmationHint.tone === "pending" ? (
                          <Clock className="size-3 shrink-0" />
                        ) : (
                          <CheckCircle2 className="size-3 shrink-0" />
                        )}
                        <span>{confirmationHint.text}</span>
                      </p>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </div>
      )}

      {otherBookingsCount > 0 && (
        <div className="flex items-center justify-between rounded-2xl border border-border/60 bg-muted/35 px-4 py-2.5 text-xs">
          <span className="text-muted-foreground">
            {t("trip.panels.otherBookingsNote", { count: otherBookingsCount })}
          </span>
          <Link
            href="/reservations"
            className="font-semibold text-primary hover:underline shrink-0"
          >
            {t("common.viewAll")}
          </Link>
        </div>
      )}

      {bookingHotel ? (
        <HotelReservationDialog
          key={bookingHotel.id}
          hotel={bookingHotel}
          open={true}
          onOpenChange={(nextOpen) => {
            if (!nextOpen) setBookingHotel(null);
          }}
          onSuccess={() => {
            trackEvent("trip_partner_booking_completed", {
              surface: "bookings_checklist",
              vertical: "hotel",
            });
          }}
          defaultCheckIn={trip?.startDate}
          defaultCheckOut={trip?.endDate}
          defaultGuests={Math.max(1, trip?.travelerCount || 2)}
          tripId={trip?.id}
        />
      ) : null}

      {bookingRental ? (
        <RentalReservationDialog
          key={bookingRental.item.id}
          rentalItem={bookingRental.item}
          ownerUserId={bookingRental.rental.ownerUserId}
          businessName={bookingRental.rental.displayName}
          open={true}
          onOpenChange={(nextOpen) => {
            if (!nextOpen) setBookingRental(null);
          }}
          onSuccess={() => {
            trackEvent("trip_partner_booking_completed", {
              surface: "bookings_checklist",
              vertical: "rental",
            });
          }}
          defaultPickupAt={trip?.startDate}
          defaultReturnAt={trip?.endDate}
          tripId={trip?.id}
        />
      ) : null}

      {bookingRestaurant ? (
        <RestaurantReservationDialog
          key={bookingRestaurant.id}
          businessId={bookingRestaurant.id}
          restaurantName={bookingRestaurant.displayName}
          ownerUserId={bookingRestaurant.ownerUserId}
          open={true}
          onOpenChange={(nextOpen) => {
            if (!nextOpen) setBookingRestaurant(null);
          }}
          defaultDate={trip?.startDate}
          defaultTime="19:00"
          defaultPartySize={Math.max(1, trip?.travelerCount || 2)}
          menu={bookingRestaurant.menu}
          cuisineTags={bookingRestaurant.cuisineTags}
          openingHours={bookingRestaurant.openingHours}
          tripId={trip?.id}
          onSuccess={() => {
            trackEvent("trip_partner_booking_completed", {
              surface: "bookings_optional_dining",
              vertical: "restaurant",
            });
          }}
        />
      ) : null}
    </div>
  );
}
