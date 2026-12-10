"use client";

import Link from "next/link";
import { Globe, Share2, MessageCircle } from "lucide-react";
import { TripSenseLogoMark } from "@/components/shared/logo";
import { siteConfig } from "@/config/site";
import { useTranslation } from "@/i18n";

export function LandingFooter() {
  const { t } = useTranslation();

  return (
    <footer className="w-full border-t border-border bg-card text-card-foreground transition-colors">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 py-12 md:py-16">
        <div className="grid grid-cols-1 md:grid-cols-4 gap-8 md:gap-12">
          {/* Brand Column */}
          <div className="space-y-4 md:col-span-1">
            <Link
              href="/"
              className="flex items-center gap-2.5 font-bold text-xl tracking-tight text-foreground"
            >
              <TripSenseLogoMark className="h-8 w-8" />
              <span>{siteConfig.name}</span>
            </Link>
            <p className="text-sm text-muted-foreground leading-relaxed">
              {t("landing.footer.brandDesc")}
            </p>
            <div className="flex items-center gap-3 pt-2">
              <Link
                href="#"
                className="h-10 w-10 rounded-full bg-muted flex items-center justify-center text-muted-foreground hover:text-foreground hover:bg-muted/80 transition-colors"
              >
                <Globe className="h-5 w-5" />
              </Link>
              <Link
                href="#"
                className="h-10 w-10 rounded-full bg-muted flex items-center justify-center text-muted-foreground hover:text-foreground hover:bg-muted/80 transition-colors"
              >
                <Share2 className="h-5 w-5" />
              </Link>
              <Link
                href="#"
                className="h-10 w-10 rounded-full bg-muted flex items-center justify-center text-muted-foreground hover:text-foreground hover:bg-muted/80 transition-colors"
              >
                <MessageCircle className="h-5 w-5" />
              </Link>
            </div>
          </div>

          {/* Product Links */}
          <div className="space-y-3">
            <h4 className="text-xs font-semibold text-foreground uppercase tracking-wider">
              {t("landing.footer.product")}
            </h4>
            <ul className="space-y-2 text-sm text-muted-foreground">
              <li>
                <Link
                  href="/explore"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.explorePlaces")}
                </Link>
              </li>
              <li>
                <Link
                  href="/ai-planner"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.aiPlanner")}
                </Link>
              </li>
              <li>
                <Link
                  href="/trips"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.tripManager")}
                </Link>
              </li>
              <li>
                <Link
                  href="/collections"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.curatedCollections")}
                </Link>
              </li>
            </ul>
          </div>

          {/* Company Links */}
          <div className="space-y-3">
            <h4 className="text-xs font-semibold text-foreground uppercase tracking-wider">
              {t("landing.footer.company")}
            </h4>
            <ul className="space-y-2 text-sm text-muted-foreground">
              <li>
                <Link
                  href="#about"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.aboutUs")}
                </Link>
              </li>
              <li>
                <Link
                  href="#careers"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.careers")}
                </Link>
              </li>
              <li>
                <Link
                  href="#blog"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.travelBlog")}
                </Link>
              </li>
              <li>
                <Link
                  href="#press"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.pressMedia")}
                </Link>
              </li>
            </ul>
          </div>

          {/* Legal Links */}
          <div className="space-y-3">
            <h4 className="text-xs font-semibold text-foreground uppercase tracking-wider">
              {t("landing.footer.legal")}
            </h4>
            <ul className="space-y-2 text-sm text-muted-foreground">
              <li>
                <Link
                  href="#privacy"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.privacyPolicy")}
                </Link>
              </li>
              <li>
                <Link
                  href="#terms"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.termsOfService")}
                </Link>
              </li>
              <li>
                <Link
                  href="#security"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.security")}
                </Link>
              </li>
              <li>
                <Link
                  href="#cookies"
                  className="hover:text-foreground transition-colors"
                >
                  {t("landing.footer.cookiePreferences")}
                </Link>
              </li>
            </ul>
          </div>
        </div>

        {/* Bottom Bar */}
        <div className="mt-12 pt-8 border-t border-border/60 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-muted-foreground">
          <p>{t("landing.footer.copyright", { year: new Date().getFullYear() })}</p>
          <p className="flex items-center gap-1">
            <span>{t("landing.footer.poweredBy")}</span>
          </p>
        </div>
      </div>
    </footer>
  );
}
