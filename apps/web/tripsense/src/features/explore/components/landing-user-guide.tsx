"use client";

import * as React from "react";
import {
  UserPlus,
  Compass,
  Sparkles,
  Users,
  ChevronDown,
  ArrowRight,
  HelpCircle,
  Building2,
  Utensils,
  Car,
  ShieldCheck,
  TrendingUp,
  Store,
  Award,
} from "lucide-react";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";

interface LandingUserGuideProps {
  onOpenAuthModal?: (mode: "signin" | "signup", returnUrl?: string) => void;
}

const GUIDE_STEPS = [
  {
    key: "step1",
    icon: UserPlus,
    accentClass: "bg-amber-500/10 text-amber-600 dark:text-amber-400",
  },
  {
    key: "step2",
    icon: Compass,
    accentClass: "bg-sky-500/10 text-sky-600 dark:text-sky-400",
  },
  {
    key: "step3",
    icon: Sparkles,
    accentClass: "bg-primary/10 text-primary",
  },
  {
    key: "step4",
    icon: Users,
    accentClass: "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400",
  },
] as const;

const FAQ_KEYS = ["q1", "q2", "q3", "q4"] as const;

const PARTNER_KINDS = [
  { key: "hotels", icon: Building2 },
  { key: "restaurants", icon: Utensils },
  { key: "rentals", icon: Car },
  { key: "guides", icon: Compass },
] as const;

const PARTNER_BENEFITS = [
  { key: "b1", icon: Sparkles },
  { key: "b2", icon: Store },
  { key: "b3", icon: TrendingUp },
  { key: "b4", icon: Award },
] as const;

export function LandingUserGuide({ onOpenAuthModal }: LandingUserGuideProps) {
  const { t } = useTranslation();
  const [openFaqKey, setOpenFaqKey] = React.useState<string>("q1");

  return (
    <section
      id="user-guide"
      className="py-16 md:py-24 bg-muted/30 border-y border-border/50"
    >
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 space-y-12">
        {/* Section Heading */}
        <div className="text-center max-w-3xl mx-auto space-y-4">
          <Badge
            variant="outline"
            className="px-3.5 py-1 text-xs font-semibold rounded-full border-border bg-background"
          >
            {t("landing.userGuide.badge")}
          </Badge>
          <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground">
            {t("landing.userGuide.title")}
          </h2>
          <p className="text-pretty text-base sm:text-lg text-muted-foreground">
            {t("landing.userGuide.subtitle")}
          </p>
        </div>

        {/* 4-Step Quick-Start Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
          {GUIDE_STEPS.map((step) => {
            const Icon = step.icon;
            return (
              <Card
                key={step.key}
                className="p-6 rounded-2xl border border-border bg-card shadow-2xs hover:shadow-md transition-all flex flex-col justify-between gap-4"
              >
                <div className="space-y-4">
                  <div className="flex items-center justify-between gap-2">
                    <div
                      className={cn(
                        "h-11 w-11 rounded-xl flex items-center justify-center shrink-0",
                        step.accentClass,
                      )}
                    >
                      <Icon className="h-5 w-5" />
                    </div>
                    <Badge
                      variant="secondary"
                      className="text-xs font-semibold rounded-full px-2.5 py-0.5"
                    >
                      {t(`landing.userGuide.steps.${step.key}.label`)}
                    </Badge>
                  </div>

                  <div className="space-y-2">
                    <h3 className="text-balance font-bold text-lg text-foreground leading-snug">
                      {t(`landing.userGuide.steps.${step.key}.title`)}
                    </h3>
                    <p className="text-pretty text-sm text-muted-foreground leading-relaxed">
                      {t(`landing.userGuide.steps.${step.key}.desc`)}
                    </p>
                  </div>
                </div>

                <div className="pt-3 border-t border-border/60">
                  <span className="text-xs font-semibold text-primary">
                    {t(`landing.userGuide.steps.${step.key}.highlight`)}
                  </span>
                </div>
              </Card>
            );
          })}
        </div>

        {/* Quick FAQ & CTA */}
        <div className="max-w-4xl mx-auto space-y-6">
          <div className="flex items-center justify-center gap-2 text-sm font-bold text-foreground">
            <HelpCircle className="h-4 w-4 text-primary" />
            <h3>{t("landing.userGuide.faqTitle")}</h3>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            {FAQ_KEYS.map((faqKey) => {
              const isOpen = openFaqKey === faqKey;
              return (
                <Card
                  key={faqKey}
                  className="rounded-xl border border-border bg-card overflow-hidden"
                >
                  <button
                    type="button"
                    aria-expanded={isOpen}
                    onClick={() => setOpenFaqKey(isOpen ? "" : faqKey)}
                    className="w-full p-4 text-left flex items-start justify-between gap-3 hover:bg-muted/40 transition-colors"
                  >
                    <span className="text-sm font-semibold text-foreground leading-snug">
                      {t(`landing.userGuide.faq.${faqKey}.q`)}
                    </span>
                    <ChevronDown
                      className={cn(
                        "h-4 w-4 text-muted-foreground shrink-0 mt-0.5 transition-transform duration-200",
                        isOpen && "rotate-180 text-primary",
                      )}
                    />
                  </button>
                  {isOpen && (
                    <div className="px-4 pb-4 text-sm text-muted-foreground leading-relaxed border-t border-border/50 pt-3">
                      {t(`landing.userGuide.faq.${faqKey}.a`)}
                    </div>
                  )}
                </Card>
              );
            })}
          </div>

          <div className="flex justify-center pt-2">
            <Button
              size="lg"
              onClick={() => onOpenAuthModal?.("signup", "/ai-planner")}
              className="rounded-full px-8 py-6 text-base font-semibold gap-2 shadow-sm"
            >
              <span>{t("landing.userGuide.cta")}</span>
              <ArrowRight className="h-4 w-4" />
            </Button>
          </div>
        </div>

        {/* Partner Program Promotion Block */}
        <Card className="p-6 sm:p-8 rounded-3xl border border-primary/20 bg-gradient-to-br from-primary/5 via-card to-background shadow-sm space-y-6">
          <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
            <div className="space-y-3 max-w-2xl">
              <Badge
                variant="secondary"
                className="px-3 py-1 text-xs font-semibold rounded-full gap-1.5 w-fit"
              >
                <ShieldCheck className="h-3.5 w-3.5 text-primary" />
                <span>{t("landing.userGuide.partner.badge")}</span>
              </Badge>
              <h3 className="text-balance text-2xl sm:text-3xl font-bold tracking-tight text-foreground">
                {t("landing.userGuide.partner.title")}
              </h3>
              <p className="text-pretty text-sm sm:text-base text-muted-foreground leading-relaxed">
                {t("landing.userGuide.partner.subtitle")}
              </p>

              <div className="flex flex-wrap items-center gap-2 pt-1">
                {PARTNER_KINDS.map((kind) => {
                  const KindIcon = kind.icon;
                  return (
                    <Badge
                      key={kind.key}
                      variant="outline"
                      className="rounded-full px-3 py-1 text-xs font-medium bg-background/80 gap-1.5"
                    >
                      <KindIcon className="h-3.5 w-3.5 text-primary" />
                      <span>{t(`landing.userGuide.partner.kinds.${kind.key}`)}</span>
                    </Badge>
                  );
                })}
              </div>
            </div>

            <Button
              size="lg"
              onClick={() => onOpenAuthModal?.("signup", "/partner")}
              className="rounded-full px-7 py-6 text-base font-semibold gap-2 shrink-0 w-fit"
            >
              <span>{t("landing.userGuide.partner.cta")}</span>
              <ArrowRight className="h-4 w-4" />
            </Button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 pt-2">
            {PARTNER_BENEFITS.map((benefit) => {
              const BenefitIcon = benefit.icon;
              return (
                <div
                  key={benefit.key}
                  className="p-4 rounded-2xl border border-border/70 bg-background/80 space-y-2"
                >
                  <div className="flex items-center gap-2">
                    <div className="h-8 w-8 rounded-lg bg-primary/10 text-primary flex items-center justify-center shrink-0">
                      <BenefitIcon className="h-4 w-4" />
                    </div>
                    <h4 className="font-bold text-sm text-foreground leading-snug">
                      {t(`landing.userGuide.partner.benefits.${benefit.key}Title`)}
                    </h4>
                  </div>
                  <p className="text-pretty text-xs text-muted-foreground leading-relaxed">
                    {t(`landing.userGuide.partner.benefits.${benefit.key}Desc`)}
                  </p>
                </div>
              );
            })}
          </div>
        </Card>
      </div>
    </section>
  );
}

