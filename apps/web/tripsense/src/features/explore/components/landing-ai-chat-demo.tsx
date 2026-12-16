"use client";

import * as React from "react";
import { Sparkles, Bot, User } from "lucide-react";
import { Card } from "@/components/ui/card";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import { Skeleton } from "@/components/ui/skeleton";
import { useTranslation } from "@/i18n";
import { PlaceCardCompact, type Place } from "@/features/places";
import { getLandingPlacePhotoUrl } from "../services/landing-api";
import { formatPlaceCategoryLabel } from "../utils/place-category-i18n";

interface LandingAiChatDemoProps {
  places?: Place[];
  isLoading?: boolean;
  onSelectPlace?: (place: Place) => void;
}

export function LandingAiChatDemo({
  places = [],
  isLoading = false,
  onSelectPlace,
}: LandingAiChatDemoProps) {
  const { t } = useTranslation();
  const previewPlaces = React.useMemo(() => places.slice(0, 2), [places]);
  const cityLabel = previewPlaces[0]?.city || "Đà Nẵng";

  return (
    <section
      id="ai-assistant"
      className="py-16 md:py-24 bg-accent/30 border-y border-border/50"
    >
      <div className="container max-w-7xl mx-auto px-4 sm:px-6">
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
          {/* Left Text Column */}
          <div className="space-y-6">
            <div className="inline-flex items-center gap-2 rounded-full bg-accent border border-border px-3.5 py-1 text-xs font-semibold text-accent-foreground">
              <Sparkles className="h-3.5 w-3.5 text-primary" />
              <span>{t("landing.aiDemo.badge")}</span>
            </div>

            <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground leading-tight">
              {t("landing.aiDemo.titleLine1")} <br />
              {t("landing.aiDemo.titleLine2")}
            </h2>

            <p className="text-pretty text-base sm:text-lg text-muted-foreground leading-relaxed">
              {t("landing.aiDemo.subtitle")}
            </p>

            <div className="grid grid-cols-2 gap-4 pt-2">
              <div className="p-4 rounded-xl border border-border bg-card shadow-2xs space-y-1">
                <h4 className="font-bold text-lg text-primary">
                  {t("landing.aiDemo.feature1Title")}
                </h4>
                <p className="text-pretty text-xs text-muted-foreground">
                  {t("landing.aiDemo.feature1Desc")}
                </p>
              </div>

              <div className="p-4 rounded-xl border border-border bg-card shadow-2xs space-y-1">
                <h4 className="font-bold text-lg text-primary">
                  {t("landing.aiDemo.feature2Title")}
                </h4>
                <p className="text-pretty text-xs text-muted-foreground">
                  {t("landing.aiDemo.feature2Desc")}
                </p>
              </div>
            </div>
          </div>

          {/* Right Column Chat Mockup Container */}
          <div className="relative">
            <Card className="rounded-3xl border border-border bg-card shadow-2xl overflow-hidden max-w-lg mx-auto">
              {/* Chat Window Header */}
              <div className="p-4 border-b border-border bg-muted/60 backdrop-blur flex items-center gap-3">
                <div className="p-2 rounded-xl bg-primary text-primary-foreground">
                  <Bot className="h-5 w-5" />
                </div>
                <div>
                  <h4 className="font-bold text-sm text-foreground">
                    {t("landing.aiDemo.botName")}
                  </h4>
                  <p className="text-micro text-muted-foreground flex items-center gap-1">
                    <span className="h-2 w-2 rounded-full bg-green-500 inline-block animate-pulse" />
                    <span>{t("landing.aiDemo.statusOnline")}</span>
                  </p>
                </div>
              </div>

              {/* Chat Message Stream */}
              <div className="p-4 space-y-4 max-h-[420px] overflow-y-auto bg-card/50">
                <div className="flex gap-3 text-xs flex-row-reverse">
                  <Avatar className="h-7 w-7 shrink-0">
                    <AvatarFallback className="bg-primary text-primary-foreground">
                      <User className="h-3.5 w-3.5" />
                    </AvatarFallback>
                  </Avatar>
                  <div className="space-y-1 max-w-[80%] text-right">
                    <div className="rounded-2xl p-3 text-xs leading-relaxed bg-primary text-primary-foreground rounded-tr-xs">
                      {t("landing.aiDemo.userPrompt", { city: cityLabel })}
                    </div>
                  </div>
                </div>

                <div className="flex gap-3 text-xs flex-row">
                  <Avatar className="h-7 w-7 shrink-0">
                    <AvatarFallback className="bg-accent text-accent-foreground">
                      <Sparkles className="h-3.5 w-3.5 text-primary" />
                    </AvatarFallback>
                  </Avatar>
                  <div className="space-y-1 max-w-[80%] text-left">
                    <div className="rounded-2xl p-3 text-xs leading-relaxed bg-muted border border-border text-foreground rounded-tl-xs">
                      {t("landing.aiDemo.assistantReply", { city: cityLabel })}
                    </div>
                    {isLoading ? (
                      <div className="space-y-2 mt-2">
                        <Skeleton className="h-16 w-full rounded-lg" />
                        <Skeleton className="h-16 w-full rounded-lg" />
                      </div>
                    ) : previewPlaces.length > 0 ? (
                      <div className="space-y-2 mt-2">
                        {previewPlaces.map((place) => (
                          <PlaceCardCompact
                            key={place.id}
                            name={place.name}
                            category={formatPlaceCategoryLabel(
                              place.primaryType || place.categories?.[0],
                              t,
                              t("places.defaultCategory"),
                            )}
                            rating={place.rating}
                            image={getLandingPlacePhotoUrl(place) ?? undefined}
                            onClick={() => onSelectPlace?.(place)}
                          />
                        ))}
                      </div>
                    ) : null}
                  </div>
                </div>
              </div>
            </Card>
          </div>
        </div>
      </div>
    </section>
  );
}
