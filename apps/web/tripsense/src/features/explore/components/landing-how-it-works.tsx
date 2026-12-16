"use client";

import * as React from "react";
import Image from "next/image";
import { Search, MapPin, Sparkles, Heart } from "lucide-react";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { useTranslation } from "@/i18n";
import type { Place } from "@/features/places";
import { PlacePhotoFallback } from "@/features/places/components/place-photo-fallback";
import { getLandingPlacePhotoUrl } from "../services/landing-api";
import { formatPlaceCategoryLabel } from "../utils/place-category-i18n";

interface LandingHowItWorksProps {
  samplePlaces?: Place[];
  isLoading?: boolean;
  onSelectPlace?: (place: Place) => void;
  onOpenAuthModal?: (mode: "signin" | "signup", returnUrl?: string) => void;
}

export function LandingHowItWorks({
  samplePlaces = [],
  isLoading = false,
  onSelectPlace,
  onOpenAuthModal,
}: LandingHowItWorksProps) {
  const { t } = useTranslation();
  const [query, setQuery] = React.useState("");
  const [failedPlaceIds, setFailedPlaceIds] = React.useState<Set<string>>(
    () => new Set(),
  );

  const handleAskAiSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = query.trim();
    const returnUrl = trimmed
      ? `/ai-planner?prompt=${encodeURIComponent(trimmed)}`
      : "/ai-planner";
    onOpenAuthModal?.("signin", returnUrl);
  };

  return (
    <section id="how-it-works" className="pt-8 pb-12 md:pt-10 md:pb-16 bg-background scroll-mt-16">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 space-y-12">
        <div className="text-center max-w-3xl mx-auto space-y-4">
          <Badge
            variant="outline"
            className="px-3.5 py-1 text-xs font-semibold rounded-full border-border"
          >
            {t("landing.howItWorks.badge")}
          </Badge>
          <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground">
            {t("landing.howItWorks.title")}
          </h2>
          <p className="text-pretty text-base sm:text-lg text-muted-foreground">
            {t("landing.howItWorks.subtitle")}
          </p>
        </div>

        {/* AI Prompt Query Bar Box */}
        <div className="max-w-2xl mx-auto">
          <form onSubmit={handleAskAiSubmit}>
            <Card className="p-2 sm:p-3 rounded-2xl border border-border bg-card shadow-lg flex items-center gap-2">
              <Search className="h-5 w-5 text-muted-foreground ml-3 shrink-0" />
              <Input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={t("landing.howItWorks.searchPlaceholder")}
                className="border-0 shadow-none focus-visible:ring-0 text-sm sm:text-base placeholder:text-muted-foreground/70"
              />
              <Button
                type="submit"
                size="sm"
                className="rounded-xl px-4 py-5 gap-2 shrink-0"
              >
                <span>{t("landing.howItWorks.askAi")}</span>
                <Sparkles className="h-4 w-4 text-amber-200" />
              </Button>
            </Card>
          </form>
        </div>

        {/* Photo Grid Collage (Top 3 hot places from DB) */}
        {isLoading ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-6 pt-4">
            {[0, 1, 2].map((idx) => (
              <Card
                key={idx}
                className="overflow-hidden rounded-2xl border border-border bg-card shadow-sm"
              >
                <Skeleton className="aspect-[4/3] w-full" />
                <div className="p-4 space-y-1.5">
                  <Skeleton className="h-5 w-2/3" />
                  <Skeleton className="h-3.5 w-1/2" />
                </div>
              </Card>
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-6 pt-4">
            {samplePlaces.map((place) => {
              const photoUrl = getLandingPlacePhotoUrl(place);
              const showPhoto = Boolean(photoUrl) && !failedPlaceIds.has(place.id);
              const tag = formatPlaceCategoryLabel(
                place.primaryType || place.categories?.[0],
                t,
                t("landing.howItWorks.featuredTag"),
              );
              const location = place.address || place.city || "";

              return (
                <Card
                  key={place.id}
                  onClick={() => onSelectPlace?.(place)}
                  className="group overflow-hidden rounded-2xl border border-border bg-card shadow-sm hover:shadow-md transition-all cursor-pointer"
                >
                  <div className="relative aspect-[4/3] w-full overflow-hidden bg-muted">
                    {showPhoto && photoUrl ? (
                      <Image
                        src={photoUrl}
                        alt={place.name}
                        fill
                        unoptimized
                        sizes="(max-width: 768px) 100vw, 33vw"
                        onError={() =>
                          setFailedPlaceIds((prev) => new Set(prev).add(place.id))
                        }
                        className="object-cover transition-transform duration-300 group-hover:scale-105"
                      />
                    ) : (
                      <PlacePhotoFallback
                        primaryType={place.primaryType}
                        categories={place.categories}
                        variant="card"
                      />
                    )}
                    <div className="absolute top-3 left-3">
                      <Badge
                        variant="secondary"
                        className="bg-background/80 backdrop-blur font-medium capitalize"
                      >
                        {tag}
                      </Badge>
                    </div>
                    <div className="absolute top-3 right-3">
                      <button
                        type="button"
                        aria-label={t("places.savePlace")}
                        onClick={(e) => {
                          e.stopPropagation();
                          onOpenAuthModal?.("signin", "/explore");
                        }}
                        className="p-2 rounded-full bg-background/80 backdrop-blur text-foreground shadow-xs hover:text-primary transition-colors"
                      >
                        <Heart className="h-4 w-4" />
                      </button>
                    </div>
                  </div>
                  <div className="p-4 space-y-1">
                    <h3 className="text-balance font-bold text-base text-foreground group-hover:text-primary transition-colors line-clamp-1">
                      {place.name}
                    </h3>
                    {location && (
                      <p className="text-xs text-muted-foreground flex items-center gap-1">
                        <MapPin className="h-3.5 w-3.5 text-primary shrink-0" />
                        <span className="line-clamp-1">{location}</span>
                      </p>
                    )}
                  </div>
                </Card>
              );
            })}
          </div>
        )}
      </div>
    </section>
  );
}
