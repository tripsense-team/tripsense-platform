"use client";

import * as React from "react";
import { MapPin, Plus, Sparkles, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import type { TripPlace } from "@/features/place-actions/types";
import type { ItineraryDayResponse, TripResponse } from "../../types";

export interface TripIdeasPanelProps {
  trip?: TripResponse | null;
  ideas: TripPlace[];
  ideaPhotoUrls: Record<string, string>;
  days: ItineraryDayResponse[];
  submitting?: boolean;
  canEdit?: boolean;
  onPromoteIdeaToDay?: (
    idea: TripPlace,
    day: ItineraryDayResponse,
  ) => Promise<void> | void;
  onRemoveIdea?: (idea: TripPlace) => Promise<void> | void;
  onOpenIdeaDetail?: (idea: TripPlace, knownPhotoUrl?: string) => void;
  onAddIdea?: () => void;
  onAskAiForIdeas?: () => void;
  className?: string;
}

export function TripIdeasPanel({
  ideas,
  ideaPhotoUrls,
  days,
  submitting = false,
  canEdit = true,
  onPromoteIdeaToDay,
  onRemoveIdea,
  onOpenIdeaDetail,
  onAddIdea,
  onAskAiForIdeas,
  className,
}: TripIdeasPanelProps) {
  const { locale, t } = useTranslation();

  if (ideas.length === 0) {
    return (
      <div className={cn("space-y-4", className)}>
        <div
          className="rounded-2xl border border-dashed border-border/80 bg-card/50 p-6 text-center space-y-3"
          data-testid="trip-ideas-empty"
        >
          <div className="mx-auto flex size-11 items-center justify-center rounded-2xl bg-primary/10 text-primary">
            <MapPin className="size-5" />
          </div>
          <div className="space-y-1">
            <h3 className="text-sm font-bold text-foreground">
              {t("trip.ideas")}
            </h3>
            <p className="text-xs text-muted-foreground max-w-sm mx-auto leading-relaxed">
              {t("trip.addIdeasEmptyHint")}
            </p>
          </div>
          <div className="flex flex-wrap items-center justify-center gap-2">
            {canEdit && onAddIdea && (
              <Button
                type="button"
                size="sm"
                data-testid="trip-ideas-add-btn"
                onClick={onAddIdea}
                className="h-9 rounded-full px-4 text-xs font-semibold gap-1.5 cursor-pointer"
              >
                <Plus className="size-3.5" />
                <span>{t("trip.addIdeaAction")}</span>
              </Button>
            )}
            {!onAddIdea && onAskAiForIdeas && (
              <Button
                type="button"
                size="sm"
                onClick={onAskAiForIdeas}
                className="h-9 rounded-full px-4 text-xs font-semibold gap-1.5 cursor-pointer"
              >
                <Sparkles className="size-3.5" />
                <span>{t("trip.askAiSuggestPlaces")}</span>
              </Button>
            )}
          </div>
        </div>
      </div>
    );
  }

  return (
    <div
      className={cn("space-y-3", className)}
      data-testid="trip-panel-ideas-list"
    >
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2 min-w-0">
          <h3 className="text-sm font-bold text-foreground">
            {t("trip.savedTripIdeasTitle")}
          </h3>
          <span className="text-xs text-muted-foreground tabular-nums">
            {t("trip.ideasItemCount", { count: ideas.length })}
          </span>
        </div>
        {canEdit && onAddIdea && (
          <Button
            type="button"
            variant="outline"
            size="sm"
            data-testid="trip-ideas-add-btn"
            onClick={onAddIdea}
            className="h-8 rounded-full px-3 text-xs font-semibold gap-1 shrink-0 cursor-pointer"
          >
            <Plus className="size-3.5" />
            <span>{t("trip.addIdeaAction")}</span>
          </Button>
        )}
      </div>

      <div className="space-y-2.5">
        {ideas.map((idea) => {
          const photoUrl = ideaPhotoUrls[idea.placeRef] || null;
          return (
            <div
              key={idea.id}
              className="flex items-center gap-3 rounded-2xl border border-border/70 bg-card p-2.5 shadow-2xs hover:border-primary/40 transition-colors"
            >
              <button
                type="button"
                onClick={() => onOpenIdeaDetail?.(idea, photoUrl || undefined)}
                className="size-14 rounded-xl overflow-hidden bg-muted shrink-0 flex items-center justify-center cursor-pointer"
                aria-label={idea.placeNameSnapshot}
              >
                {photoUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    src={photoUrl}
                    alt={idea.placeNameSnapshot}
                    loading="lazy"
                    className="size-full object-cover"
                  />
                ) : (
                  <MapPin className="size-5 text-muted-foreground/60" />
                )}
              </button>

              <div className="min-w-0 flex-1">
                <button
                  type="button"
                  onClick={() => onOpenIdeaDetail?.(idea, photoUrl || undefined)}
                  className="text-left text-sm font-semibold text-foreground hover:text-primary transition-colors line-clamp-1 cursor-pointer"
                >
                  {idea.placeNameSnapshot}
                </button>
                {idea.placeAddressSnapshot && (
                  <p className="mt-0.5 text-xs text-muted-foreground truncate">
                    {idea.placeAddressSnapshot}
                  </p>
                )}
              </div>

              <div className="flex items-center gap-1.5 shrink-0">
                {canEdit && onPromoteIdeaToDay && days.length > 0 && (
                  <Popover>
                    <PopoverTrigger asChild>
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        disabled={submitting}
                        className="h-8 rounded-full px-2.5 text-xs gap-1 cursor-pointer"
                      >
                        <Plus className="size-3.5" />
                        <span>{t("trip.addToDay")}</span>
                      </Button>
                    </PopoverTrigger>
                    <PopoverContent
                      align="end"
                      side="bottom"
                      className="w-44 p-1.5 text-xs"
                    >
                      <div className="space-y-0.5 max-h-44 overflow-y-auto">
                        {days.map((day) => (
                          <button
                            key={day.id}
                            type="button"
                            disabled={submitting}
                            onClick={() => void onPromoteIdeaToDay(idea, day)}
                            className="w-full text-left px-2.5 py-1.5 rounded-md hover:bg-muted font-medium text-foreground flex items-center justify-between cursor-pointer"
                          >
                            <span>
                              {locale === "vi"
                                ? `Ngày ${day.dayNumber}`
                                : `Day ${day.dayNumber}`}
                            </span>
                            <Plus className="size-3 text-muted-foreground" />
                          </button>
                        ))}
                      </div>
                    </PopoverContent>
                  </Popover>
                )}

                {canEdit && onRemoveIdea && (
                  <button
                    type="button"
                    disabled={submitting}
                    title={t("trip.removeIdea")}
                    aria-label={t("trip.removeIdea")}
                    onClick={() => void onRemoveIdea(idea)}
                    className="size-8 rounded-full flex items-center justify-center text-muted-foreground hover:text-destructive hover:bg-destructive/10 transition-colors cursor-pointer"
                  >
                    <Trash2 className="size-3.5" />
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
