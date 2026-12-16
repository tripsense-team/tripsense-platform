"use client";

import * as React from "react";
import Image from "next/image";
import { useRouter } from "next/navigation";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  Camera,
  Loader2,
  MessageSquare,
  Star,
  X,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogTitle,
} from "@/components/ui/dialog";
import { Textarea } from "@/components/ui/textarea";
import { ConfirmationDialog, EmptyState, ResponsiveDialog } from "@/components/shared";
import { ReportPostDialog } from "@/features/social-post/components/report-post-dialog";
import { useAuthStore } from "@/features/auth";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { CommunityReviewCard } from "./community-review-card";
import {
  createCommunityReview,
  deleteCommunityReview,
  getCommunityReviews,
  setCommunityReviewHelpful,
  updateCommunityReview,
  uploadCommunityReviewPhoto,
} from "../services/community-reviews-api";
import type {
  CommunityReview,
  CommunityReviewMedia,
  ReviewCompanionType,
  ReviewHighlight,
} from "../types";

const COMPANION_TYPES: ReviewCompanionType[] = [
  "SOLO",
  "COUPLE",
  "FAMILY",
  "FRIENDS",
  "BUSINESS",
];

const HIGHLIGHT_TAGS: ReviewHighlight[] = [
  "CLEAN",
  "GREAT_LOCATION",
  "GOOD_VALUE",
  "FRIENDLY_STAFF",
  "SCENIC",
  "GOOD_FOOD",
  "QUIET",
  "FAMILY_FRIENDLY",
];

const MAX_HIGHLIGHTS = 5;
const MAX_PHOTOS = 4;

const reviewKey = (placeRef: string) => ["community-reviews", placeRef] as const;

export interface CommunityReviewsSectionProps {
  placeRef: string;
  placeName: string;
  editorTriggerRef?: React.MutableRefObject<(() => void) | null>;
  onOwnReviewChange?: (hasOwnReview: boolean) => void;
}

export function CommunityReviewsSection({
  placeRef,
  placeName,
  editorTriggerRef,
  onOwnReviewChange,
}: CommunityReviewsSectionProps) {
  const { t, locale } = useTranslation();
  const router = useRouter();
  const authenticated = useAuthStore((state) => state.isAuthenticated);
  const currentUserId = useAuthStore((state) => state.user?.id ?? null);
  const hasAccessToken = useAuthStore((state) => Boolean(state.accessToken));
  const writesEnabled = process.env.NEXT_PUBLIC_COMMUNITY_REVIEW_WRITES_ENABLED !== "false";
  const queryClient = useQueryClient();

  const [pageSize, setPageSize] = React.useState(10);

  const [editing, setEditing] = React.useState<CommunityReview | null>(null);
  const [editorOpen, setEditorOpen] = React.useState(false);
  const [deleting, setDeleting] = React.useState<CommunityReview | null>(null);
  const [rating, setRating] = React.useState(5);
  const [content, setContent] = React.useState("");
  const [companionType, setCompanionType] = React.useState<ReviewCompanionType | null>(null);
  const [highlights, setHighlights] = React.useState<ReviewHighlight[]>([]);
  const [photos, setPhotos] = React.useState<CommunityReviewMedia[]>([]);
  const [uploadingPhoto, setUploadingPhoto] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const [reportingReviewId, setReportingReviewId] = React.useState<string | null>(null);
  const [previewPhoto, setPreviewPhoto] = React.useState<CommunityReviewMedia | null>(null);
  const [helpfulBusyId, setHelpfulBusyId] = React.useState<string | null>(null);

  const fileInputRef = React.useRef<HTMLInputElement | null>(null);

  const query = useQuery({
    queryKey: [
      ...reviewKey(placeRef),
      currentUserId ?? "anon",
      hasAccessToken ? "token" : "public",
      pageSize,
    ],
    queryFn: () => getCommunityReviews(placeRef, 0, pageSize),
    enabled: !authenticated || hasAccessToken,
  });

  const isOwnedByViewer = React.useCallback(
    (review: CommunityReview | null | undefined): boolean =>
      Boolean(
        review &&
          currentUserId &&
          review.ownedByCurrentUser &&
          review.author.userId === currentUserId,
      ),
    [currentUserId],
  );

  const ownReview = React.useMemo(() => {
    const candidate =
      query.data?.currentUserReview ??
      query.data?.items.find((review) => isOwnedByViewer(review));
    return candidate && isOwnedByViewer(candidate) ? candidate : undefined;
  }, [query.data, isOwnedByViewer]);

  React.useEffect(() => {
    onOwnReviewChange?.(Boolean(ownReview));
  }, [ownReview, onOwnReviewChange]);

  const redirectToLogin = React.useCallback(() => {
    if (typeof window === "undefined") return;
    const returnTo = `${window.location.pathname}${window.location.search}`;
    router.push(`/login?redirect=${encodeURIComponent(returnTo)}`);
  }, [router]);

  const openEditor = React.useCallback(
    (review?: CommunityReview | null) => {
      if (!authenticated) {
        redirectToLogin();
        return;
      }
      setEditing(review ?? null);
      setRating(review?.rating ?? 5);
      setContent(review?.content ?? "");
      setCompanionType(review?.companionType ?? null);
      setHighlights(review?.highlights ? [...review.highlights] : []);
      setPhotos(review?.media ? [...review.media] : []);
      setError(null);
      setEditorOpen(true);
    },
    [authenticated, redirectToLogin],
  );

  React.useEffect(() => {
    if (!editorTriggerRef) return;
    editorTriggerRef.current = () => {
      if (writesEnabled) {
        openEditor(ownReview);
      }
    };
    return () => {
      editorTriggerRef.current = null;
    };
  }, [editorTriggerRef, writesEnabled, ownReview, openEditor]);

  const saveMutation = useMutation({
    mutationFn: () => {
      const payload = {
        rating,
        content,
        companionType,
        highlights,
        media: photos.map((item) => ({
          publicId: item.publicId,
          secureUrl: item.secureUrl,
          width: item.width ?? undefined,
          height: item.height ?? undefined,
        })),
      };
      return editing
        ? updateCommunityReview(editing.id, { ...payload, version: editing.version })
        : createCommunityReview(placeRef, payload);
    },
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: reviewKey(placeRef) });
      setEditorOpen(false);
    },
    onError: (value) => setError(getSafeErrorMessage(value, t("errors.generic"))),
  });

  const deleteMutation = useMutation({
    mutationFn: (reviewId: string) => deleteCommunityReview(reviewId),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: reviewKey(placeRef) });
      setDeleting(null);
    },
    onError: (value) => setError(getSafeErrorMessage(value, t("errors.generic"))),
  });

  const helpfulMutation = useMutation({
    mutationFn: ({ reviewId, helpful }: { reviewId: string; helpful: boolean }) =>
      setCommunityReviewHelpful(reviewId, helpful),
    onMutate: ({ reviewId }) => {
      setHelpfulBusyId(reviewId);
    },
    onSettled: () => {
      setHelpfulBusyId(null);
    },
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: reviewKey(placeRef) });
    },
  });

  const handleToggleHelpful = (review: CommunityReview) => {
    if (!authenticated) {
      redirectToLogin();
      return;
    }
    helpfulMutation.mutate({
      reviewId: review.id,
      helpful: !review.markedHelpfulByCurrentUser,
    });
  };

  const handleSelectHighlight = (tag: ReviewHighlight) => {
    setHighlights((prev) => {
      if (prev.includes(tag)) {
        return prev.filter((item) => item !== tag);
      }
      if (prev.length >= MAX_HIGHLIGHTS) {
        return prev;
      }
      return [...prev, tag];
    });
  };

  const handleUploadFiles = async (event: React.ChangeEvent<HTMLInputElement>) => {
    const files = Array.from(event.target.files ?? []);
    event.target.value = "";
    if (files.length === 0) return;

    const remainingSlots = MAX_PHOTOS - photos.length;
    const selected = files.slice(0, remainingSlots);
    if (selected.length === 0) return;

    setError(null);
    setUploadingPhoto(true);
    try {
      for (const file of selected) {
        const uploaded = await uploadCommunityReviewPhoto(file);
        setPhotos((prev) => [...prev, uploaded]);
      }
    } catch (uploadErr) {
      if (uploadErr instanceof Error && uploadErr.message === "UNSUPPORTED_IMAGE_TYPE") {
        setError(t("places.reviewPhotoInvalidType"));
      } else if (uploadErr instanceof Error && uploadErr.message === "IMAGE_TOO_LARGE") {
        setError(t("places.reviewPhotoTooLarge"));
      } else {
        setError(getSafeErrorMessage(uploadErr, t("places.reviewPhotoUploadFailed")));
      }
    } finally {
      setUploadingPhoto(false);
    }
  };

  if (query.isLoading || (authenticated && !hasAccessToken && !query.isError)) {
    return (
      <div id="community-reviews-section" className="flex justify-center py-8">
        <Loader2 className="h-5 w-5 animate-spin text-primary" />
      </div>
    );
  }

  if (query.isError || !query.data) {
    return (
      <div id="community-reviews-section">
        <EmptyState
          icon={MessageSquare}
          title={t("places.communityReviewsUnavailable")}
          action={
            <Button variant="outline" onClick={() => query.refetch()}>
              {t("common.retry")}
            </Button>
          }
        />
      </div>
    );
  }

  const summary = query.data.summary;
  const otherReviews = ownReview
    ? query.data.items.filter((item) => item.id !== ownReview.id)
    : query.data.items;

  return (
    <section
      id="community-reviews-section"
      className="space-y-4"
      aria-labelledby="community-reviews-heading"
    >
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h4 id="community-reviews-heading" className="text-base font-bold text-foreground">
            {t("places.communityReviews")}
          </h4>
          {summary.reviewCount > 0 && (
            <div className="mt-1 flex items-center gap-1.5 text-sm text-muted-foreground">
              <Star className="h-4 w-4 fill-amber-400 text-amber-400" />
              <span className="font-semibold text-foreground">
                {summary.averageRating.toFixed(1)}
              </span>
              <span>{t("places.reviewsCount", { count: summary.reviewCount })}</span>
            </div>
          )}
        </div>

        {writesEnabled && (
          <Button size="sm" variant="outline" onClick={() => openEditor(ownReview)}>
            {ownReview ? t("places.editReview") : `+ ${t("places.addReview")}`}
          </Button>
        )}
      </div>

      {/* Pinned Own Review */}
      {ownReview && (
        <CommunityReviewCard
          review={ownReview}
          locale={locale}
          referenceTimeMs={query.dataUpdatedAt}
          writesEnabled={writesEnabled}
          authenticated={authenticated}
          isOwnPinned
          helpfulPending={helpfulBusyId === ownReview.id}
          onEdit={openEditor}
          onDelete={setDeleting}
          onToggleHelpful={handleToggleHelpful}
          onReport={setReportingReviewId}
          onPreviewPhoto={setPreviewPhoto}
        />
      )}

      {/* Review List or Empty State */}
      {!ownReview && otherReviews.length === 0 ? (
        <EmptyState
          icon={MessageSquare}
          title={t("places.noCommunityReviews")}
          description={t("places.noCommunityReviewsDescription", { place: placeName })}
          action={
            writesEnabled ? (
              <Button variant="outline" size="sm" onClick={() => openEditor(null)}>
                + {t("places.addReview")}
              </Button>
            ) : undefined
          }
        />
      ) : (
        <div className="space-y-3">
          {otherReviews.map((review) => {
            const safeReview = isOwnedByViewer(review)
              ? review
              : { ...review, ownedByCurrentUser: false };
            return (
              <CommunityReviewCard
                key={review.id}
                review={safeReview}
                locale={locale}
                referenceTimeMs={query.dataUpdatedAt}
                writesEnabled={writesEnabled}
                authenticated={authenticated}
                helpfulPending={helpfulBusyId === review.id}
                onEdit={openEditor}
                onDelete={setDeleting}
                onToggleHelpful={handleToggleHelpful}
                onReport={setReportingReviewId}
                onPreviewPhoto={setPreviewPhoto}
              />
            );
          })}
        </div>
      )}

      {query.data.totalElements > query.data.items.length && (
        <Button
          variant="outline"
          className="w-full"
          onClick={() => setPageSize((value) => value + 10)}
        >
          {t("common.loadMore")}
        </Button>
      )}

      {/* Write / Edit Review Dialog */}
      <ResponsiveDialog
        open={editorOpen}
        onOpenChange={setEditorOpen}
        title={editing ? t("places.editReview") : t("places.addReview")}
        description={placeName}
      >
        <div className="space-y-4" aria-live="polite">
          {/* Star selector */}
          <div className="space-y-1.5">
            <span className="text-xs font-semibold text-foreground">
              {t("places.reviewRating")}
            </span>
            <div className="flex gap-1" role="radiogroup" aria-label={t("places.reviewRating")}>
              {Array.from({ length: 5 }, (_, index) => index + 1).map((value) => (
                <button
                  key={value}
                  type="button"
                  role="radio"
                  aria-checked={rating === value}
                  onClick={() => setRating(value)}
                  className="rounded-lg p-1 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring cursor-pointer"
                >
                  <Star
                    className={cn(
                      "h-7 w-7",
                      value <= rating
                        ? "fill-amber-400 text-amber-400"
                        : "text-muted-foreground/30",
                    )}
                  />
                </button>
              ))}
            </div>
          </div>

          {/* Companion selector */}
          <div className="space-y-1.5">
            <span className="text-xs font-semibold text-foreground">
              {t("places.reviewCompanionLabel")}
            </span>
            <div className="flex flex-wrap gap-1.5">
              {COMPANION_TYPES.map((item) => {
                const selected = companionType === item;
                return (
                  <button
                    key={item}
                    type="button"
                    onClick={() => setCompanionType(selected ? null : item)}
                    className={cn(
                      "rounded-full border px-3 py-1 text-xs font-medium transition-colors cursor-pointer",
                      selected
                        ? "bg-primary text-primary-foreground border-primary"
                        : "bg-background text-foreground/80 border-border hover:bg-muted",
                    )}
                  >
                    {t(`places.reviewCompanion.${item}`)}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Highlights selector */}
          <div className="space-y-1.5">
            <span className="text-xs font-semibold text-foreground">
              {t("places.reviewHighlightsLabel")}
            </span>
            <div className="flex flex-wrap gap-1.5">
              {HIGHLIGHT_TAGS.map((tag) => {
                const selected = highlights.includes(tag);
                const disabled = !selected && highlights.length >= MAX_HIGHLIGHTS;
                return (
                  <button
                    key={tag}
                    type="button"
                    disabled={disabled}
                    onClick={() => handleSelectHighlight(tag)}
                    className={cn(
                      "rounded-full border px-3 py-1 text-xs font-medium transition-colors",
                      selected
                        ? "bg-primary/15 text-primary border-primary/50 cursor-pointer"
                        : disabled
                        ? "opacity-40 cursor-not-allowed bg-muted border-border"
                        : "bg-background text-foreground/80 border-border hover:bg-muted cursor-pointer",
                    )}
                  >
                    {t(`places.reviewHighlight.${tag}`)}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Textarea */}
          <div className="space-y-1">
            <Textarea
              value={content}
              onChange={(event) => setContent(event.target.value)}
              minLength={10}
              maxLength={2000}
              rows={5}
              placeholder={t("places.reviewPlaceholder")}
            />
            <div className="flex justify-between text-xs text-muted-foreground">
              <span>{t("places.reviewMinimum")}</span>
              <span>{content.length}/2000</span>
            </div>
          </div>

          {/* Photos Upload */}
          <div className="space-y-2">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold text-foreground">
                {t("places.reviewPhotosLabel")} ({photos.length}/{MAX_PHOTOS})
              </span>
              {photos.length < MAX_PHOTOS && (
                <>
                  <input
                    ref={fileInputRef}
                    type="file"
                    accept="image/jpeg,image/png,image/webp,image/avif"
                    multiple
                    onChange={handleUploadFiles}
                    className="hidden"
                  />
                  <Button
                    type="button"
                    size="xs"
                    variant="outline"
                    disabled={uploadingPhoto}
                    onClick={() => fileInputRef.current?.click()}
                  >
                    {uploadingPhoto ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : (
                      <Camera className="h-3.5 w-3.5" />
                    )}
                    <span>{t("places.addReviewPhoto")}</span>
                  </Button>
                </>
              )}
            </div>

            {photos.length > 0 && (
              <div className="grid grid-cols-4 gap-2">
                {photos.map((photo, index) => (
                  <div
                    key={photo.publicId || index}
                    className="relative aspect-square overflow-hidden rounded-xl border border-border bg-muted"
                  >
                    <Image
                      src={photo.secureUrl}
                      alt={t("places.reviewPhotoAlt", {
                        author: placeName,
                        index: index + 1,
                      })}
                      fill
                      unoptimized
                      className="object-cover"
                    />
                    <button
                      type="button"
                      onClick={() =>
                        setPhotos((prev) => prev.filter((_, idx) => idx !== index))
                      }
                      aria-label={t("places.removeReviewPhoto")}
                      className="absolute right-1 top-1 rounded-full bg-black/70 p-1 text-white hover:bg-black cursor-pointer"
                    >
                      <X className="h-3 w-3" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>

          {error && <p className="text-sm text-destructive">{error}</p>}

          <div className="flex justify-end gap-2 border-t border-border pt-4">
            <Button variant="outline" onClick={() => setEditorOpen(false)}>
              {t("common.cancel")}
            </Button>
            <Button
              loading={saveMutation.isPending}
              disabled={uploadingPhoto || content.trim().length < 10}
              onClick={() => saveMutation.mutate()}
            >
              {t("common.save")}
            </Button>
          </div>
        </div>
      </ResponsiveDialog>

      {/* Delete Confirmation */}
      <ConfirmationDialog
        open={deleting !== null}
        onOpenChange={(open) => !open && setDeleting(null)}
        title={t("places.deleteReview")}
        description={t("places.deleteReviewDescription")}
        confirmText={t("common.delete")}
        cancelText={t("common.cancel")}
        variant="destructive"
        loading={deleteMutation.isPending}
        onConfirm={() =>
          deleting ? deleteMutation.mutateAsync(deleting.id) : Promise.resolve()
        }
      />

      {/* Photo Lightbox */}
      <Dialog open={previewPhoto !== null} onOpenChange={(open) => !open && setPreviewPhoto(null)}>
        <DialogContent className="max-w-2xl p-2 sm:p-4">
          <DialogTitle className="sr-only">{t("places.reviewPhotosLabel")}</DialogTitle>
          {previewPhoto && (
            <div className="relative aspect-[4/3] w-full overflow-hidden rounded-xl bg-black/5">
              <Image
                src={previewPhoto.secureUrl}
                alt={placeName}
                fill
                unoptimized
                className="object-contain"
              />
            </div>
          )}
        </DialogContent>
      </Dialog>

      {/* Abuse Report Dialog */}
      <ReportPostDialog
        reviewId={reportingReviewId || undefined}
        open={reportingReviewId !== null}
        onOpenChange={(open) => !open && setReportingReviewId(null)}
      />
    </section>
  );
}
