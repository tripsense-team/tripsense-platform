"use client";

import { ExternalLink } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { facebookShareUrl, isPublicTripPost, publicPostUrl, type ShareCandidate } from "../utils/facebook-share";

interface FacebookTripShareProps {
  post: ShareCandidate;
  className?: string;
  showSetupHint?: boolean;
}

export function FacebookTripShare({
  post,
  className,
  showSetupHint = false,
}: FacebookTripShareProps) {
  const { t } = useTranslation();
  const href = facebookShareUrl(post);
  if (!href) {
    if (!showSetupHint || !isPublicTripPost(post) || publicPostUrl(post.id)) return null;
    return (
      <span className="order-last w-full text-xs leading-relaxed">
        {t("social.facebookPublicLinkRequired")}
      </span>
    );
  }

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
