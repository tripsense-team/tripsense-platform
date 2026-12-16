"use client";

import * as React from "react";
import { ArrowRight } from "lucide-react";
import Link from "next/link";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { useTranslation } from "@/i18n";
import type { Place } from "@/features/places";
import { DestinationCard } from "./destination-card";
import { DestinationCardSkeleton } from "./destination-card-skeleton";
import { getLandingPlacePhotoUrl } from "../services/landing-api";

interface LandingDestinationsSectionProps {
  places?: Place[];
  isLoading?: boolean;
  /** Anchor id of the section. */
  sectionId?: string;
  /** i18n namespace providing badge, title, subtitle and viewAll. */
  copyKey?: string;
  onSelectPlace?: (place: Place) => void;
  onOpenAuthModal?: (mode: "signin" | "signup", returnUrl?: string) => void;
}

export function LandingDestinationsSection({
  places = [],
  isLoading = false,
  sectionId = "explore",
  copyKey = "landing.destinations",
  onSelectPlace,
  onOpenAuthModal,
}: LandingDestinationsSectionProps) {
  const { t } = useTranslation();
  const popularPlaces = React.useMemo(() => places.slice(0, 3), [places]);

  if (!isLoading && popularPlaces.length === 0) return null;

  return (
    <section id={sectionId} className="py-16 md:py-24 bg-background">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 space-y-12">
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-6">
          <div className="space-y-3 max-w-2xl">
            <Badge
              variant="outline"
              className="px-3.5 py-1 text-xs font-semibold rounded-full border-border"
            >
              {t(`${copyKey}.badge`)}
            </Badge>
            <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground">
              {t(`${copyKey}.title`)}
            </h2>
            <p className="text-pretty text-base text-muted-foreground">
              {t(`${copyKey}.subtitle`)}
            </p>
          </div>

          <Link href="/explore">
            <Button
              variant="outline"
              className="rounded-full gap-2 px-5 font-semibold shrink-0"
            >
              <span>{t(`${copyKey}.viewAll`)}</span>
              <ArrowRight className="h-4 w-4" />
            </Button>
          </Link>
        </div>

        {isLoading ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-6">
            {[0, 1, 2].map((idx) => (
              <DestinationCardSkeleton key={idx} />
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-6">
            {popularPlaces.map((place) => (
              <DestinationCard
                key={place.id}
                id={place.id}
                name={place.name}
                location={place.address || place.city}
                description={place.description}
                image={getLandingPlacePhotoUrl(place)}
                rating={place.rating}
                reviewCount={place.userRatingCount}
                category={place.primaryType || place.categories?.[0]}
                primaryType={place.primaryType}
                categories={place.categories}
                tags={place.categories?.slice(0, 3)}
                onClick={() => onSelectPlace?.(place)}
                onFavoriteToggle={() => onOpenAuthModal?.("signin", "/explore")}
              />
            ))}
          </div>
        )}
      </div>
    </section>
  );
}
