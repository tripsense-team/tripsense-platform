"use client";

import Image from "next/image";
import { Flag, Pencil, Star, ThumbsUp, Trash2, Users } from "lucide-react";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import type { CommunityReview, CommunityReviewMedia } from "../types";

export interface CommunityReviewCardProps {
  review: CommunityReview;
  locale: string;
  referenceTimeMs: number;
  writesEnabled: boolean;
  authenticated: boolean;
  isOwnPinned?: boolean;
  helpfulPending?: boolean;
  onEdit: (review: CommunityReview) => void;
  onDelete: (review: CommunityReview) => void;
  onToggleHelpful: (review: CommunityReview) => void;
  onReport: (reviewId: string) => void;
  onPreviewPhoto: (photo: CommunityReviewMedia) => void;
}

function formatRelativeDay(createdAt: string, referenceTimeMs: number, locale: string): string {
  const diffDays = Math.round((new Date(createdAt).getTime() - referenceTimeMs) / 86_400_000);
  return new Intl.RelativeTimeFormat(locale, { numeric: "auto" }).format(
    Number.isFinite(diffDays) ? diffDays : 0,
    "day",
  );
}

export function CommunityReviewCard({
  review,
  locale,
  referenceTimeMs,
  writesEnabled,
  authenticated,
  isOwnPinned = false,
  helpfulPending = false,
  onEdit,
  onDelete,
  onToggleHelpful,
  onReport,
  onPreviewPhoto,
}: CommunityReviewCardProps) {
  const { t } = useTranslation();

  return (
    <article
      className={cn(
        "rounded-2xl border p-4 shadow-2xs transition-colors",
        isOwnPinned
          ? "border-primary/40 bg-primary/[0.03]"
          : "border-border bg-card",
      )}
    >
      <div className="flex items-start gap-3">
        <Avatar className="h-9 w-9 shrink-0">
          {review.author.avatarUrl && <AvatarImage src={review.author.avatarUrl} alt="" />}
          <AvatarFallback>{review.author.displayName.slice(0, 2).toUpperCase()}</AvatarFallback>
        </Avatar>

        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-start justify-between gap-2">
            <div className="min-w-0">
              <div className="flex flex-wrap items-center gap-1.5">
                <p className="truncate text-sm font-semibold text-foreground">
                  {review.author.displayName}
                </p>
                {isOwnPinned && (
                  <Badge variant="secondary" className="text-micro px-1.5 py-0 font-semibold">
                    {t("places.yourReview")}
                  </Badge>
                )}
                {review.companionType && (
                  <Badge
                    variant="outline"
                    className="text-micro px-1.5 py-0 font-medium inline-flex items-center gap-1 text-muted-foreground"
                  >
                    <Users className="h-3 w-3" />
                    <span>{t(`places.reviewCompanion.${review.companionType}`)}</span>
                  </Badge>
                )}
              </div>
              <p className="text-xs text-muted-foreground">
                {formatRelativeDay(review.createdAt, referenceTimeMs, locale)}
                {review.updatedAt !== review.createdAt ? ` · ${t("places.edited")}` : ""}
              </p>
            </div>

            <div
              className="flex items-center gap-0.5 shrink-0"
              aria-label={t("places.ratingOutOfFive", { rating: review.rating })}
            >
              {Array.from({ length: 5 }, (_, index) => (
                <Star
                  key={index}
                  className={cn(
                    "h-3.5 w-3.5",
                    index < review.rating
                      ? "fill-amber-400 text-amber-400"
                      : "text-muted-foreground/30",
                  )}
                />
              ))}
            </div>
          </div>

          <p className="mt-2 whitespace-pre-line text-sm leading-relaxed text-foreground/90">
            {review.content}
          </p>

          {review.highlights && review.highlights.length > 0 && (
            <div className="mt-2.5 flex flex-wrap gap-1.5">
              {review.highlights.map((tag) => (
                <span
                  key={tag}
                  className="inline-flex items-center rounded-full bg-muted/70 px-2.5 py-0.5 text-micro font-medium text-foreground/80 border border-border/50"
                >
                  {t(`places.reviewHighlight.${tag}`)}
                </span>
              ))}
            </div>
          )}

          {review.media && review.media.length > 0 && (
            <div className="mt-3 grid grid-cols-2 sm:grid-cols-4 gap-2">
              {review.media.map((photo, index) => (
                <button
                  key={photo.id ?? photo.publicId ?? index}
                  type="button"
                  onClick={() => onPreviewPhoto(photo)}
                  className="group relative aspect-square overflow-hidden rounded-xl border border-border/60 bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring cursor-pointer"
                  aria-label={t("places.viewReviewPhoto", { index: index + 1 })}
                >
                  <Image
                    src={photo.secureUrl}
                    alt={t("places.reviewPhotoAlt", {
                      author: review.author.displayName,
                      index: index + 1,
                    })}
                    fill
                    unoptimized
                    className="object-cover transition-transform duration-200 group-hover:scale-105"
                  />
                </button>
              ))}
            </div>
          )}

          <div className="mt-3 flex flex-wrap items-center gap-2">
            {review.ownedByCurrentUser ? (
              writesEnabled ? (
                <>
                  <Button size="xs" variant="ghost" onClick={() => onEdit(review)}>
                    <Pencil className="h-3.5 w-3.5" />
                    {t("common.edit")}
                  </Button>
                  <Button size="xs" variant="ghost" onClick={() => onDelete(review)}>
                    <Trash2 className="h-3.5 w-3.5" />
                    {t("common.delete")}
                  </Button>
                </>
              ) : null
            ) : (
              <>
                <Button
                  size="xs"
                  variant={review.markedHelpfulByCurrentUser ? "secondary" : "ghost"}
                  disabled={helpfulPending}
                  aria-pressed={review.markedHelpfulByCurrentUser}
                  onClick={() => onToggleHelpful(review)}
                  className={cn(
                    review.markedHelpfulByCurrentUser &&
                      "text-primary bg-primary/10 hover:bg-primary/15",
                  )}
                >
                  <ThumbsUp className="h-3.5 w-3.5" />
                  <span>{t("places.helpfulVote")}</span>
                  {review.helpfulCount > 0 && (
                    <span className="font-semibold">({review.helpfulCount})</span>
                  )}
                </Button>

                {authenticated && (
                  <Button size="xs" variant="ghost" onClick={() => onReport(review.id)}>
                    <Flag className="h-3.5 w-3.5 text-muted-foreground" />
                    <span className="text-muted-foreground">{t("social.report")}</span>
                  </Button>
                )}
              </>
            )}
          </div>
        </div>
      </div>
    </article>
  );
}

