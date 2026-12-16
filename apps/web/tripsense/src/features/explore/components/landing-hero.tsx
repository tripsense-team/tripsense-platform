"use client";

import * as React from "react";
import Link from "next/link";
import Image from "next/image";
import { Sparkles, Play, Star, Heart } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import { Skeleton } from "@/components/ui/skeleton";
import { useAuth } from "@/features/auth";
import { useTranslation } from "@/i18n";
import type { Place } from "@/features/places";
import { PlacePhotoFallback } from "@/features/places/components/place-photo-fallback";
import { getLandingPlacePhotoUrl } from "../services/landing-api";

interface LandingHeroProps {
  heroPlace?: Place | null;
  isLoading?: boolean;
  onSelectPlace?: (place: Place) => void;
  onOpenAuthModal?: (mode: "signin" | "signup", returnUrl?: string) => void;
}

export function LandingHero({
  heroPlace = null,
  isLoading = false,
  onSelectPlace,
  onOpenAuthModal,
}: LandingHeroProps) {
  const { t } = useTranslation();
  const { isAuthenticated, user } = useAuth();
  const [failedSrc, setFailedSrc] = React.useState<string | null>(null);

  const heroPhotoUrl = React.useMemo(
    () => getLandingPlacePhotoUrl(heroPlace),
    [heroPlace],
  );

  const cityLabel = heroPlace?.city || "Đà Nẵng";

  return (
    <section className="relative overflow-hidden pt-8 pb-4 md:pt-12 md:pb-6">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6">
        {/* Top Hero Banner Canvas */}
        <div className="relative rounded-3xl overflow-hidden bg-slate-900 p-8 sm:p-12 md:p-16 text-white shadow-xl min-h-[520px] md:min-h-[580px] flex flex-col justify-between">
          {/* Da Nang signature photo: Golden Bridge, Ba Na Hills (CC0, Wikimedia Commons) */}
          <Image
            src="/images/danang-golden-bridge.webp"
            alt={t("landing.hero.backgroundAlt")}
            fill
            priority
            sizes="(min-width: 1280px) 1280px, 100vw"
            className="object-cover object-[60%_center] pointer-events-none select-none"
          />
          {/* Legibility overlays: darken the text side and the bottom edge */}
          <div className="absolute inset-0 bg-gradient-to-r from-black/75 via-black/40 to-black/5 pointer-events-none" />
          <div className="absolute inset-0 bg-gradient-to-t from-black/50 via-transparent to-black/20 pointer-events-none" />

          {/* Hero Content Header */}
          <div className="relative z-10 max-w-2xl space-y-6">
            <div className="inline-flex items-center gap-2 rounded-full bg-white/20 backdrop-blur-md px-3.5 py-1.5 text-xs font-semibold text-white border border-white/30 shadow-xs">
              <Sparkles className="h-3.5 w-3.5 text-amber-200" />
              <span>{t("landing.hero.badge")}</span>
            </div>

            <h1 className="text-4xl sm:text-6xl md:text-7xl font-bold tracking-tight leading-[1.08] text-white">
              {isAuthenticated && user?.name ? (
                <>
                  {t("landing.hero.welcomeBack")} <br className="hidden sm:inline" />
                  {user.name.split(" ")[0]}.
                </>
              ) : (
                <>
                  {t("landing.hero.headlineLine1")} <br className="hidden sm:inline" />
                  {t("landing.hero.headlineLine2")}
                </>
              )}
            </h1>

            <p className="text-pretty text-base sm:text-xl text-white/90 font-medium max-w-lg leading-relaxed">
              {isAuthenticated
                ? t("landing.hero.authSubtitle")
                : t("landing.hero.subtitle")}
            </p>

            <div className="flex flex-wrap items-center gap-4 pt-2">
              {isAuthenticated ? (
                <Button
                  asChild
                  size="lg"
                  className="rounded-full bg-black text-white hover:bg-black/80 px-8 py-6 text-base font-semibold shadow-lg gap-2 border border-white/10"
                >
                  <Link href="/ai-planner">
                    <span>{t("landing.hero.planNextTrip")}</span>
                    <Sparkles className="h-4 w-4" />
                  </Link>
                </Button>
              ) : (
                <Button
                  size="lg"
                  onClick={() => onOpenAuthModal?.("signup")}
                  className="rounded-full bg-black text-white hover:bg-black/80 px-8 py-6 text-base font-semibold shadow-lg gap-2 border border-white/10"
                >
                  <span>{t("landing.hero.startTrip")}</span>
                  <Sparkles className="h-4 w-4" />
                </Button>
              )}
              <Button
                variant="outline"
                size="lg"
                onClick={() => onOpenAuthModal?.("signin")}
                className="rounded-full bg-white/15 backdrop-blur-md border-white/30 text-white hover:bg-white/25 px-6 py-6 text-base font-semibold gap-2"
              >
                <div className="flex h-7 w-7 items-center justify-center rounded-full bg-white text-black">
                  <Play className="h-3.5 w-3.5 fill-current ml-0.5" />
                </div>
                <span>{t("landing.hero.playVideo")}</span>
              </Button>
            </div>
          </div>

          {/* Floating UI Elements Showcase */}
          <div className="relative md:absolute bottom-6 right-6 md:bottom-10 md:right-10 z-10 mt-8 md:mt-0 flex flex-col sm:flex-row items-end sm:items-center gap-4 pointer-events-auto">
            {/* AI Prompt Floating Pill */}
            <div
              onClick={() => onOpenAuthModal?.("signin", "/ai-planner")}
              className="rounded-2xl bg-white/90 backdrop-blur-md p-3.5 text-black shadow-xl border border-white/40 flex items-center gap-3 max-w-xs animate-bounce-subtle cursor-pointer hover:bg-white transition-colors"
            >
              <Avatar className="h-9 w-9 shrink-0">
                <AvatarFallback className="bg-primary text-primary-foreground text-xs font-bold">
                  AI
                </AvatarFallback>
              </Avatar>
              <div className="text-xs">
                <p className="font-bold text-foreground">
                  {t("landing.hero.aiPillTitle")}
                </p>
                <p className="text-muted-foreground line-clamp-1">
                  {t("landing.hero.aiPillPrompt", { city: cityLabel })}
                </p>
              </div>
            </div>

            {/* Place Card Floating Badge */}
            {isLoading ? (
              <div className="rounded-2xl bg-black/80 backdrop-blur-md p-3 text-white shadow-2xl border border-white/20 flex items-center gap-3 min-w-[220px]">
                <Skeleton className="h-12 w-12 rounded-xl bg-white/20 shrink-0" />
                <div className="space-y-1.5 flex-1">
                  <Skeleton className="h-3.5 w-28 bg-white/20" />
                  <Skeleton className="h-3 w-20 bg-white/15" />
                </div>
              </div>
            ) : heroPlace ? (
              <div
                onClick={() => onSelectPlace?.(heroPlace)}
                className="rounded-2xl bg-black/80 backdrop-blur-md p-3 text-white shadow-2xl border border-white/20 flex items-center gap-3 cursor-pointer hover:bg-black/90 transition-colors max-w-xs"
              >
                <div className="relative h-12 w-12 rounded-xl overflow-hidden shrink-0 bg-white/10">
                  {heroPhotoUrl && failedSrc !== heroPhotoUrl ? (
                    <Image
                      src={heroPhotoUrl}
                      alt={heroPlace.name}
                      fill
                      unoptimized
                      sizes="48px"
                      onError={() => setFailedSrc(heroPhotoUrl)}
                      className="object-cover"
                    />
                  ) : (
                    <PlacePhotoFallback
                      primaryType={heroPlace.primaryType}
                      categories={heroPlace.categories}
                      variant="compact"
                    />
                  )}
                </div>
                <div className="text-xs pr-2 min-w-0">
                  <div className="flex items-center gap-1 font-bold truncate">
                    <span className="truncate">
                      {heroPlace.city
                        ? `${heroPlace.name}, ${heroPlace.city}`
                        : heroPlace.name}
                    </span>
                  </div>
                  {typeof heroPlace.rating === "number" && heroPlace.rating > 0 && (
                  <div className="flex items-center gap-1 text-micro text-amber-300 mt-0.5">
                    <Star className="h-3 w-3 fill-current shrink-0" />
                    <span>
                      {heroPlace.rating.toFixed(1)}
                      {typeof heroPlace.userRatingCount === "number" &&
                      heroPlace.userRatingCount > 0
                        ? ` (${heroPlace.userRatingCount.toLocaleString()} ${t("landing.hero.reviewsLabel")})`
                        : ""}
                    </span>
                  </div>
                  )}
                </div>
                <Heart className="h-4 w-4 text-red-400 fill-current ml-1 shrink-0" />
              </div>
            ) : null}
          </div>
        </div>
      </div>
    </section>
  );
}
