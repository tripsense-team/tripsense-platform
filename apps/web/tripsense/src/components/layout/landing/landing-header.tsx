"use client";

import Link from "next/link";
import { Sparkles, Menu } from "lucide-react";
import { Button } from "@/components/ui/button";
import { TripSenseLogoMark } from "@/components/shared/logo";
import {
  Sheet,
  SheetContent,
  SheetHeader,
  SheetTitle,
  SheetTrigger,
} from "@/components/ui/sheet";
import { LanguageSwitcher } from "@/components/shared/language-switcher";
import { useTranslation } from "@/i18n";
import { siteConfig } from "@/config/site";
import { useAuth } from "@/features/auth";
import { UserMenu } from "../user/user-menu";

export interface LandingHeaderProps {
  onOpenAuthModal?: (mode: "signin" | "signup") => void;
}

export function LandingHeader({ onOpenAuthModal }: LandingHeaderProps) {
  const { t } = useTranslation();
  const { isAuthenticated, user } = useAuth();

  return (
    <header className="sticky top-0 z-50 w-full border-b border-border/40 bg-background/80 backdrop-blur-md supports-[backdrop-filter]:bg-background/60 transition-all">
      <div className="container max-w-7xl mx-auto flex h-16 items-center justify-between px-4 sm:px-6">
        <Link
          href={isAuthenticated ? "/?home=1" : "/"}
          className="flex items-center gap-2.5 text-section-title text-foreground hover:opacity-90 transition-opacity"
        >
          <TripSenseLogoMark className="h-8 w-8" />
          <span>{siteConfig.name}</span>
        </Link>

        <nav className="hidden xl:flex items-center gap-6 whitespace-nowrap text-control text-muted-foreground">
          <Link
            href="#how-it-works"
            className="hover:text-foreground transition-colors"
          >
            {t("nav.howItWorks")}
          </Link>
          <Link
            href="#user-guide"
            className="hover:text-foreground transition-colors"
          >
            {t("nav.userGuide")}
          </Link>
          <Link
            href="#explore"
            className="hover:text-foreground transition-colors"
          >
            {t("nav.explore")}
          </Link>
          <Link
            href="#ai-assistant"
            className="hover:text-foreground transition-colors"
          >
            {t("nav.aiAssistant")}
          </Link>
          <Link
            href="#features"
            className="hover:text-foreground transition-colors"
          >
            {t("nav.features")}
          </Link>
        </nav>

        <div className="hidden xl:flex items-center gap-3">
          <LanguageSwitcher />
          {isAuthenticated ? (
            <>
              <Button
                asChild
                size="sm"
                className="rounded-full gap-2 shadow-sm font-medium"
              >
                <Link href="/ai-planner">
                  <Sparkles className="h-4 w-4" />
                  <span>{t("nav.startTrip")}</span>
                </Link>
              </Button>
              <UserMenu />
            </>
          ) : (
            <>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => onOpenAuthModal?.("signin")}
                className="font-medium"
              >
                {t("auth.login")}
              </Button>
              <Button
                size="sm"
                onClick={() => onOpenAuthModal?.("signup")}
                className="rounded-full gap-2 shadow-sm font-medium"
              >
                <Sparkles className="h-4 w-4" />
                <span>{t("nav.startTrip")}</span>
              </Button>
            </>
          )}
        </div>

        <div className="xl:hidden flex items-center gap-2">
          <LanguageSwitcher variant="compact" />
          <Sheet>
            <SheetTrigger asChild>
              <Button variant="ghost" size="icon">
                <Menu />
                <span className="sr-only">{t("nav.toggleNavigation")}</span>
              </Button>
            </SheetTrigger>
            <SheetContent side="right" className="w-80">
              <SheetHeader className="text-left pb-4 border-b border-border">
                <SheetTitle className="flex items-center gap-2.5 text-lg font-bold">
                  <TripSenseLogoMark className="h-7 w-7" />
                  <span>{siteConfig.name}</span>
                </SheetTitle>
              </SheetHeader>
              <div className="flex flex-col gap-4 mt-6">
                <Link
                  href="#how-it-works"
                  className="text-control text-muted-foreground hover:text-foreground"
                >
                  {t("nav.howItWorks")}
                </Link>
                <Link
                  href="#user-guide"
                  className="text-control text-muted-foreground hover:text-foreground"
                >
                  {t("nav.userGuide")}
                </Link>
                <Link
                  href="#explore"
                  className="text-control text-muted-foreground hover:text-foreground"
                >
                  {t("nav.explore")}
                </Link>
                <Link
                  href="#ai-assistant"
                  className="text-control text-muted-foreground hover:text-foreground"
                >
                  {t("nav.aiAssistant")}
                </Link>
                <Link
                  href="#features"
                  className="text-control text-muted-foreground hover:text-foreground"
                >
                  {t("nav.features")}
                </Link>
                <div className="pt-4 border-t border-border flex flex-col gap-3">
                  <div className="flex items-center justify-between py-1">
                    <span className="text-xs font-medium text-muted-foreground">
                      {t("common.language")}
                    </span>
                    <LanguageSwitcher variant="segmented" />
                  </div>
                  {isAuthenticated ? (
                    <div className="flex flex-col gap-2 pt-2">
                      <Button
                        asChild
                        className="w-full justify-center rounded-full gap-2"
                      >
                        <Link href="/ai-planner">
                          <Sparkles className="h-4 w-4" />
                          <span>{t("nav.startTrip")}</span>
                        </Link>
                      </Button>
                      <Button
                        asChild
                        variant="outline"
                        className="w-full justify-center"
                      >
                        <Link href="/profile">{t("nav.profile")}</Link>
                      </Button>
                    </div>
                  ) : (
                    <>
                      <Button
                        variant="outline"
                        onClick={() => onOpenAuthModal?.("signin")}
                        className="w-full justify-center"
                      >
                        {t("auth.login")}
                      </Button>
                      <Button
                        onClick={() => onOpenAuthModal?.("signup")}
                        className="w-full justify-center rounded-full gap-2"
                      >
                        <Sparkles className="h-4 w-4" />
                        <span>{t("nav.startTrip")}</span>
                      </Button>
                    </>
                  )}
                </div>
              </div>
            </SheetContent>
          </Sheet>
        </div>
      </div>
    </header>
  );
}
