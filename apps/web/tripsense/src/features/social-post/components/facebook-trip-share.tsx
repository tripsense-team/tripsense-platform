"use client";

import { ExternalLink } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { facebookShareUrl, type ShareCandidate } from "../utils/facebook-share";

interface FacebookTripShareProps {
  post: ShareCandidate;
  className?: string;
}

export function FacebookTripShare({ post, className }: FacebookTripShareProps) {
  const { t } = useTranslation();
  const href = facebookShareUrl(post);
  if (!href) return null;

  return (
    <Button
      asChild
      variant="outline"
      size="sm"
      className={cn("rounded-full text-primary", className)}
    >
      <a href={href} target="_blank" rel="noopener noreferrer">
        <ExternalLink aria-hidden="true" className="size-4" />
        {t("social.shareOnFacebook")}
      </a>
    </Button>
  );
}
