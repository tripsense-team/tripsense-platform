"use client";

import {
  Calendar,
  Map,
  Users,
  RefreshCw,
  Compass,
  Bookmark,
} from "lucide-react";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { useTranslation } from "@/i18n";

const features = [
  {
    icon: Calendar,
    titleKey: "landing.features.items.smartItinerariesTitle",
    descriptionKey: "landing.features.items.smartItinerariesDesc",
  },
  {
    icon: Map,
    titleKey: "landing.features.items.interactiveMapTitle",
    descriptionKey: "landing.features.items.interactiveMapDesc",
  },
  {
    icon: Users,
    titleKey: "landing.features.items.groupCollaborationTitle",
    descriptionKey: "landing.features.items.groupCollaborationDesc",
  },
  {
    icon: RefreshCw,
    titleKey: "landing.features.items.realtimeSyncTitle",
    descriptionKey: "landing.features.items.realtimeSyncDesc",
  },
  {
    icon: Compass,
    titleKey: "landing.features.items.aiRecommendationsTitle",
    descriptionKey: "landing.features.items.aiRecommendationsDesc",
  },
  {
    icon: Bookmark,
    titleKey: "landing.features.items.customCollectionsTitle",
    descriptionKey: "landing.features.items.customCollectionsDesc",
  },
];

export function LandingFeaturesGrid() {
  const { t } = useTranslation();

  return (
    <section id="features" className="py-16 md:py-24 bg-background">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 space-y-12">
        <div className="text-center max-w-3xl mx-auto space-y-4">
          <Badge
            variant="outline"
            className="px-3.5 py-1 text-xs font-semibold rounded-full border-border"
          >
            {t("landing.features.badge")}
          </Badge>
          <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground">
            {t("landing.features.title")}
          </h2>
          <p className="text-pretty text-base sm:text-lg text-muted-foreground">
            {t("landing.features.subtitle")}
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
          {features.map((feat) => {
            const Icon = feat.icon;
            return (
              <Card
                key={feat.titleKey}
                className="p-6 rounded-2xl border border-border bg-card shadow-2xs hover:shadow-md transition-all space-y-3"
              >
                <div className="p-3 w-fit rounded-xl bg-primary/10 text-primary">
                  <Icon className="h-6 w-6" />
                </div>
                <h3 className="text-balance font-bold text-lg text-foreground">
                  {t(feat.titleKey)}
                </h3>
                <p className="text-pretty text-sm text-muted-foreground leading-relaxed">
                  {t(feat.descriptionKey)}
                </p>
              </Card>
            );
          })}
        </div>
      </div>
    </section>
  );
}
