"use client";

import * as React from "react";
import Image from "next/image";
import {
  Calendar,
  Check,
  Compass,
  Loader2,
  MapPin,
  Minus,
  Plus,
  Users,
  X,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Textarea } from "@/components/ui/textarea";
import { POPULAR_DESTINATIONS } from "@/components/chat/modals/popular-destinations";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import type { CreateTripRequest, TripResponse } from "../types";
import {
  coverImageForTrip,
  formatShortRange,
  titleCaseDestination,
  tripCoverOptions,
} from "../utils/format";
import {
  formatWhenSelection,
  parseFlexiblePreferenceFromNotes,
  resolveFlexibleDates,
  todayIso,
} from "../utils/date";
import { normalizeSearchText } from "../utils/search";
import { stripFlexibleMetadataFromNotes } from "./panels/trip-preferences-panel";

interface CreateTripDialogProps {
  open: boolean;
  draft: CreateTripRequest;
  submitting: boolean;
  error?: string | null;
  onOpenChange: (open: boolean) => void;
  onDraftChange: React.Dispatch<React.SetStateAction<CreateTripRequest>>;
  onSubmit: (event: React.FormEvent<HTMLFormElement>) => void;
}

const FEATURED_DESTINATION_IDS = [
  "da-nang",
  "hoi-an",
  "da-lat",
  "phu-quoc",
  "ha-noi",
  "singapore",
];

const BUDGET_PRESETS_VND = [3_000_000, 5_000_000, 10_000_000] as const;

function buildUpcomingMonths(locale: string, count = 6): string[] {
  const now = new Date();
  const months: string[] = [];
  for (let i = 0; i < count; i += 1) {
    const d = new Date(now.getFullYear(), now.getMonth() + i, 1);
    if (locale === "vi") {
      months.push(`Tháng ${d.getMonth() + 1}`);
    } else {
      months.push(
        d.toLocaleDateString("en-US", { month: "short", year: "numeric" }),
      );
    }
  }
  return months;
}

function buildCombinedNotes(
  customNotes: string,
  timingMode: "dates" | "flexible",
  durationDays: number,
  flexibleMonths: string[],
): string {
  const cleanCustom = customNotes.trim();
  const flexibleToken =
    timingMode === "flexible"
      ? `Travel preference: ${durationDays} days flexible${
          flexibleMonths.length > 0 ? ` (${flexibleMonths.join(", ")})` : ""
        }`
      : "";

  return [cleanCustom, flexibleToken].filter(Boolean).join("\n\n");
}

function countInclusiveDays(startDate?: string, endDate?: string): number {
  if (!startDate || !endDate) return 1;
  const start = new Date(`${startDate.slice(0, 10)}T00:00:00`);
  const end = new Date(`${endDate.slice(0, 10)}T00:00:00`);
  if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) return 1;
  const diff = Math.round((end.getTime() - start.getTime()) / 86400000);
  return Math.max(1, diff + 1);
}

function shouldSyncGeneratedName(name: string): boolean {
  const value = name.trim();
  return !value || /^(Trip to|Chuyến đi)\b/i.test(value);
}

export function CreateTripDialog({
  open,
  draft,
  submitting,
  error,
  onOpenChange,
  onDraftChange,
  onSubmit,
}: CreateTripDialogProps) {
  const { t, locale } = useTranslation();

  const destinationInputRef = React.useRef<HTMLInputElement>(null);
  const [destinationFocused, setDestinationFocused] = React.useState(false);
  const [destinationTouched, setDestinationTouched] = React.useState(false);
  const [attemptedSubmit, setAttemptedSubmit] = React.useState(false);

  const [timingMode, setTimingMode] = React.useState<"dates" | "flexible">(
    "dates",
  );
  const [flexibleDays, setFlexibleDays] = React.useState<number>(3);
  const [flexibleMonths, setFlexibleMonths] = React.useState<string[]>([]);
  const [customNotes, setCustomNotes] = React.useState<string>("");

  const prevOpenRef = React.useRef(false);
  React.useEffect(() => {
    if (open && !prevOpenRef.current) {
      const parsedFlex = parseFlexiblePreferenceFromNotes(draft.notes);
      setTimingMode(parsedFlex ? "flexible" : "dates");
      setFlexibleDays(parsedFlex?.durationDays ?? 3);
      setFlexibleMonths(parsedFlex?.flexibleMonths ?? []);
      setCustomNotes(stripFlexibleMetadataFromNotes(draft.notes));
      setDestinationFocused(false);
      setDestinationTouched(false);
      setAttemptedSubmit(false);
    }
    prevOpenRef.current = open;
  }, [open, draft.notes]);

  const today = todayIso();
  const minEndDate = draft.startDate || today;
  const startsInPast = timingMode === "dates" && draft.startDate < today;
  const endIsBeforeStart =
    timingMode === "dates" && draft.endDate < draft.startDate;
  const missingDestination = draft.destinationName.trim().length === 0;
  const showDestinationError =
    missingDestination && (destinationTouched || attemptedSubmit);

  const dateValidationMessage = startsInPast
    ? t("trip.startDateInPast")
    : endIsBeforeStart
      ? t("trip.endDateBeforeStart")
      : null;

  const upcomingMonths = React.useMemo(
    () => buildUpcomingMonths(locale, 6),
    [locale],
  );

  const featuredDestinations = React.useMemo(
    () =>
      POPULAR_DESTINATIONS.filter((d) =>
        FEATURED_DESTINATION_IDS.includes(d.id),
      ),
    [],
  );

  const normalizedDestination = normalizeSearchText(draft.destinationName);
  const matchingSuggestions = React.useMemo(() => {
    if (!normalizedDestination) {
      return destinationFocused ? featuredDestinations.slice(0, 4) : [];
    }
    return POPULAR_DESTINATIONS.filter((dest) => {
      const haystack = normalizeSearchText(
        `${dest.name} ${dest.country} ${dest.landmark} ${(dest.keywords ?? []).join(" ")}`,
      );
      return haystack.includes(normalizedDestination);
    }).slice(0, 5);
  }, [normalizedDestination, destinationFocused, featuredDestinations]);

  const previewCoverUrl = React.useMemo(() => {
    if (draft.coverImageUrl) return draft.coverImageUrl;
    if (normalizedDestination) {
      const matched = POPULAR_DESTINATIONS.find(
        (d) =>
          normalizeSearchText(d.name) === normalizedDestination ||
          (d.keywords ?? []).some(
            (kw) => normalizeSearchText(kw) === normalizedDestination,
          ),
      );
      if (matched?.image) {
        return matched.image.replace("w=400", "w=1200");
      }
      return coverImageForTrip({
        id: "create-preview",
        name: draft.name,
        destinationName: draft.destinationName,
      } as TripResponse);
    }
    return tripCoverOptions[0];
  }, [
    draft.coverImageUrl,
    draft.destinationName,
    draft.name,
    normalizedDestination,
  ]);

  const exactDaysCount = countInclusiveDays(draft.startDate, draft.endDate);
  const exactNightsCount = Math.max(0, exactDaysCount - 1);

  const durationSummaryLabel = React.useMemo(() => {
    if (timingMode === "flexible") {
      return formatWhenSelection({
        type: "flexible",
        durationDays: flexibleDays,
        flexibleMonths,
        locale,
      });
    }
    if (locale === "vi") {
      return exactNightsCount > 0
        ? `${exactDaysCount} ngày · ${exactNightsCount} đêm`
        : `${exactDaysCount} ngày`;
    }
    return exactNightsCount > 0
      ? `${exactDaysCount}d · ${exactNightsCount}n`
      : `${exactDaysCount} day`;
  }, [
    timingMode,
    flexibleDays,
    flexibleMonths,
    locale,
    exactDaysCount,
    exactNightsCount,
  ]);

  const previewDateRangeLabel = React.useMemo(() => {
    if (timingMode === "flexible") {
      return formatWhenSelection({
        type: "flexible",
        durationDays: flexibleDays,
        flexibleMonths,
        locale,
      });
    }
    if (draft.startDate && draft.endDate) {
      return formatShortRange(draft.startDate, draft.endDate, locale);
    }
    return durationSummaryLabel;
  }, [
    timingMode,
    flexibleDays,
    flexibleMonths,
    draft.startDate,
    draft.endDate,
    locale,
    durationSummaryLabel,
  ]);

  const travelerCount = Math.max(1, draft.travelerCount ?? 2);

  function updateDestination(destinationName: string) {
    const trimmed = destinationName.trim();
    const matched = POPULAR_DESTINATIONS.find(
      (d) => normalizeSearchText(d.name) === normalizeSearchText(destinationName),
    );
    onDraftChange((current) => ({
      ...current,
      destinationName,
      coverImageUrl: matched
        ? matched.image.replace("w=400", "w=1200")
        : undefined,
      name: shouldSyncGeneratedName(current.name)
        ? trimmed
          ? locale === "vi"
            ? `Chuyến đi ${titleCaseDestination(trimmed)}`
            : `Trip to ${titleCaseDestination(trimmed)}`
          : ""
        : current.name,
    }));
  }

  function selectDestinationSuggestion(
    suggestion: (typeof POPULAR_DESTINATIONS)[number],
  ) {
    setDestinationFocused(false);
    setDestinationTouched(true);
    onDraftChange((current) => ({
      ...current,
      destinationName: suggestion.name,
      name: shouldSyncGeneratedName(current.name)
        ? locale === "vi"
          ? `Chuyến đi ${suggestion.name}`
          : `Trip to ${suggestion.name}`
        : current.name,
      coverImageUrl: suggestion.image.replace("w=400", "w=1200"),
    }));
  }

  function switchTimingMode(nextMode: "dates" | "flexible") {
    setTimingMode(nextMode);
    if (nextMode === "flexible") {
      const resolved = resolveFlexibleDates(flexibleDays, flexibleMonths);
      onDraftChange((current) => ({
        ...current,
        startDate: resolved.startDate,
        endDate: resolved.endDate,
        notes: buildCombinedNotes(
          customNotes,
          "flexible",
          flexibleDays,
          flexibleMonths,
        ),
      }));
    } else {
      onDraftChange((current) => ({
        ...current,
        notes: buildCombinedNotes(customNotes, "dates", flexibleDays, []),
      }));
    }
  }

  function updateFlexibleSelection(nextDays: number, nextMonths: string[]) {
    const safeDays = Math.min(30, Math.max(1, nextDays));
    setFlexibleDays(safeDays);
    setFlexibleMonths(nextMonths);
    const resolved = resolveFlexibleDates(safeDays, nextMonths);
    onDraftChange((current) => ({
      ...current,
      startDate: resolved.startDate,
      endDate: resolved.endDate,
      notes: buildCombinedNotes(customNotes, "flexible", safeDays, nextMonths),
    }));
  }

  function handleCustomNotesChange(value: string) {
    setCustomNotes(value);
    onDraftChange((current) => ({
      ...current,
      notes: buildCombinedNotes(value, timingMode, flexibleDays, flexibleMonths),
    }));
  }

  function handleFormSubmit(event: React.FormEvent<HTMLFormElement>) {
    setAttemptedSubmit(true);
    if (missingDestination || dateValidationMessage) {
      event.preventDefault();
      if (missingDestination) {
        destinationInputRef.current?.focus();
      }
      return;
    }
    onSubmit(event);
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="flex max-h-[88vh] w-[calc(100vw-2rem)] max-w-xl flex-col gap-0 overflow-hidden rounded-3xl border-border bg-popover p-0 text-popover-foreground shadow-xl [&>button]:hidden">
        {/* Clean Horizontal Cover Banner + Close Button */}
        <div className="relative h-28 w-full shrink-0 overflow-hidden bg-muted">
          <Image
            src={previewCoverUrl}
            alt={draft.destinationName || t("trip.createTrip")}
            fill
            sizes="576px"
            className="object-cover transition-all duration-500"
            priority
          />
          <div className="absolute inset-0 bg-gradient-to-t from-black/70 via-black/25 to-black/10" />

          <Button
            type="button"
            variant="ghost"
            size="icon"
            className="absolute right-3 top-3 size-8 rounded-full bg-black/35 text-white hover:bg-black/55 hover:text-white backdrop-blur-xs cursor-pointer"
            onClick={() => onOpenChange(false)}
            aria-label={t("common.close")}
          >
            <X className="size-4" />
          </Button>

          <div className="absolute inset-x-5 bottom-3 flex items-end justify-between gap-3 text-white">
            <div className="min-w-0">
              <span className="inline-flex items-center gap-1.5 text-xs font-semibold text-white/90">
                <Compass className="size-3.5 shrink-0" />
                <span className="truncate">
                  {draft.destinationName.trim()
                    ? titleCaseDestination(draft.destinationName)
                    : t("trip.newTrip")}
                </span>
              </span>
            </div>
            <div className="flex items-center gap-1.5 text-xs text-white/95 shrink-0">
              <span className="inline-flex items-center gap-1 rounded-full bg-black/35 px-2.5 py-0.5 backdrop-blur-xs">
                <Calendar className="size-3" />
                {previewDateRangeLabel}
              </span>
              <span className="inline-flex items-center gap-1 rounded-full bg-black/35 px-2.5 py-0.5 backdrop-blur-xs">
                <Users className="size-3" />
                {travelerCount}
              </span>
            </div>
          </div>
        </div>

        {/* Fixed Header + Scrollable Body + Sticky Footer */}
        <form
          noValidate
          className="flex min-h-0 flex-1 flex-col overflow-hidden"
          onSubmit={handleFormSubmit}
        >
          <div className="shrink-0 border-b border-border/60 px-6 pt-4 pb-3">
            <DialogTitle className="text-xl font-bold tracking-tight text-foreground">
              {t("trip.createTrip")}
            </DialogTitle>
            <DialogDescription className="mt-0.5 text-xs text-muted-foreground">
              {t("trip.createFormManualSubtitle")}
            </DialogDescription>
          </div>

          <div className="min-h-0 flex-1 overflow-y-auto px-6 py-4 space-y-4">
            {/* 1. Destination & Trip Name */}
            <div className="space-y-2.5">
              <span className="text-xs font-bold uppercase tracking-wider text-muted-foreground">
                {t("trip.tripDetails")}
              </span>

              <div className="relative">
                <MapPin className="pointer-events-none absolute left-3.5 top-1/2 size-4 -translate-y-1/2 text-muted-foreground" />
                <Input
                  ref={destinationInputRef}
                  required
                  value={draft.destinationName}
                  onFocus={() => setDestinationFocused(true)}
                  onBlur={() => {
                    setDestinationTouched(true);
                    window.setTimeout(() => setDestinationFocused(false), 150);
                  }}
                  onChange={(event) => updateDestination(event.target.value)}
                  placeholder={t("trip.destinationPlaceholder")}
                  aria-invalid={showDestinationError}
                  className={cn(
                    "h-10 rounded-xl pl-10 pr-9 text-sm bg-background",
                    showDestinationError &&
                      "border-destructive focus-visible:ring-destructive/30",
                  )}
                />
                {draft.destinationName && (
                  <button
                    type="button"
                    onMouseDown={(e) => e.preventDefault()}
                    onClick={() => {
                      updateDestination("");
                      setDestinationTouched(false);
                      destinationInputRef.current?.focus();
                    }}
                    aria-label={t("common.clearSearch")}
                    className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded-full p-1 text-muted-foreground hover:bg-muted hover:text-foreground cursor-pointer"
                  >
                    <X className="size-3.5" />
                  </button>
                )}
              </div>

              {showDestinationError && (
                <p className="text-xs font-medium text-destructive">
                  {t("trip.enterDestination")}
                </p>
              )}

              {/* Quick Destination Chips */}
              {!draft.destinationName.trim() && !destinationFocused && (
                <div className="flex flex-wrap items-center gap-1.5">
                  {featuredDestinations.slice(0, 5).map((dest) => (
                    <button
                      key={dest.id}
                      type="button"
                      onClick={() => selectDestinationSuggestion(dest)}
                      className="inline-flex items-center gap-1 rounded-full border border-border/80 bg-muted/40 px-2.5 py-1 text-xs font-medium text-foreground hover:bg-muted transition-colors cursor-pointer"
                    >
                      <span>{dest.flag}</span>
                      <span>{dest.name}</span>
                    </button>
                  ))}
                </div>
              )}

              {/* Suggestions Dropdown */}
              {matchingSuggestions.length > 0 &&
                (destinationFocused ||
                  !POPULAR_DESTINATIONS.some(
                    (d) =>
                      normalizeSearchText(d.name) === normalizedDestination,
                  )) && (
                  <div className="rounded-2xl border border-border bg-card p-1.5 shadow-sm space-y-0.5">
                    {matchingSuggestions.map((suggestion) => {
                      const isSelected =
                        normalizedDestination ===
                        normalizeSearchText(suggestion.name);

                      return (
                        <button
                          key={suggestion.id}
                          type="button"
                          onMouseDown={(e) => e.preventDefault()}
                          onClick={() => selectDestinationSuggestion(suggestion)}
                          className={cn(
                            "flex w-full items-center gap-3 rounded-xl px-2.5 py-2 text-left transition-colors hover:bg-accent cursor-pointer",
                            isSelected && "bg-accent",
                          )}
                        >
                          <span className="relative size-9 shrink-0 overflow-hidden rounded-lg bg-muted">
                            <Image
                              src={suggestion.image}
                              alt={suggestion.name}
                              fill
                              sizes="36px"
                              className="object-cover"
                            />
                          </span>
                          <div className="min-w-0 flex-1">
                            <p className="text-sm font-semibold text-foreground truncate">
                              {suggestion.flag} {suggestion.name}
                            </p>
                            <p className="text-xs text-muted-foreground truncate">
                              {suggestion.country} · {suggestion.landmark}
                            </p>
                          </div>
                          {isSelected && (
                            <Check className="size-4 text-primary shrink-0" />
                          )}
                        </button>
                      );
                    })}
                  </div>
                )}

              <Input
                value={draft.name}
                onChange={(event) =>
                  onDraftChange((current) => ({
                    ...current,
                    name: event.target.value,
                  }))
                }
                placeholder={t("trip.tripName")}
                className="h-10 rounded-xl text-sm bg-background"
              />
            </div>

            {/* 2. Timing (Specific Dates vs Flexible) */}
            <div className="space-y-2.5">
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2">
                  <span className="text-xs font-bold uppercase tracking-wider text-muted-foreground">
                    {t("trip.timing")}
                  </span>
                  <span className="rounded-full bg-muted px-2 py-0.5 text-xs font-semibold text-foreground tabular-nums">
                    {durationSummaryLabel}
                  </span>
                </div>
                <div className="inline-flex rounded-full bg-muted p-0.5 text-xs">
                  <button
                    type="button"
                    data-testid="create-trip-timing-dates"
                    onClick={() => switchTimingMode("dates")}
                    className={cn(
                      "rounded-full px-3 py-1 font-semibold transition-colors cursor-pointer",
                      timingMode === "dates"
                        ? "bg-card text-foreground shadow-2xs"
                        : "text-muted-foreground hover:text-foreground",
                    )}
                  >
                    {t("trip.specificDates")}
                  </button>
                  <button
                    type="button"
                    data-testid="create-trip-timing-flexible"
                    onClick={() => switchTimingMode("flexible")}
                    className={cn(
                      "rounded-full px-3 py-1 font-semibold transition-colors cursor-pointer",
                      timingMode === "flexible"
                        ? "bg-card text-foreground shadow-2xs"
                        : "text-muted-foreground hover:text-foreground",
                    )}
                  >
                    {t("trip.flexible")}
                  </button>
                </div>
              </div>

              {timingMode === "dates" ? (
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                  <label className="rounded-xl border border-border/80 bg-card px-3 py-2 space-y-0.5 cursor-pointer hover:border-border transition-colors">
                    <span className="block text-xs font-medium text-muted-foreground">
                      {t("trip.startDate")}
                    </span>
                    <Input
                      aria-label={t("trip.startDate")}
                      type="date"
                      value={draft.startDate}
                      min={today}
                      onClick={(event) => event.currentTarget.showPicker?.()}
                      onChange={(event) =>
                        onDraftChange((current) => ({
                          ...current,
                          startDate: event.target.value,
                          endDate:
                            current.endDate < event.target.value
                              ? event.target.value
                              : current.endDate,
                        }))
                      }
                      className="h-7 border-0 bg-transparent p-0 text-sm font-semibold shadow-none focus-visible:ring-0 cursor-pointer"
                    />
                  </label>
                  <label className="rounded-xl border border-border/80 bg-card px-3 py-2 space-y-0.5 cursor-pointer hover:border-border transition-colors">
                    <span className="block text-xs font-medium text-muted-foreground">
                      {t("trip.endDate")}
                    </span>
                    <Input
                      aria-label={t("trip.endDate")}
                      type="date"
                      value={draft.endDate}
                      min={minEndDate}
                      onClick={(event) => event.currentTarget.showPicker?.()}
                      onChange={(event) =>
                        onDraftChange((current) => ({
                          ...current,
                          endDate: event.target.value,
                        }))
                      }
                      className="h-7 border-0 bg-transparent p-0 text-sm font-semibold shadow-none focus-visible:ring-0 cursor-pointer"
                    />
                  </label>
                </div>
              ) : (
                <div
                  className="rounded-2xl border border-border/80 bg-card p-3 space-y-2.5"
                  data-testid="create-trip-flexible-panel"
                >
                  <div className="flex items-center justify-between">
                    <span className="text-sm font-medium text-foreground">
                      {t("trip.flexibleDaysLabel")}
                    </span>
                    <div className="flex items-center gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        size="icon"
                        className="size-7 rounded-full"
                        onClick={() =>
                          updateFlexibleSelection(
                            flexibleDays - 1,
                            flexibleMonths,
                          )
                        }
                        disabled={flexibleDays <= 1}
                        aria-label={t("common.previous")}
                      >
                        <Minus className="size-3.5" />
                      </Button>
                      <span className="w-16 text-center text-sm font-bold tabular-nums">
                        {t("trip.daysCount", { count: flexibleDays })}
                      </span>
                      <Button
                        type="button"
                        variant="outline"
                        size="icon"
                        className="size-7 rounded-full"
                        onClick={() =>
                          updateFlexibleSelection(
                            flexibleDays + 1,
                            flexibleMonths,
                          )
                        }
                        disabled={flexibleDays >= 30}
                        aria-label={t("common.next")}
                      >
                        <Plus className="size-3.5" />
                      </Button>
                    </div>
                  </div>

                  <div className="space-y-1">
                    <span className="text-xs font-medium text-muted-foreground">
                      {t("trip.flexibleMonthsLabel")}
                    </span>
                    <div className="flex flex-wrap gap-1.5">
                      {upcomingMonths.map((month) => {
                        const selected = flexibleMonths.includes(month);
                        return (
                          <button
                            key={month}
                            type="button"
                            onClick={() => {
                              const next = selected
                                ? flexibleMonths.filter((m) => m !== month)
                                : [...flexibleMonths, month];
                              updateFlexibleSelection(flexibleDays, next);
                            }}
                            className={cn(
                              "rounded-full border px-2.5 py-0.5 text-xs font-semibold transition-colors cursor-pointer",
                              selected
                                ? "border-foreground bg-foreground text-background"
                                : "border-border bg-background text-muted-foreground hover:text-foreground",
                            )}
                          >
                            {month}
                          </button>
                        );
                      })}
                    </div>
                  </div>
                </div>
              )}

              {dateValidationMessage && (
                <p className="text-xs font-medium text-destructive">
                  {dateValidationMessage}
                </p>
              )}
            </div>

            {/* 3. Travelers & Budget */}
            <div className="grid gap-2.5 sm:grid-cols-2">
              <div className="rounded-xl border border-border/80 bg-card px-3 py-2 flex items-center justify-between gap-2">
                <div>
                  <span className="block text-xs font-medium text-muted-foreground">
                    {t("trip.travelersLabel")}
                  </span>
                  <span className="text-sm font-bold text-foreground tabular-nums">
                    {t("trip.travelerCountPill", { count: travelerCount })}
                  </span>
                </div>
                <div className="flex items-center gap-1.5">
                  <Button
                    type="button"
                    variant="outline"
                    size="icon"
                    className="size-7 rounded-full"
                    disabled={travelerCount <= 1}
                    onClick={() =>
                      onDraftChange((current) => ({
                        ...current,
                        travelerCount: Math.max(
                          1,
                          (current.travelerCount ?? 2) - 1,
                        ),
                      }))
                    }
                    aria-label={t("trip.decreaseTravelers")}
                  >
                    <Minus className="size-3.5" />
                  </Button>
                  <Button
                    type="button"
                    variant="outline"
                    size="icon"
                    className="size-7 rounded-full"
                    disabled={travelerCount >= 50}
                    onClick={() =>
                      onDraftChange((current) => ({
                        ...current,
                        travelerCount: Math.min(
                          50,
                          (current.travelerCount ?? 2) + 1,
                        ),
                      }))
                    }
                    aria-label={t("trip.increaseTravelers")}
                  >
                    <Plus className="size-3.5" />
                  </Button>
                </div>
              </div>

              <div className="rounded-xl border border-border/80 bg-card px-3 py-2 space-y-0.5">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs font-medium text-muted-foreground">
                    {t("trip.budget")}
                  </span>
                  <div className="flex items-center gap-1">
                    {BUDGET_PRESETS_VND.map((preset) => (
                      <button
                        key={preset}
                        type="button"
                        onClick={() =>
                          onDraftChange((current) => ({
                            ...current,
                            budgetAmount:
                              current.budgetAmount === preset ? null : preset,
                            budgetCurrency: "VND",
                          }))
                        }
                        className={cn(
                          "rounded-full px-2 py-0.5 text-xs font-semibold transition-colors cursor-pointer",
                          draft.budgetAmount === preset
                            ? "bg-foreground text-background"
                            : "bg-muted text-muted-foreground hover:text-foreground",
                        )}
                      >
                        {preset / 1_000_000}tr
                      </button>
                    ))}
                  </div>
                </div>
                <div className="relative flex items-center">
                  <Input
                    type="number"
                    min={0}
                    step={100000}
                    value={draft.budgetAmount ?? ""}
                    onChange={(event) =>
                      onDraftChange((current) => ({
                        ...current,
                        budgetAmount: event.target.value
                          ? Math.max(0, Number(event.target.value))
                          : null,
                      }))
                    }
                    placeholder={t("aiPlanner.intake.budgetFlexible")}
                    className="h-7 border-0 bg-transparent p-0 pr-10 text-sm font-semibold shadow-none focus-visible:ring-0"
                  />
                  <span className="pointer-events-none absolute right-0 text-xs font-bold text-muted-foreground">
                    {draft.budgetCurrency || "VND"}
                  </span>
                </div>
              </div>
            </div>

            {/* 4. Optional Manual Notes (No misleading AI prompt wording) */}
            <div className="space-y-1.5">
              <div className="flex items-center justify-between">
                <span className="text-xs font-bold uppercase tracking-wider text-muted-foreground">
                  {t("trip.notesOptionalLabel")}
                </span>
                <span className="text-xs text-muted-foreground tabular-nums">
                  {t("trip.charactersCount", { count: customNotes.length })}
                </span>
              </div>
              <Textarea
                value={customNotes}
                onChange={(event) =>
                  handleCustomNotesChange(event.target.value)
                }
                placeholder={t("trip.notesOptionalPlaceholder")}
                className="min-h-20 resize-none rounded-xl bg-background text-sm"
                rows={2}
                maxLength={2000}
              />
            </div>

            {error && (
              <div className="rounded-xl border border-destructive/30 bg-destructive/10 px-3.5 py-2 text-xs font-semibold text-destructive">
                {error}
              </div>
            )}
          </div>

          {/* Sticky Always-Visible Footer */}
          <div className="shrink-0 border-t border-border/60 bg-popover px-6 py-3.5 flex items-center justify-end gap-2.5">
            <Button
              type="button"
              variant="outline"
              disabled={submitting}
              onClick={() => onOpenChange(false)}
              className="h-10 rounded-full px-5 text-sm font-semibold cursor-pointer"
            >
              {t("common.cancel")}
            </Button>
            <Button
              type="submit"
              disabled={submitting || Boolean(dateValidationMessage)}
              className="h-10 rounded-full px-6 text-sm font-bold cursor-pointer"
            >
              {submitting ? (
                <Loader2 className="size-4 animate-spin" />
              ) : (
                <Check className="size-4" />
              )}
              <span>{t("trip.createTrip")}</span>
            </Button>
          </div>
        </form>
      </DialogContent>
    </Dialog>
  );
}
