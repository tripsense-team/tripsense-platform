"use client";

import * as React from "react";
import { Check, ArrowDownRight, ArrowUpRight } from "lucide-react";
import { cn } from "@/lib/utils";
import { useTranslation } from "@/i18n";
import { formatDistance, formatDuration } from "../utils/geo";
import type { MemberView } from "../utils/view-model";

interface MemberListProps {
  views: MemberView[];
  selectedUserId: string | null;
  onSelect: (userId: string) => void;
}

/** "Moving ~4 km/h", "Standing still" or "Signal lost" for one member. */
function statusKey(view: MemberView): "lostSignal" | "moving" | "still" {
  if (view.stale) return "lostSignal";
  return view.movement === "moving" ? "moving" : "still";
}

export function MemberList({ views, selectedUserId, onSelect }: MemberListProps) {
  const { t, locale } = useTranslation();

  if (views.length === 0) {
    return (
      <p className="rounded-xl bg-muted/50 px-3 py-4 text-center text-xs text-muted-foreground">
        {t("trip.liveLocation.empty")}
      </p>
    );
  }

  return (
    <ul className="space-y-1.5" aria-label={t("trip.liveLocation.listTitle")}>
      {views.map((view) => {
        const key = statusKey(view);
        const status =
          key === "moving"
            ? t("trip.liveLocation.moving", {
                speed: Math.round((view.speedMps ?? 0) * 3.6),
              })
            : t(`trip.liveLocation.${key}`);
        const hasDistance = view.distanceM !== null;
        return (
          <li key={view.userId}>
            <button
              type="button"
              onClick={() => onSelect(view.userId)}
              aria-pressed={selectedUserId === view.userId}
              className={cn(
                "flex w-full items-start gap-3 rounded-xl border px-3 py-2 text-left transition-colors",
                selectedUserId === view.userId
                  ? "border-primary bg-primary/5"
                  : "border-transparent hover:bg-muted/60",
              )}
            >
              <span
                className="mt-0.5 flex size-8 shrink-0 items-center justify-center rounded-full text-sm font-bold text-white"
                style={{ backgroundColor: view.color }}
                aria-hidden
              >
                {view.initial}
              </span>
              <span className="min-w-0 flex-1">
                <span className="flex items-center gap-1.5">
                  <span className="truncate text-sm font-semibold">
                    {view.isSelf ? t("trip.liveLocation.you") : view.name}
                  </span>
                  {view.arrived && (
                    <span className="inline-flex items-center gap-0.5 rounded-full bg-emerald-100 px-1.5 py-0.5 text-[11px] font-bold text-emerald-700">
                      <Check className="size-3" />
                      {t("trip.liveLocation.arrived")}
                    </span>
                  )}
                </span>
                <span className="block text-xs text-muted-foreground">
                  {status}
                  {!view.stale && view.ageSeconds < 120
                    ? ` · ${t("trip.liveLocation.agoSeconds", { seconds: view.ageSeconds })}`
                    : ""}
                </span>
                {view.answer && (
                  <span
                    className={cn(
                      "block text-xs font-semibold",
                      view.answer === "going" ? "text-primary" : "text-muted-foreground",
                    )}
                  >
                    {t(`trip.liveLocation.answer.${view.answer}`)}
                  </span>
                )}
                {view.trend === "closer" && !view.arrived && (
                  <span className="mt-0.5 flex items-center gap-1 text-[11px] font-medium text-emerald-600">
                    <ArrowDownRight className="size-3" />
                    {t("trip.liveLocation.closer")}
                  </span>
                )}
                {view.trend === "farther" && (
                  <span className="mt-0.5 flex items-center gap-1 text-[11px] font-medium text-amber-600">
                    <ArrowUpRight className="size-3" />
                    {t("trip.liveLocation.farther")}
                  </span>
                )}
              </span>
              {hasDistance && !view.arrived && (
                <span className="shrink-0 text-right tabular-nums">
                  {view.durationS !== null && (
                    <span className="block text-base font-bold leading-tight text-foreground">
                      {formatDuration(view.durationS, locale)}
                    </span>
                  )}
                  <span className="block text-xs text-muted-foreground">
                    {formatDistance(view.distanceM ?? 0, locale)}
                  </span>
                  {view.distanceSource === "ESTIMATE" && (
                    <span className="block text-[11px] text-amber-700">
                      {t("trip.liveLocation.estimate")}
                    </span>
                  )}
                </span>
              )}
            </button>
          </li>
        );
      })}
    </ul>
  );
}
