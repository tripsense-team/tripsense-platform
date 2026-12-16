"use client";

import Image from "next/image";
import { Sparkles } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";

interface LandingFinalCtaProps {
  onOpenAuthModal?: (mode: "signin" | "signup", returnUrl?: string) => void;
}

export function LandingFinalCta({ onOpenAuthModal }: LandingFinalCtaProps) {
  const { t } = useTranslation();

  return (
    <section className="pb-16 md:pb-24">
      <div className="container max-w-[1400px] mx-auto px-3 sm:px-6">
        <div className="relative overflow-hidden rounded-3xl bg-neutral-900 text-white min-h-[420px] flex flex-col items-center text-center px-6 pt-16 pb-44 md:pt-20 md:pb-52">
          <Image
            src="/images/danang-dragon-bridge-sunset.webp"
            alt={t("landing.finalCta.imageAlt")}
            fill
            sizes="(min-width: 1400px) 1400px, 100vw"
            className="object-cover object-center"
          />
          <div className="absolute inset-0 bg-gradient-to-b from-black/40 via-black/10 to-transparent" />
          <div className="relative space-y-5 max-w-2xl">
            <h2 className="text-3xl sm:text-5xl font-bold tracking-tight text-balance">{t("landing.finalCta.title")}</h2>
            <p className="text-pretty text-base sm:text-lg text-white/80">
              {t("landing.finalCta.subtitle")}
            </p>
            <Button
              size="lg"
              onClick={() => onOpenAuthModal?.("signup", "/ai-planner")}
              className="rounded-full bg-black text-white hover:bg-black/80 px-8 py-6 text-base font-semibold shadow-lg gap-2 border border-white/20"
            >
              <span>{t("landing.finalCta.cta")}</span>
              <Sparkles className="h-4 w-4" />
            </Button>
          </div>
        </div>
      </div>
    </section>
  );
}
