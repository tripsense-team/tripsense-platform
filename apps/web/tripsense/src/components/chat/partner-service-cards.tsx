"use client";

import * as React from "react";
import {
  BedDouble,
  Bike,
  Car,
  Check,
  Clock,
  Loader2,
  MapPin,
  Plus,
  ShieldCheck,
  Truck,
  Utensils,
} from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { toast } from "sonner";
import { trackEvent } from "@/lib/analytics";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { HotelReservationDialog } from "@/features/partner/components/hotel-reservation-dialog";
import { RentalReservationDialog } from "@/features/partner/components/rental-reservation-dialog";
import { RestaurantReservationDialog } from "@/features/partner/components/restaurant-reservation-dialog";
import type {
  PublicHotelListingDto,
  PublicRentalListingDto,
  PublicRestaurantListingDto,
  RentalItemDto,
  RestaurantMenuItemDto,
} from "@/features/partner/types";
import {
  createItineraryItem,
  getItinerary,
  isUuid,
  updateItineraryItem,
} from "@/features/trip-management/services/trip-management-api";
import {
  RestaurantDishPhotoStrip,
  classifyRentalFilter,
  formatRestaurantPriceRange,
  formatVndPrice,
} from "@/features/trip-management/components/partner-recommendations";
import type { TripPreferences } from "./modals/trip-preferences-types";

export interface ChatPartnerHotelCardItem {
  hotel: PublicHotelListingDto;
  photoUrl?: string | null;
  estimatedTripTotal?: number | null;
}

export interface ChatPartnerRentalCardItem {
  rental: PublicRentalListingDto;
  featuredItem: RentalItemDto;
  estimatedTripTotal?: number | null;
}

export interface ChatPartnerRestaurantCardItem {
  restaurant: PublicRestaurantListingDto;
  featuredDishes?: RestaurantMenuItemDto[];
  minDishPrice?: number | null;
  maxDishPrice?: number | null;
}

export interface PartnerServiceCardsData {
  destination: string;
  kind?: "HOTEL" | "RENTAL" | "RESTAURANT" | "BOTH" | "ALL";
  nightsCount?: number;
  rentalDaysCount?: number;
  hotels?: ChatPartnerHotelCardItem[];
  rentals?: ChatPartnerRentalCardItem[];
  restaurants?: ChatPartnerRestaurantCardItem[];
}

export interface PartnerServiceCardsProps {
  data: PartnerServiceCardsData;
  activeTrip?: { id: string; name: string } | null;
  tripPreferences?: TripPreferences;
}

export function PartnerServiceCards({
  data,
  activeTrip,
  tripPreferences,
}: PartnerServiceCardsProps) {
  const { locale, t } = useTranslation();
  const hotels = data.hotels ?? [];
  const rentals = data.rentals ?? [];
  const restaurants = data.restaurants ?? [];
  const nightsCount = Math.max(1, data.nightsCount ?? 1);
  const rentalDaysCount = Math.max(1, data.rentalDaysCount ?? 1);

  const [bookingHotel, setBookingHotel] =
    React.useState<PublicHotelListingDto | null>(null);
  const [bookingRental, setBookingRental] = React.useState<{
    rental: PublicRentalListingDto;
    item: RentalItemDto;
  } | null>(null);
  const [bookingRestaurant, setBookingRestaurant] =
    React.useState<PublicRestaurantListingDto | null>(null);
  const [addingHotelId, setAddingHotelId] = React.useState<string | null>(null);
  const [addedHotelIds, setAddedHotelIds] = React.useState<Record<string, boolean>>(
    {},
  );
  const [addingRestaurantId, setAddingRestaurantId] = React.useState<
    string | null
  >(null);
  const [addedRestaurantIds, setAddedRestaurantIds] = React.useState<
    Record<string, boolean>
  >({});

  const trackedRef = React.useRef(false);
  React.useEffect(() => {
    const total = hotels.length + rentals.length + restaurants.length;
    if (total > 0 && !trackedRef.current) {
      trackedRef.current = true;
      const presentCount =
        (hotels.length > 0 ? 1 : 0) +
        (rentals.length > 0 ? 1 : 0) +
        (restaurants.length > 0 ? 1 : 0);
      const vertical =
        presentCount >= 3
          ? "all"
          : hotels.length > 0 && rentals.length > 0
            ? "both"
            : presentCount >= 2
              ? "all"
              : hotels.length > 0
                ? "hotel"
                : restaurants.length > 0
                  ? "restaurant"
                  : "rental";
      trackEvent("trip_partner_rec_viewed", {
        surface: "ai_chat",
        vertical,
        match_count: total,
      });
    }
  }, [hotels.length, rentals.length, restaurants.length]);

  if (hotels.length === 0 && rentals.length === 0 && restaurants.length === 0) {
    return null;
  }

  const defaultCheckIn = tripPreferences?.when?.startDate;
  const defaultCheckOut = tripPreferences?.when?.endDate;
  const defaultGuests = tripPreferences?.who
    ? Math.max(
        1,
        tripPreferences.who.adults +
          tripPreferences.who.children +
          tripPreferences.who.infants,
      )
    : 2;

  const handleSelectStayForTrip = async (hotel: PublicHotelListingDto) => {
    if (!activeTrip?.id || addingHotelId) return;
    setAddingHotelId(hotel.id);
    try {
      const itinerary = await getItinerary(activeTrip.id);
      const dayOne = itinerary?.days?.[0];
      if (!dayOne) {
        toast.info(t("trip.askAiIdeasHint"));
        return;
      }

      const existingStay = (dayOne.items ?? []).find(
        (it) => it.type === "HOTEL",
      );
      const placeId =
        hotel.placeId && isUuid(hotel.placeId) ? hotel.placeId : null;

      if (existingStay) {
        await updateItineraryItem(activeTrip.id, existingStay.id, {
          placeId,
          placeRef: hotel.placeId || hotel.id,
          type: "HOTEL",
          title: hotel.displayName,
          notes: hotel.address || undefined,
          version: existingStay.version,
          expectedTripRevision: itinerary.revision,
        });
        trackEvent("trip_partner_stay_swapped", {
          surface: "ai_chat",
          action: "swap",
        });
        toast.success(
          t("trip.partnerRecs.staySwappedSuccess", { name: hotel.displayName }),
        );
      } else {
        await createItineraryItem(activeTrip.id, dayOne.id, {
          placeId,
          placeRef: hotel.placeId || hotel.id,
          type: "HOTEL",
          title: hotel.displayName,
          startTime: "14:00",
          endTime: "15:00",
          durationMinutes: 60,
          notes: hotel.address || undefined,
          expectedTripRevision: itinerary.revision,
        });
        trackEvent("trip_partner_stay_swapped", {
          surface: "ai_chat",
          action: "add_day1",
        });
        toast.success(
          t("trip.partnerRecs.stayAddedSuccess", {
            name: hotel.displayName,
            day: dayOne.dayNumber,
          }),
        );
      }

      setAddedHotelIds((prev) => ({ ...prev, [hotel.id]: true }));
      if (typeof window !== "undefined") {
        window.dispatchEvent(
          new CustomEvent("tripsense:itinerary-updated", {
            detail: { tripId: activeTrip.id, source: "ai-chat-partner-card" },
          }),
        );
      }
    } catch (err) {
      toast.error(getSafeErrorMessage(err));
    } finally {
      setAddingHotelId(null);
    }
  };

  const handleAddRestaurantToTrip = async (
    restaurant: PublicRestaurantListingDto,
  ) => {
    if (!activeTrip?.id || addingRestaurantId) return;
    setAddingRestaurantId(restaurant.id);
    try {
      const itinerary = await getItinerary(activeTrip.id);
      const dayOne = itinerary?.days?.[0];
      if (!dayOne) {
        toast.info(t("trip.askAiIdeasHint"));
        return;
      }

      const placeId =
        restaurant.placeId && isUuid(restaurant.placeId)
          ? restaurant.placeId
          : null;

      await createItineraryItem(activeTrip.id, dayOne.id, {
        placeId,
        placeRef: restaurant.placeId || restaurant.id,
        type: "MEAL",
        title: restaurant.displayName,
        startTime: "19:00",
        endTime: "20:30",
        durationMinutes: 90,
        notes: restaurant.address || undefined,
        expectedTripRevision: itinerary.revision,
      });

      trackEvent("trip_partner_stay_swapped", {
        surface: "ai_chat",
        action: "add_restaurant",
      });
      toast.success(
        t("trip.partnerRecs.restaurantAddedSuccess", {
          name: restaurant.displayName,
          day: dayOne.dayNumber,
        }),
      );
      setAddedRestaurantIds((prev) => ({ ...prev, [restaurant.id]: true }));
      if (typeof window !== "undefined") {
        window.dispatchEvent(
          new CustomEvent("tripsense:itinerary-updated", {
            detail: { tripId: activeTrip.id, source: "ai-chat-partner-card" },
          }),
        );
      }
    } catch (err) {
      toast.error(getSafeErrorMessage(err));
    } finally {
      setAddingRestaurantId(null);
    }
  };

  return (
    <div
      className="w-full space-y-4 my-2"
      data-testid="chat-partner-service-cards"
    >
      {/* Partner Hotels Carousel */}
      {hotels.length > 0 && (
        <div className="space-y-2">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-1.5">
              <BedDouble className="size-4 text-primary" />
              <h4 className="text-xs sm:text-sm font-bold text-foreground">
                {t("trip.partnerRecs.chatHotelsTitle", {
                  destination: data.destination,
                })}
              </h4>
            </div>
            <Badge
              variant="outline"
              className="rounded-full text-micro font-medium border-emerald-500/25 bg-emerald-500/10 text-emerald-700 dark:text-emerald-400"
            >
              {t("trip.partnerRecs.directBookingBadge")}
            </Badge>
          </div>

          <div className="flex gap-3 overflow-x-auto pb-2 snap-x snap-mandatory scrollbar-thin">
            {hotels.map(({ hotel, photoUrl, estimatedTripTotal }) => {
              const isAdded = Boolean(addedHotelIds[hotel.id]);
              const isAdding = addingHotelId === hotel.id;

              return (
                <article
                  key={hotel.id}
                  data-testid={`chat-partner-hotel-${hotel.id}`}
                  className="w-[260px] sm:w-[276px] shrink-0 snap-start rounded-2xl border border-border/75 bg-card overflow-hidden shadow-2xs flex flex-col justify-between"
                >
                  <div>
                    <div className="relative aspect-[16/10] w-full bg-muted overflow-hidden flex items-center justify-center">
                      {photoUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          src={photoUrl}
                          alt={hotel.displayName}
                          loading="lazy"
                          className="h-full w-full object-cover"
                        />
                      ) : (
                        <BedDouble className="size-8 text-muted-foreground/50" />
                      )}
                      {hotel.verifiedPartner && (
                        <span className="absolute top-2.5 left-2.5 inline-flex items-center gap-1 rounded-full bg-background/90 backdrop-blur-sm px-2.5 py-0.5 text-micro font-semibold text-emerald-700 dark:text-emerald-400 border border-emerald-500/25 shadow-2xs">
                          <ShieldCheck className="size-3" />
                          {t("trip.partnerRecs.verifiedPartner")}
                        </span>
                      )}
                    </div>

                    <div className="p-3.5 space-y-1.5">
                      <h5 className="text-sm font-bold text-foreground line-clamp-1">
                        {hotel.displayName}
                      </h5>
                      {hotel.address && (
                        <p className="flex items-center gap-1 text-xs text-muted-foreground line-clamp-1">
                          <MapPin className="size-3 shrink-0" />
                          <span className="truncate">{hotel.address}</span>
                        </p>
                      )}
                      {hotel.checkInTime && (
                        <p className="flex items-center gap-1 text-micro text-muted-foreground">
                          <Clock className="size-3 shrink-0" />
                          <span>
                            {hotel.checkInTime} – {hotel.checkOutTime || "12:00"}
                          </span>
                        </p>
                      )}
                    </div>
                  </div>

                  <div className="px-3.5 pb-3.5 pt-2.5 border-t border-border/50 space-y-2.5">
                    {hotel.minPricePerNight ? (
                      <div>
                        <p className="text-sm font-bold text-foreground tabular-nums">
                          {t("trip.partnerRecs.priceFromPerNight", {
                            price: formatVndPrice(hotel.minPricePerNight, locale),
                          })}
                        </p>
                        {nightsCount > 1 && estimatedTripTotal ? (
                          <p className="text-micro text-muted-foreground tabular-nums">
                            {t("trip.partnerRecs.estimatedNightsTotal", {
                              nights: nightsCount,
                              total: formatVndPrice(estimatedTripTotal, locale),
                            })}
                          </p>
                        ) : null}
                      </div>
                    ) : null}

                    <div className="flex items-center gap-2">
                      {activeTrip && (
                        <Button
                          type="button"
                          variant="outline"
                          size="sm"
                          disabled={Boolean(addingHotelId) || isAdded}
                          data-testid={`chat-partner-hotel-select-${hotel.id}`}
                          onClick={() => void handleSelectStayForTrip(hotel)}
                          className="flex-1 h-8 rounded-full px-2.5 text-xs font-semibold gap-1 cursor-pointer"
                        >
                          {isAdding ? (
                            <Loader2 className="size-3.5 animate-spin" />
                          ) : isAdded ? (
                            <Check className="size-3.5 text-emerald-600" />
                          ) : (
                            <Plus className="size-3.5" />
                          )}
                          <span className="truncate">
                            {isAdded
                              ? t("trip.partnerRecs.addedToTrip")
                              : t("trip.partnerRecs.useAsStay")}
                          </span>
                        </Button>
                      )}

                      <Button
                        type="button"
                        size="sm"
                        data-testid={`chat-partner-hotel-book-${hotel.id}`}
                        onClick={() => {
                          trackEvent("trip_partner_booking_started", {
                            surface: "ai_chat",
                            vertical: "hotel",
                          });
                          setBookingHotel(hotel);
                        }}
                        className={cn(
                          "h-8 rounded-full px-3.5 text-xs font-semibold cursor-pointer",
                          !activeTrip && "w-full",
                        )}
                      >
                        {t("trip.bookAction")}
                      </Button>
                    </div>
                  </div>
                </article>
              );
            })}
          </div>
        </div>
      )}

      {/* Partner Rentals Carousel */}
      {rentals.length > 0 && (
        <div className="space-y-2">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-1.5">
              <Car className="size-4 text-emerald-600 dark:text-emerald-400" />
              <h4 className="text-xs sm:text-sm font-bold text-foreground">
                {t("trip.partnerRecs.chatRentalsTitle", {
                  destination: data.destination,
                })}
              </h4>
            </div>
            <Badge
              variant="outline"
              className="rounded-full text-micro font-medium border-emerald-500/25 bg-emerald-500/10 text-emerald-700 dark:text-emerald-400"
            >
              {t("trip.partnerRecs.directBookingBadge")}
            </Badge>
          </div>

          <div className="flex gap-3 overflow-x-auto pb-2 snap-x snap-mandatory scrollbar-thin">
            {rentals.map(({ rental, featuredItem, estimatedTripTotal }) => {
              const thumb =
                featuredItem.thumbnailUrl || featuredItem.images?.[0];
              const isMotorbike =
                classifyRentalFilter(featuredItem.category) === "MOTORBIKE";

              return (
                <article
                  key={featuredItem.id}
                  data-testid={`chat-partner-rental-${featuredItem.id}`}
                  className="w-[248px] sm:w-[264px] shrink-0 snap-start rounded-2xl border border-border/75 bg-card overflow-hidden shadow-2xs flex flex-col justify-between"
                >
                  <div>
                    <div className="relative aspect-[16/10] w-full bg-muted overflow-hidden flex items-center justify-center">
                      {thumb ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          src={thumb}
                          alt={featuredItem.name}
                          loading="lazy"
                          className="h-full w-full object-cover"
                        />
                      ) : isMotorbike ? (
                        <Bike className="size-8 text-muted-foreground/50" />
                      ) : (
                        <Car className="size-8 text-muted-foreground/50" />
                      )}
                      {featuredItem.deliveryAvailable && (
                        <span className="absolute top-2.5 left-2.5 inline-flex items-center gap-1 rounded-full bg-background/90 backdrop-blur-sm px-2.5 py-0.5 text-micro font-semibold text-emerald-700 dark:text-emerald-400 border border-emerald-500/25 shadow-2xs">
                          <Truck className="size-3" />
                          {t("trip.partnerRecs.deliveryAvailable")}
                        </span>
                      )}
                    </div>

                    <div className="p-3.5 space-y-1">
                      <h5 className="text-sm font-bold text-foreground line-clamp-1">
                        {featuredItem.name}
                      </h5>
                      <p className="text-xs text-muted-foreground line-clamp-1">
                        {rental.displayName}
                      </p>
                      {rental.address && (
                        <p className="flex items-center gap-1 text-micro text-muted-foreground line-clamp-1">
                          <MapPin className="size-3 shrink-0" />
                          <span className="truncate">{rental.address}</span>
                        </p>
                      )}
                    </div>
                  </div>

                  <div className="px-3.5 pb-3.5 pt-2.5 border-t border-border/50 space-y-2.5">
                    <div>
                      <p className="text-sm font-bold text-foreground tabular-nums">
                        {t("trip.partnerRecs.pricePerDay", {
                          price: formatVndPrice(featuredItem.pricePerDay, locale),
                        })}
                      </p>
                      {rentalDaysCount > 1 && estimatedTripTotal ? (
                        <p className="text-micro text-muted-foreground tabular-nums">
                          {t("trip.partnerRecs.estimatedDaysTotal", {
                            days: rentalDaysCount,
                            total: formatVndPrice(estimatedTripTotal, locale),
                          })}
                        </p>
                      ) : null}
                    </div>

                    <Button
                      type="button"
                      size="sm"
                      data-testid={`chat-partner-rental-book-${featuredItem.id}`}
                      onClick={() => {
                        trackEvent("trip_partner_booking_started", {
                          surface: "ai_chat",
                          vertical: "rental",
                        });
                        setBookingRental({ rental, item: featuredItem });
                      }}
                      className="w-full h-8 rounded-full px-3.5 text-xs font-semibold cursor-pointer"
                    >
                      {t("trip.partnerRecs.bookVehicle")}
                    </Button>
                  </div>
                </article>
              );
            })}
          </div>
        </div>
      )}

      {/* Partner Restaurants Carousel */}
      {restaurants.length > 0 && (
        <div className="space-y-2">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-1.5">
              <Utensils className="size-4 text-amber-600 dark:text-amber-400" />
              <h4 className="text-xs sm:text-sm font-bold text-foreground">
                {t("trip.partnerRecs.chatRestaurantsTitle", {
                  destination: data.destination,
                })}
              </h4>
            </div>
            <Badge
              variant="outline"
              className="rounded-full text-micro font-medium border-emerald-500/25 bg-emerald-500/10 text-emerald-700 dark:text-emerald-400"
            >
              {t("trip.partnerRecs.directTableBookingBadge")}
            </Badge>
          </div>

          <div className="flex gap-3 overflow-x-auto pb-2 snap-x snap-mandatory scrollbar-thin">
            {restaurants.map(
              ({ restaurant, featuredDishes, minDishPrice, maxDishPrice }) => {
                const isAdded = Boolean(addedRestaurantIds[restaurant.id]);
                const isAdding = addingRestaurantId === restaurant.id;
                const priceRange = formatRestaurantPriceRange(
                  minDishPrice,
                  maxDishPrice,
                  locale,
                );
                const dishes =
                  featuredDishes && featuredDishes.length > 0
                    ? featuredDishes
                    : restaurant.menu ?? [];
                const dishPreview = dishes
                  .slice(0, 3)
                  .map((d) => d.name)
                  .filter(Boolean)
                  .join(" · ");

                return (
                  <article
                    key={restaurant.id}
                    data-testid={`chat-partner-restaurant-${restaurant.id}`}
                    className="w-[272px] sm:w-[292px] shrink-0 snap-start rounded-2xl border border-border/75 bg-card overflow-hidden shadow-2xs flex flex-col justify-between"
                  >
                    <div>
                      <div className="relative p-2.5 pb-0">
                        <RestaurantDishPhotoStrip
                          dishes={dishes}
                          restaurantName={restaurant.displayName}
                          size="md"
                        />
                        {restaurant.verifiedPartner && (
                          <span className="absolute top-4 left-4 inline-flex items-center gap-1 rounded-full bg-background/90 backdrop-blur-sm px-2.5 py-0.5 text-micro font-semibold text-emerald-700 dark:text-emerald-400 border border-emerald-500/25 shadow-2xs">
                            <ShieldCheck className="size-3" />
                            {t("trip.partnerRecs.verifiedPartner")}
                          </span>
                        )}
                      </div>

                      <div className="p-3.5 space-y-1.5">
                        <h5 className="text-sm font-bold text-foreground line-clamp-1">
                          {restaurant.displayName}
                        </h5>
                        {restaurant.address && (
                          <p className="flex items-center gap-1 text-xs text-muted-foreground line-clamp-1">
                            <MapPin className="size-3 shrink-0" />
                            <span className="truncate">{restaurant.address}</span>
                          </p>
                        )}
                        <div className="flex flex-wrap items-center gap-1.5">
                          {(restaurant.cuisineTags ?? []).slice(0, 2).map((tag) => (
                            <span
                              key={tag}
                              className="inline-flex items-center rounded-full border border-border/60 bg-muted/40 px-2 py-0.5 text-micro font-medium text-foreground/80"
                            >
                              {tag}
                            </span>
                          ))}
                          {restaurant.openingHours && (
                            <span className="inline-flex items-center gap-1 text-micro text-muted-foreground">
                              <Clock className="size-3 shrink-0" />
                              {restaurant.openingHours}
                            </span>
                          )}
                        </div>
                        {dishPreview && (
                          <p className="text-micro text-muted-foreground line-clamp-1">
                            {dishPreview}
                          </p>
                        )}
                      </div>
                    </div>

                    <div className="px-3.5 pb-3.5 pt-2.5 border-t border-border/50 space-y-2.5">
                      {priceRange ? (
                        <p className="text-xs sm:text-sm font-bold text-foreground tabular-nums">
                          {t("trip.partnerRecs.dishPriceRange", {
                            range: priceRange,
                          })}
                        </p>
                      ) : null}

                      <div className="flex items-center gap-2">
                        {activeTrip && (
                          <Button
                            type="button"
                            variant="outline"
                            size="sm"
                            disabled={Boolean(addingRestaurantId) || isAdded}
                            data-testid={`chat-partner-restaurant-add-${restaurant.id}`}
                            onClick={() =>
                              void handleAddRestaurantToTrip(restaurant)
                            }
                            className="h-8 rounded-full px-2.5 text-xs font-semibold gap-1 cursor-pointer shrink-0"
                          >
                            {isAdding ? (
                              <Loader2 className="size-3.5 animate-spin" />
                            ) : isAdded ? (
                              <Check className="size-3.5 text-emerald-600" />
                            ) : (
                              <Plus className="size-3.5" />
                            )}
                            <span className="truncate">
                              {isAdded
                                ? t("trip.partnerRecs.addedToTrip")
                                : t("trip.partnerRecs.addToItinerary")}
                            </span>
                          </Button>
                        )}

                        <Button
                          type="button"
                          size="sm"
                          data-testid={`chat-partner-restaurant-book-${restaurant.id}`}
                          onClick={() => {
                            trackEvent("trip_partner_booking_started", {
                              surface: "ai_chat",
                              vertical: "restaurant",
                            });
                            setBookingRestaurant(restaurant);
                          }}
                          className={cn(
                            "h-8 rounded-full px-3 text-xs font-semibold cursor-pointer flex-1",
                            !activeTrip && "w-full",
                          )}
                        >
                          {t("trip.partnerRecs.viewMenuAndBookTable")}
                        </Button>
                      </div>
                    </div>
                  </article>
                );
              },
            )}
          </div>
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
              surface: "ai_chat",
              vertical: "hotel",
            });
          }}
          defaultCheckIn={defaultCheckIn}
          defaultCheckOut={defaultCheckOut}
          defaultGuests={defaultGuests}
          tripId={activeTrip?.id}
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
              surface: "ai_chat",
              vertical: "rental",
            });
          }}
          defaultPickupAt={defaultCheckIn}
          defaultReturnAt={defaultCheckOut}
          tripId={activeTrip?.id}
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
          defaultDate={defaultCheckIn}
          defaultTime="19:00"
          defaultPartySize={defaultGuests}
          menu={bookingRestaurant.menu}
          cuisineTags={bookingRestaurant.cuisineTags}
          openingHours={bookingRestaurant.openingHours}
          tripId={activeTrip?.id}
          onSuccess={() => {
            trackEvent("trip_partner_booking_completed", {
              surface: "ai_chat",
              vertical: "restaurant",
            });
          }}
        />
      ) : null}
    </div>
  );
}

function cn(...classes: Array<string | false | null | undefined>): string {
  return classes.filter(Boolean).join(" ");
}
