"use client";

import * as React from "react";
import {
  Bookmark,
  Check,
  Compass,
  Loader2,
  MapPin,
  Plus,
  Search,
  Star,
  X,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { addPlaceToTrip, listSavedPlaces } from "@/features/place-actions/services/place-actions-api";
import { searchPlaces } from "@/features/places/services/places-api";
import type { Place } from "@/features/places/types";
import { getPlacePhotoUrl } from "@/features/places/utils/place-photo";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { toast } from "sonner";
import { dispatchTripIdeasUpdated } from "../hooks/use-trip-ideas";
import type { TripResponse } from "../types";
import { titleCaseDestination } from "../utils/format";

export interface AddIdeaPlaceDialogProps {
  open: boolean;
  trip: TripResponse | null;
  existingIdeaRefs: string[];
  onOpenChange: (open: boolean) => void;
  onIdeaAdded?: (place: Place) => void;
}

type SearchCategory = "ALL" | "THINGS_TO_DO" | "RESTAURANTS" | "STAYS";

export function AddIdeaPlaceDialog({
  open,
  trip,
  existingIdeaRefs,
  onOpenChange,
  onIdeaAdded,
}: AddIdeaPlaceDialogProps) {
  const { locale, t } = useTranslation();
  const [tab, setTab] = React.useState<"search" | "saved">("search");
  const [category, setCategory] = React.useState<SearchCategory>("ALL");
  const [searchQuery, setSearchQuery] = React.useState("");
  const [places, setPlaces] = React.useState<Place[]>([]);
  const [savedPlaces, setSavedPlaces] = React.useState<Place[]>([]);
  const [loading, setLoading] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const [addingId, setAddingId] = React.useState<string | null>(null);
  const [sessionAddedIds, setSessionAddedIds] = React.useState<string[]>([]);
  const searchInputRef = React.useRef<HTMLInputElement>(null);

  const handleDialogOpenChange = React.useCallback(
    (nextOpen: boolean) => {
      if (!nextOpen) {
        setError(null);
        setSessionAddedIds([]);
      }
      onOpenChange(nextOpen);
    },
    [onOpenChange],
  );

  const knownIdeaRefSet = React.useMemo(() => {
    const set = new Set(existingIdeaRefs);
    for (const id of sessionAddedIds) {
      set.add(id);
    }
    return set;
  }, [existingIdeaRefs, sessionAddedIds]);

  const categoryOptions: Array<{ id: SearchCategory; label: string }> =
    React.useMemo(
      () => [
        { id: "ALL", label: t("trip.ideasDialog.catAll") },
        { id: "THINGS_TO_DO", label: t("trip.ideasDialog.catAttractions") },
        { id: "RESTAURANTS", label: t("trip.ideasDialog.catRestaurants") },
        { id: "STAYS", label: t("trip.ideasDialog.catStays") },
      ],
      [t],
    );

  const buildQuery = React.useCallback(
    (rawQuery: string, activeCat: SearchCategory) => {
      const trimmed = rawQuery.trim();
      const dest = trip?.destinationName?.trim() || "";
      if (trimmed) {
        return dest && !trimmed.toLowerCase().includes(dest.toLowerCase())
          ? `${trimmed} ${dest}`
          : trimmed;
      }
      switch (activeCat) {
        case "RESTAURANTS":
          return `${locale === "vi" ? "nhà hàng quán ăn" : "restaurants food"} ${dest}`.trim();
        case "STAYS":
          return `${locale === "vi" ? "khách sạn" : "hotels"} ${dest}`.trim();
        case "THINGS_TO_DO":
          return `${locale === "vi" ? "điểm tham quan" : "attractions things to do"} ${dest}`.trim();
        default:
          return `${dest || "Việt Nam"} ${locale === "vi" ? "điểm nổi bật" : "top places"}`.trim();
      }
    },
    [trip?.destinationName, locale],
  );

  React.useEffect(() => {
    if (!open) return;

    let active = true;
    const controller = new AbortController();

    if (tab === "saved") {
      const savedTimer = window.setTimeout(() => {
        setLoading(true);
        setError(null);
        listSavedPlaces({ size: 30 })
          .then((page) => {
            if (!active) return;
            const items = (page.content ?? [])
              .map((entry) => entry.place)
              .filter((p): p is Place => Boolean(p));
            setSavedPlaces(items);
          })
          .catch((err) => {
            if (!active) return;
            setSavedPlaces([]);
            setError(getSafeErrorMessage(err));
          })
          .finally(() => {
            if (active) setLoading(false);
          });
      }, 0);

      return () => {
        active = false;
        controller.abort();
        window.clearTimeout(savedTimer);
      };
    }

    const timer = window.setTimeout(
      () => {
        setLoading(true);
        setError(null);
        searchPlaces({
          q: buildQuery(searchQuery, category),
          limit: 12,
          signal: controller.signal,
        })
          .then((res) => {
            if (!active) return;
            setPlaces(res.data ?? []);
          })
          .catch((err) => {
            if (!active || controller.signal.aborted) return;
            setPlaces([]);
            setError(getSafeErrorMessage(err));
          })
          .finally(() => {
            if (active && !controller.signal.aborted) {
              setLoading(false);
            }
          });
      },
      searchQuery.trim() ? 300 : 0,
    );

    return () => {
      active = false;
      controller.abort();
      window.clearTimeout(timer);
    };
  }, [open, tab, category, searchQuery, buildQuery]);

  async function handleAddPlace(place: Place) {
    if (!trip || addingId || knownIdeaRefSet.has(place.id)) return;
    setAddingId(place.id);
    setError(null);
    try {
      await addPlaceToTrip(trip.id, place.id);
      setSessionAddedIds((prev) => [...prev, place.id]);
      dispatchTripIdeasUpdated(trip.id, place.id);
      onIdeaAdded?.(place);
      toast.success(
        t("trip.ideasDialog.addedToast", { name: place.name }),
      );
    } catch (err) {
      const msg = getSafeErrorMessage(err);
      setError(msg);
      toast.error(msg);
    } finally {
      setAddingId(null);
    }
  }

  const filteredSavedPlaces = React.useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return savedPlaces;
    return savedPlaces.filter(
      (p) =>
        p.name.toLowerCase().includes(q) ||
        (p.address || "").toLowerCase().includes(q),
    );
  }, [savedPlaces, searchQuery]);

  const displayList = tab === "saved" ? filteredSavedPlaces : places;
  const destinationLabel = trip?.destinationName
    ? titleCaseDestination(trip.destinationName)
    : "";

  return (
    <Dialog open={open} onOpenChange={handleDialogOpenChange}>
      <DialogContent className="max-h-[88vh] max-w-3xl overflow-hidden rounded-3xl border-border bg-popover p-0 text-popover-foreground shadow-xl [&>button]:hidden">
        <DialogHeader className="flex flex-row items-center justify-between border-b border-border/70 px-6 py-4 space-y-0">
          <div className="min-w-0">
            <DialogTitle className="text-lg font-bold text-foreground">
              {t("trip.ideasDialog.title")}
            </DialogTitle>
            <DialogDescription className="mt-0.5 text-xs text-muted-foreground truncate">
              {destinationLabel
                ? t("trip.ideasDialog.subtitleWithDest", {
                    destination: destinationLabel,
                  })
                : t("trip.ideasDialog.subtitle")}
            </DialogDescription>
          </div>
          <Button
            type="button"
            variant="ghost"
            size="icon"
            className="size-9 rounded-full text-muted-foreground hover:text-foreground shrink-0"
            onClick={() => handleDialogOpenChange(false)}
            aria-label={t("common.close")}
          >
            <X className="size-5" />
          </Button>
        </DialogHeader>

        <div className="flex max-h-[calc(88vh-4.5rem)] flex-col overflow-hidden">
          {/* Tabs + Search Controls */}
          <div className="space-y-3 border-b border-border/50 px-6 py-4 shrink-0">
            <div className="flex items-center justify-between gap-3">
              <div className="inline-flex rounded-full bg-muted p-0.5 text-xs">
                <button
                  type="button"
                  data-testid="add-idea-tab-search"
                  onClick={() => setTab("search")}
                  className={cn(
                    "inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 font-semibold transition-colors cursor-pointer",
                    tab === "search"
                      ? "bg-card text-foreground shadow-2xs"
                      : "text-muted-foreground hover:text-foreground",
                  )}
                >
                  <Compass className="size-3.5" />
                  <span>{t("trip.ideasDialog.tabSearch")}</span>
                </button>
                <button
                  type="button"
                  data-testid="add-idea-tab-saved"
                  onClick={() => setTab("saved")}
                  className={cn(
                    "inline-flex items-center gap-1.5 rounded-full px-3.5 py-1.5 font-semibold transition-colors cursor-pointer",
                    tab === "saved"
                      ? "bg-card text-foreground shadow-2xs"
                      : "text-muted-foreground hover:text-foreground",
                  )}
                >
                  <Bookmark className="size-3.5" />
                  <span>{t("trip.ideasDialog.tabSaved")}</span>
                </button>
              </div>
            </div>

            <div
              onClick={() => searchInputRef.current?.focus()}
              className="flex h-11 items-center gap-2.5 rounded-full border border-border/80 bg-background px-4 focus-within:border-foreground/40 transition-colors cursor-text"
            >
              <Search className="size-4 text-muted-foreground shrink-0" />
              <input
                ref={searchInputRef}
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder={
                  destinationLabel
                    ? t("trip.ideasDialog.searchPlaceholderDest", {
                        destination: destinationLabel,
                      })
                    : t("trip.ideasDialog.searchPlaceholder")
                }
                className="w-full bg-transparent text-sm text-foreground placeholder:text-muted-foreground focus:outline-none"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    setSearchQuery("");
                    searchInputRef.current?.focus();
                  }}
                  aria-label={t("common.clearSearch")}
                  className="rounded-full p-1 text-muted-foreground hover:bg-muted hover:text-foreground cursor-pointer"
                >
                  <X className="size-3.5" />
                </button>
              )}
            </div>

            {tab === "search" && (
              <div className="flex flex-wrap gap-1.5">
                {categoryOptions.map((cat) => (
                  <button
                    key={cat.id}
                    type="button"
                    onClick={() => {
                      setCategory(cat.id);
                      setSearchQuery("");
                    }}
                    className={cn(
                      "rounded-full border px-3 py-1 text-xs font-semibold transition-colors cursor-pointer",
                      category === cat.id
                        ? "border-foreground bg-foreground text-background"
                        : "border-border/70 bg-card text-muted-foreground hover:text-foreground",
                    )}
                  >
                    {cat.label}
                  </button>
                ))}
              </div>
            )}

            {error && (
              <div className="rounded-2xl border border-destructive/30 bg-destructive/10 px-3.5 py-2 text-xs font-medium text-destructive">
                {error}
              </div>
            )}
          </div>

          {/* Results List */}
          <div className="flex-1 overflow-y-auto px-6 py-4">
            {loading ? (
              <div className="flex items-center justify-center gap-2 py-16 text-xs text-muted-foreground">
                <Loader2 className="size-4 animate-spin text-primary" />
                <span>{t("common.loading")}</span>
              </div>
            ) : displayList.length === 0 ? (
              <div className="rounded-2xl border border-dashed border-border/80 bg-muted/20 p-10 text-center space-y-2">
                <MapPin className="mx-auto size-7 text-muted-foreground/60" />
                <p className="text-sm font-semibold text-foreground">
                  {tab === "saved"
                    ? t("trip.ideasDialog.emptySaved")
                    : t("trip.ideasDialog.emptySearch")}
                </p>
                <p className="text-xs text-muted-foreground">
                  {t("trip.ideasDialog.emptyHint")}
                </p>
              </div>
            ) : (
              <div className="grid gap-3 sm:grid-cols-2">
                {displayList.map((place) => {
                  const photoUrl = getPlacePhotoUrl(place);
                  const isAdded = knownIdeaRefSet.has(place.id);
                  const isAdding = addingId === place.id;

                  return (
                    <div
                      key={place.id}
                      data-testid={`add-idea-place-card-${place.id}`}
                      className="flex items-center gap-3 rounded-2xl border border-border/75 bg-card p-3 shadow-2xs hover:border-border transition-colors"
                    >
                      <div className="size-16 rounded-xl overflow-hidden bg-muted border border-border/50 shrink-0 flex items-center justify-center">
                        {photoUrl ? (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img
                            src={photoUrl}
                            alt={place.name}
                            loading="lazy"
                            className="size-full object-cover"
                          />
                        ) : (
                          <MapPin className="size-5 text-muted-foreground/60" />
                        )}
                      </div>

                      <div className="min-w-0 flex-1 space-y-1">
                        <div className="flex items-center gap-1.5 min-w-0">
                          <p
                            className="text-sm font-semibold text-foreground truncate"
                            title={place.name}
                          >
                            {place.name}
                          </p>
                          {place.rating ? (
                            <span className="inline-flex items-center gap-0.5 text-xs font-semibold text-foreground shrink-0">
                              <Star className="size-3 fill-amber-400 text-amber-400" />
                              {place.rating.toFixed(1)}
                            </span>
                          ) : null}
                        </div>
                        {place.address && (
                          <p className="text-xs text-muted-foreground truncate">
                            {place.address}
                          </p>
                        )}
                        {place.categories?.[0] && (
                          <span className="inline-block rounded-full bg-muted px-2 py-0.5 text-xs font-medium text-muted-foreground truncate max-w-full">
                            {place.categories[0]}
                          </span>
                        )}
                      </div>

                      <Button
                        type="button"
                        size="sm"
                        variant={isAdded ? "secondary" : "default"}
                        disabled={isAdded || isAdding || !trip}
                        data-testid={`add-idea-place-btn-${place.id}`}
                        onClick={() => void handleAddPlace(place)}
                        className="h-8 rounded-full px-3 text-xs font-semibold shrink-0 gap-1 cursor-pointer"
                      >
                        {isAdding ? (
                          <Loader2 className="size-3.5 animate-spin" />
                        ) : isAdded ? (
                          <>
                            <Check className="size-3.5 text-emerald-600" />
                            <span>{t("trip.ideasDialog.added")}</span>
                          </>
                        ) : (
                          <>
                            <Plus className="size-3.5" />
                            <span>{t("trip.ideasDialog.addBtn")}</span>
                          </>
                        )}
                      </Button>
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}
