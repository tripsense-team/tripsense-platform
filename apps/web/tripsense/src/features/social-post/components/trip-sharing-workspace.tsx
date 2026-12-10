"use client";

import * as React from "react";
import dynamic from "next/dynamic";
import Image from "next/image";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { CreateTripModal } from "@/components/chat/modals/create-trip-modal";
import {
  CalendarDays,
  Check,
  Compass,
  Eye,
  Globe2,
  Info,
  Link2,
  Lock,
  MapPin,
  MessageSquare,
  Plus,
  Route,
  Send,
  Share2,
  ShieldCheck,
  Radio,
  Trash2,
  Pencil,
  Users,
  X,
} from "lucide-react";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Textarea } from "@/components/ui/textarea";
import { EmptyState, ErrorState, LoadingState } from "@/components/shared";
import { ApiError } from "@/services/api-client";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { useTranslation } from "@/i18n";
import { useCollaborativeItinerarySync } from "@/features/trip-management/hooks";
import { socialPostRepository } from "@/features/social-post/services";
import { shouldUseUnoptimizedImage } from "@/features/social-post/hooks/use-shared-trip-cover-photo";
import { AddItemDialog, EditItemDialog } from "@/features/trip-management/components/trip-dialogs";
import { TripMembersDialog } from "@/features/trip-management/components/trip-members-dialog";
import { PendingInvitationsBanner } from "@/features/trip-management/components/pending-invitations-banner";
import { createItineraryItem, deleteItineraryItem, getItinerary, getTrip, listTrips, reorderItineraryItems, updateItineraryItem } from "@/features/trip-management/services/trip-management-api";
import type { CreateItineraryItemRequest, ItineraryDayResponse, ItineraryItemResponse, ItineraryResponse, TripResponse, UpdateItineraryItemRequest } from "@/features/trip-management/types";
import { countTripDays, coverImageForTrip, displayTripTitle, formatShortRange, titleCaseDestination, tripCoverOptions } from "@/features/trip-management/utils/format";
import { chainItineraryItemsTimes, chainItineraryResponse, formatDisplayTimeRange, itemDurationMinutes } from "@/features/trip-management/utils/time";
import { getPlaceDetails, searchPlaces } from "@/features/places/services/places-api";
import type { Place } from "@/features/places/types";
import { getPlacePhotoUrl } from "@/features/places/utils/place-photo";
import { ScheduleTripPlaceDialog, TripPlacePool } from "@/features/place-actions";
import type { TripPlace } from "@/features/place-actions";
import { setPendingAiPrompt } from "@/lib/pending-ai-prompt";
import { cn } from "@/lib/utils";

function MapLoadingFallback() {
  const { t } = useTranslation();
  return (
    <div className="flex h-80 items-center justify-center rounded-2xl border border-border bg-muted text-sm font-semibold text-muted-foreground">
      {t("common.loadingMap")}
    </div>
  );
}

const MapVinaContainer = dynamic(
  () => import("@/features/map/components/mapvina-container").then((mod) => mod.MapVinaContainer),
  {
    ssr: false,
    loading: () => <MapLoadingFallback />,
  }
);

type ShareWorkspaceVisibility = "PUBLIC" | "PRIVATE";

const visibilityOptions: Array<{
  value: ShareWorkspaceVisibility;
  titleKey: string;
  icon: React.ComponentType<{ className?: string }>;
  descriptionKey: string;
}> = [
  {
    value: "PUBLIC",
    titleKey: "trip.share.visibilityPublicTitle",
    icon: Globe2,
    descriptionKey: "trip.share.visibilityPublicDesc",
  },
  {
    value: "PRIVATE",
    titleKey: "trip.share.visibilityPrivateTitle",
    icon: Lock,
    descriptionKey: "trip.share.visibilityPrivateDesc",
  },
];

function initials(name?: string | null) {
  if (!name) return "U";
  const parts = name.trim().split(/\s+/);
  return parts.length === 1 ? parts[0].slice(0, 2).toUpperCase() : `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

function itineraryItemCount(itinerary: ItineraryResponse | null) {
  return itinerary?.days.reduce((total, day) => total + day.items.length, 0) ?? 0;
}

function tripPlaces(itinerary: ItineraryResponse | null): Place[] {
  if (!itinerary) return [];

  return itinerary.days.flatMap((day) =>
    day.items
      .filter((item) => item.latSnapshot != null && item.lngSnapshot != null)
      .map((item) => ({
        id: item.id,
        providerPlaceId: item.placeId || undefined,
        name: item.placeNameSnapshot || item.title,
        location: {
          lat: item.latSnapshot as number,
          lng: item.lngSnapshot as number,
        },
        address: item.placeAddressSnapshot || undefined,
        categories: [item.type.toLowerCase()],
        photos: [],
      }))
  );
}

function firstMapCenter(places: Place[]): [number, number] | undefined {
  const firstPlace = places.find((place) => place.location);
  return firstPlace?.location ? [firstPlace.location.lng, firstPlace.location.lat] : undefined;
}

function itineraryItems(itinerary: ItineraryResponse | null) {
  return itinerary?.days.flatMap((day) => day.items) ?? [];
}

function hashString(value: string): number {
  return [...value].reduce((sum, char) => sum + char.charCodeAt(0), 0);
}

function fallbackImageForItineraryItem(item: ItineraryItemResponse, trip: TripResponse): string {
  const seed = [trip.id, trip.destinationName, item.placeId, item.placeNameSnapshot, item.title, item.id].filter(Boolean).join("|");
  return tripCoverOptions[hashString(seed) % tripCoverOptions.length];
}

function newItemDraft(): CreateItineraryItemRequest {
  return {
    type: "ACTIVITY",
    title: "",
    startTime: "",
    endTime: "",
    durationMinutes: null,
    notes: "",
  };
}

function useResolvedTripPlaces(trip: TripResponse | null, itinerary: ItineraryResponse | null) {
  const [places, setPlaces] = React.useState<Place[]>([]);

  React.useEffect(() => {
    if (!trip || !itinerary) {
      return;
    }

    const currentTrip = trip;
    const controller = new AbortController();
    const items = itineraryItems(itinerary);
    const snapshotPlaces = tripPlaces(itinerary);
    const missingCoordinates = items.filter((item) => item.latSnapshot == null || item.lngSnapshot == null);

    async function resolvePlaces() {
      const resolved = await Promise.all(
        missingCoordinates.slice(0, 8).map(async (item) => {
          const query = [item.placeNameSnapshot || item.title, currentTrip.destinationName].filter(Boolean).join(", ");
          try {
            const response = await searchPlaces({ q: query, limit: 1, signal: controller.signal });
            return response.data[0] ?? null;
          } catch {
            return null;
          }
        })
      );

      if (!controller.signal.aborted) {
        setPlaces([...snapshotPlaces, ...resolved.filter((place): place is Place => Boolean(place?.location))]);
      }
    }

    void resolvePlaces();
    return () => controller.abort();
  }, [trip, itinerary]);

  return places;
}

function useItineraryItemPhotoCache(trip: TripResponse | null, itinerary: ItineraryResponse | null) {
  const [photoUrls, setPhotoUrls] = React.useState<Record<string, string>>({});
  const resolvedItemIdsRef = React.useRef<Set<string>>(new Set());

  React.useEffect(() => {
    if (!trip || !itinerary) {
      return;
    }

    const currentTrip = trip;
    const controller = new AbortController();
    const items = itineraryItems(itinerary).filter(
      (item) => item.placeRef || item.placeId || item.placeNameSnapshot || item.title
    );
    const missingItems = items.filter((item) => !resolvedItemIdsRef.current.has(item.id)).slice(0, 12);

    if (missingItems.length === 0) {
      return () => controller.abort();
    }

    missingItems.forEach((item) => resolvedItemIdsRef.current.add(item.id));

    async function resolvePhotos() {
      const resolvedEntries = await Promise.all(
        missingItems.map(async (item) => {
          try {
            let place: Place | null = null;
            const placeKey = item.placeRef?.trim() || item.placeId?.trim();

            if (placeKey) {
              const details = await getPlaceDetails(
                placeKey,
                item.placeNameSnapshot || item.title,
                item.latSnapshot ?? undefined,
                item.lngSnapshot ?? undefined,
                controller.signal
              );
              place = details.data;
            } else {
              const query = [item.placeNameSnapshot || item.title, currentTrip.destinationName].filter(Boolean).join(", ");
              const search = await searchPlaces({ q: query, limit: 1, signal: controller.signal });
              place = search.data[0] ?? null;
            }

            const photoUrl = place ? getPlacePhotoUrl(place) : null;
            return photoUrl ? ([item.id, photoUrl] as const) : null;
          } catch {
            return null;
          }
        })
      );

      if (controller.signal.aborted) return;

      const photoEntries = resolvedEntries.filter((entry): entry is readonly [string, string] => Boolean(entry));
      if (photoEntries.length === 0) return;

      setPhotoUrls((current) => {
        const next = { ...current };
        photoEntries.forEach(([itemId, photoUrl]) => {
          next[itemId] = photoUrl;
        });
        return next;
      });
    }

    void resolvePhotos();
    return () => controller.abort();
  }, [trip, itinerary]);

  return photoUrls;
}

interface TripSharingWorkspaceProps {
  initialTripId?: string;
}

export function TripSharingWorkspace({ initialTripId }: TripSharingWorkspaceProps = {}) {
  const router = useRouter();
  const user = useAuthStore((state) => state.user);
  const { t } = useTranslation();
  const tRef = React.useRef(t);
  React.useEffect(() => {
    tRef.current = t;
  }, [t]);
  const [trips, setTrips] = React.useState<TripResponse[]>([]);
  const [trip, setTrip] = React.useState<TripResponse | null>(null);
  const [itinerary, setItinerary] = React.useState<ItineraryResponse | null>(null);
  const [loading, setLoading] = React.useState(true);
  const [createTripOpen, setCreateTripOpen] = React.useState(false);
  const [switchingTripId, setSwitchingTripId] = React.useState<string | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [shareOpen, setShareOpen] = React.useState(false);
  const [membersDialogOpen, setMembersDialogOpen] = React.useState(false);
  const [visibilityOpen, setVisibilityOpen] = React.useState(false);
  const [removeOpen, setRemoveOpen] = React.useState(false);
  const [visibility, setVisibility] = React.useState<ShareWorkspaceVisibility>("PUBLIC");
  const [caption, setCaption] = React.useState("");
  const [publishedPostId, setPublishedPostId] = React.useState<string | null>(null);
  const [submittingShare, setSubmittingShare] = React.useState(false);
  const [shareError, setShareError] = React.useState<string | null>(null);
  const [feedbackMessage, setFeedbackMessage] = React.useState<string | null>(null);
  const [savingVisibility, setSavingVisibility] = React.useState(false);
  const [visibilityError, setVisibilityError] = React.useState<string | null>(null);
  const [removingShare, setRemovingShare] = React.useState(false);
  const [removeError, setRemoveError] = React.useState<string | null>(null);
  const [addItemDay, setAddItemDay] = React.useState<ItineraryDayResponse | null>(null);
  const [itemDraft, setItemDraft] = React.useState<CreateItineraryItemRequest>(() => newItemDraft());
  const [submittingItem, setSubmittingItem] = React.useState(false);
  const [itemError, setItemError] = React.useState<string | null>(null);
  const [submittingReorder, setSubmittingReorder] = React.useState(false);
  const [editingItem, setEditingItem] = React.useState<ItineraryItemResponse | null>(null);
  const [editItemDraft, setEditItemDraft] = React.useState<UpdateItineraryItemRequest | null>(null);
  const [submittingEdit, setSubmittingEdit] = React.useState(false);
  const [editItemError, setEditItemError] = React.useState<string | null>(null);
  const [schedulingPlace, setSchedulingPlace] = React.useState<TripPlace | null>(null);

  const places = useResolvedTripPlaces(trip, itinerary);
  const itemPhotoUrls = useItineraryItemPhotoCache(trip, itinerary);
  const visibilityLabel = t(
    visibilityOptions.find((option) => option.value === visibility)?.titleKey ??
      "trip.share.visibilityPublicTitle",
  );

  React.useEffect(() => {
    if (!feedbackMessage) return;

    const timeout = window.setTimeout(() => {
      setFeedbackMessage(null);
    }, 5000);

    return () => window.clearTimeout(timeout);
  }, [feedbackMessage]);

  const handleTripCreatedFromWorkspace = React.useCallback(
    (newTrip: TripResponse, prompt?: string) => {
      setCreateTripOpen(false);
      const defaultPrompt =
        prompt?.trim() ||
        t("trip.share.defaultAiPrompt", {
          destination: newTrip.destinationName,
          startDate: newTrip.startDate,
          endDate: newTrip.endDate,
        });
      setPendingAiPrompt(defaultPrompt, newTrip.id);
      router.push(`/ai-planner?tripId=${newTrip.id}`);
    },
    [router, t],
  );

  const loadTripDetails = React.useCallback(async (tripId: string) => {
    const [freshTrip, freshItinerary] = await Promise.all([getTrip(tripId), getItinerary(tripId)]);
    return { trip: freshTrip, itinerary: chainItineraryResponse(freshItinerary) };
  }, []);

  const activeTripId = trip?.id ?? null;
  const refreshCollaborativeItinerary = React.useCallback(async () => {
    if (!activeTripId) return;
    const freshItinerary = await getItinerary(activeTripId);
    setItinerary(chainItineraryResponse(freshItinerary));
    return freshItinerary.revision ?? 0;
  }, [activeTripId]);

  const collaborationConnection = useCollaborativeItinerarySync({
    tripId: activeTripId,
    revision: itinerary?.revision ?? 0,
    onRefresh: refreshCollaborativeItinerary,
    onMemberChange: () => {
      window.dispatchEvent(
        new CustomEvent("trip-collaboration:changed", {
          detail: { tripId: activeTripId },
        }),
      );
    },
  });

  const canEditItinerary = itinerary?.capabilities?.canEdit ?? false;
  const isOwner = Boolean(user?.id && trip?.ownerId === user.id);
  const canManageOwnedTrip = isOwner && !switchingTripId;

  const applyWorkspaceData = React.useCallback(async () => {
    const page = await listTrips({ size: 20 });
    const availableTrips = page.content;
    const firstTrip = availableTrips.find((candidate) => candidate.id === initialTripId) ?? availableTrips[0] ?? null;

    if (!firstTrip) {
      return { trips: availableTrips, trip: null, itinerary: null };
    }

    const details = await loadTripDetails(firstTrip.id);
    return { trips: availableTrips, ...details };
  }, [initialTripId, loadTripDetails]);

  const loadWorkspace = React.useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await applyWorkspaceData();
      setTrips(data.trips);
      setTrip(data.trip);
      setItinerary(data.itinerary);
    } catch (err) {
      setError(err instanceof Error ? err.message : tRef.current("trip.share.loadTripDataError"));
    } finally {
      setLoading(false);
    }
  }, [applyWorkspaceData]);

  React.useEffect(() => {
    let ignore = false;

    async function loadInitialWorkspace() {
      try {
        const data = await applyWorkspaceData();
        if (!ignore) {
          setTrips(data.trips);
          setTrip(data.trip);
          setItinerary(data.itinerary);
        }
      } catch (err) {
        if (!ignore) {
          setError(err instanceof Error ? err.message : tRef.current("trip.share.loadTripDataError"));
        }
      } finally {
        if (!ignore) {
          setLoading(false);
        }
      }
    }

    void loadInitialWorkspace();

    return () => {
      ignore = true;
    };
  }, [applyWorkspaceData]);

  React.useEffect(() => {
    let ignore = false;

    async function loadExistingShare() {
      if (!trip || !user?.id || !canManageOwnedTrip) {
        setPublishedPostId(null);
        return;
      }

      try {
        const userPosts = await socialPostRepository.getUserPosts(user.id, { page: 0, size: 100 });
        if (ignore) return;

        const existingShare = userPosts.items.find((post) => post.type === "TRIP_SHARE" && post.trip?.tripId === trip.id);
        setPublishedPostId(existingShare?.id ?? null);
        if (existingShare?.visibility) {
          setVisibility(existingShare.visibility === "PRIVATE" ? "PRIVATE" : "PUBLIC");
        }
      } catch {
        if (!ignore) {
          setPublishedPostId(null);
        }
      }
    }

    void loadExistingShare();

    return () => {
      ignore = true;
    };
  }, [trip, user?.id, canManageOwnedTrip]);

  async function refreshPublishedShare(tripId: string) {
    if (!user?.id) return null;

    const userPosts = await socialPostRepository.getUserPosts(user.id, { page: 0, size: 100 });
    const existingShare = userPosts.items.find((post) => post.type === "TRIP_SHARE" && post.trip?.tripId === tripId) ?? null;
    if (existingShare) {
      setPublishedPostId(existingShare.id);
      setVisibility(existingShare.visibility === "PRIVATE" ? "PRIVATE" : "PUBLIC");
    }
    return existingShare;
  }

  async function selectTrip(tripId: string) {
    if (tripId === trip?.id || switchingTripId || submittingShare || savingVisibility || removingShare) return;

    setShareOpen(false);
    setVisibilityOpen(false);
    setRemoveOpen(false);
    setSchedulingPlace(null);
    setCaption("");
    setVisibility("PUBLIC");
    setSwitchingTripId(tripId);
    setError(null);
    setShareError(null);
    setFeedbackMessage(null);
    setPublishedPostId(null);
    try {
      const data = await loadTripDetails(tripId);
      setTrip(data.trip);
      setItinerary(data.itinerary);
    } catch (err) {
      setError(err instanceof Error ? err.message : t("trip.share.loadSelectedTripError"));
    } finally {
      setSwitchingTripId(null);
    }
  }

  async function handleAddItem(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!trip || !addItemDay || !canEditItinerary) return;

    setSubmittingItem(true);
    setItemError(null);
    try {
      await createItineraryItem(trip.id, addItemDay.id, {
        ...itemDraft,
        startTime: itemDraft.startTime || null,
        endTime: itemDraft.endTime || null,
        durationMinutes: itemDurationMinutes(itemDraft),
        expectedTripRevision: itinerary?.revision,
      });
      const freshItinerary = await getItinerary(trip.id);
      setItinerary(freshItinerary);
      setFeedbackMessage(t("trip.share.addedToDayFeedback", { day: addItemDay.dayNumber }));
      setAddItemDay(null);
      setItemDraft(newItemDraft());
    } catch (err) {
      if (err instanceof ApiError && err.status === 409) {
        await refreshCollaborativeItinerary();
        setItemError(t("trip.collaborationConflict"));
      } else {
        setItemError(err instanceof Error ? err.message : t("trip.share.addPlaceError"));
      }
    } finally {
      setSubmittingItem(false);
    }
  }

  async function handleQuickAddItem(payload: CreateItineraryItemRequest) {
    if (!trip || !addItemDay || !canEditItinerary) return;

    setSubmittingItem(true);
    setItemError(null);
    try {
      await createItineraryItem(trip.id, addItemDay.id, {
        ...payload,
        startTime: payload.startTime || null,
        endTime: payload.endTime || null,
        durationMinutes: itemDurationMinutes(payload),
        expectedTripRevision: itinerary?.revision,
      });
      const freshItinerary = await getItinerary(trip.id);
      setItinerary(freshItinerary);
      setFeedbackMessage(t("trip.share.addedToDayFeedback", { day: addItemDay.dayNumber }));
      setAddItemDay(null);
      setItemDraft(newItemDraft());
    } catch (err) {
      if (err instanceof ApiError && err.status === 409) {
        await refreshCollaborativeItinerary();
        setItemError(t("trip.collaborationConflict"));
      } else {
        setItemError(err instanceof Error ? err.message : t("trip.share.addPlaceError"));
      }
    } finally {
      setSubmittingItem(false);
    }
  }

  async function handleReorderItems(day: ItineraryDayResponse, orderedItemIds: string[], retryOnConflict = true) {
    if (!trip || !canEditItinerary) return;

    const currentOrder = day.items.map((candidate) => candidate.id).join("|");
    const nextOrder = orderedItemIds.join("|");
    if (currentOrder === nextOrder) return;

    const itemMap = new Map(day.items.map((item) => [item.id, item]));
    const reorderedRaw = orderedItemIds
      .map((id) => itemMap.get(id))
      .filter((item): item is ItineraryItemResponse => Boolean(item));
    const optimisticItems = chainItineraryItemsTimes(reorderedRaw);

    setItinerary((current) =>
      current
        ? {
            ...current,
            days: current.days.map((candidate) =>
              candidate.id === day.id ? { ...candidate, items: optimisticItems } : candidate
            ),
          }
        : current
    );

    setSubmittingReorder(true);
    setError(null);
    try {
      const nextDay = await reorderItineraryItems(trip.id, day.id, {
        orderedItemIds,
        version: day.version,
        expectedTripRevision: itinerary?.revision,
      });
      const chainedDay = {
        ...nextDay,
        items: chainItineraryItemsTimes(nextDay.items),
      };

      setItinerary((current) =>
        current
          ? {
              ...current,
              days: current.days.map((candidate) => (candidate.id === chainedDay.id ? chainedDay : candidate)),
            }
          : current
      );
    } catch (err) {
      if (retryOnConflict && err instanceof ApiError && err.status === 409) {
        try {
          const freshItinerary = await getItinerary(trip.id);
          setItinerary(freshItinerary);
          const freshDay = freshItinerary.days.find((candidate) => candidate.id === day.id);
          if (freshDay) {
            await handleReorderItems(freshDay, orderedItemIds, false);
            return;
          }
        } catch (retryErr) {
          setError(retryErr instanceof Error ? retryErr.message : t("trip.share.reorderError"));
          return;
        }
      }
      setError(err instanceof Error ? err.message : t("trip.share.reorderError"));
    } finally {
      setSubmittingReorder(false);
    }
  }

  async function handleDeleteItem(item: ItineraryItemResponse) {
    if (!trip || !canEditItinerary) return;

    setItinerary((current) => {
      if (!current) return null;
      const updatedDays = current.days.map((d) => ({
        ...d,
        items: d.items.filter((it) => it.id !== item.id),
      }));
      return chainItineraryResponse({
        ...current,
        days: updatedDays,
      });
    });

    try {
      await deleteItineraryItem(trip.id, item.id, itinerary?.revision, item.version);
      const details = await loadTripDetails(trip.id);
      setItinerary(details.itinerary);
      setFeedbackMessage(t("trip.share.deletedItemFeedback"));
    } catch (err) {
      const details = await loadTripDetails(trip.id);
      setItinerary(details.itinerary);
      setError(err instanceof Error ? err.message : t("trip.share.deleteItemError"));
    }
  }

  function handleStartEditItem(item: ItineraryItemResponse) {
    if (!canEditItinerary) return;
    setEditItemError(null);
    setEditingItem(item);
    setEditItemDraft({
      placeId: item.placeId,
      type: item.type,
      title: item.title,
      startTime: item.startTime,
      endTime: item.endTime,
      durationMinutes: item.durationMinutes,
      status: item.status,
      notes: item.notes,
      version: item.version,
    });
  }

  async function handleUpdateItem(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!trip || !editingItem || !editItemDraft || !canEditItinerary) return;

    setSubmittingEdit(true);
    setEditItemError(null);
    try {
      const updatedPayload = {
        ...editItemDraft,
        title: editItemDraft.title?.trim() || editingItem.title,
        durationMinutes: itemDurationMinutes(editItemDraft),
        expectedTripRevision: itinerary?.revision,
      };

      setItinerary((current) => {
        if (!current) return null;
        return chainItineraryResponse({
          ...current,
          days: current.days.map((day) => ({
            ...day,
            items: day.items.map((it) =>
              it.id === editingItem.id ? { ...it, ...updatedPayload } : it
            ),
          })),
        });
      });

      await updateItineraryItem(trip.id, editingItem.id, updatedPayload);
      setEditingItem(null);
      setEditItemDraft(null);
      const details = await loadTripDetails(trip.id);
      setItinerary(details.itinerary);
      setFeedbackMessage(t("trip.itemUpdatedSuccess"));
    } catch (err) {
      const details = await loadTripDetails(trip.id);
      setItinerary(details.itinerary);
      setEditItemError(err instanceof Error ? err.message : t("trip.itemUpdateError"));
    } finally {
      setSubmittingEdit(false);
    }
  }

  async function publishTripShare() {
    if (!trip || !canManageOwnedTrip) return;

    setSubmittingShare(true);
    setShareError(null);
    try {
      const preview = await socialPostRepository.previewTripShare(trip.id);
      const created = await socialPostRepository.createTripShare(
        {
          tripId: trip.id,
          caption,
          visibility,
          expectedSnapshotFingerprint: preview.snapshotFingerprint,
          consentVersion: preview.consentVersion,
        },
        crypto.randomUUID()
      );
      setPublishedPostId(created.id);
      setFeedbackMessage(t("trip.share.postPublishedFeedback"));
      setShareOpen(false);
    } catch (err) {
      try {
        const existingShare = await refreshPublishedShare(trip.id);
        if (existingShare) {
          setFeedbackMessage(t("trip.share.alreadyPublishedFeedback"));
          setShareOpen(false);
          return;
        }
      } catch {
        // Keep the original share error visible if duplicate recovery cannot load.
      }
      setShareError(err instanceof Error ? err.message : t("trip.share.shareTripError"));
    } finally {
      setSubmittingShare(false);
    }
  }

  async function savePostVisibility() {
    if (!canManageOwnedTrip || !publishedPostId) {
      setVisibilityOpen(false);
      return;
    }

    setSavingVisibility(true);
    setVisibilityError(null);
    try {
      await socialPostRepository.updatePostVisibility(publishedPostId, visibility);
      setFeedbackMessage(t("trip.share.visibilityUpdatedFeedback", { visibility: visibilityLabel }));
      setVisibilityOpen(false);
    } catch (err) {
      setVisibilityError(err instanceof Error ? err.message : t("trip.share.updateVisibilityError"));
    } finally {
      setSavingVisibility(false);
    }
  }

  async function removeSharedPost() {
    if (!canManageOwnedTrip || !publishedPostId) {
      setRemoveOpen(false);
      return;
    }

    setRemovingShare(true);
    setRemoveError(null);
    try {
      await socialPostRepository.deletePost(publishedPostId);
      setPublishedPostId(null);
      setFeedbackMessage(t("trip.sharedPostRemoved"));
      setRemoveOpen(false);
    } catch (err) {
      setRemoveError(err instanceof Error ? err.message : t("common.unexpectedError"));
    } finally {
      setRemovingShare(false);
    }
  }

  if (loading) return <LoadingState className="min-h-screen" text={t("trip.loadingWorkspace")} />;
  if (error) return <ErrorState className="min-h-screen" message={error} onRetry={loadWorkspace} />;

  if (!trip) {
    return (
      <div className="min-h-screen">
        <PendingInvitationsBanner />
        <div className="flex min-h-[70vh] items-center justify-center p-8">
          <EmptyState
            icon={Compass}
            title={t("trip.noTrips")}
            description={t("trip.createEmptyShareDesc")}
            action={
              <Button onClick={() => setCreateTripOpen(true)} className="rounded-full">
                {t("trip.createTrip")}
              </Button>
            }
          />
        </div>
        <CreateTripModal
          isOpen={createTripOpen}
          onClose={() => setCreateTripOpen(false)}
          onTripCreated={handleTripCreatedFromWorkspace}
        />
      </div>
    );
  }

  return (
    <main className="min-h-screen bg-muted/30 pb-12">
      <PendingInvitationsBanner />
      {feedbackMessage && <WorkspaceNotification message={feedbackMessage} onDismiss={() => setFeedbackMessage(null)} />}

      <TripHero
        trip={trip}
        itinerary={itinerary}
        userName={user?.name}
        visibilityLabel={visibilityLabel}
        onShare={() => setShareOpen(true)}
        onAddPlace={() => setAddItemDay(itinerary?.days[0] ?? null)}
        onInvite={() => setMembersDialogOpen(true)}
        canEdit={canEditItinerary}
        canShare={canManageOwnedTrip}
        accessLabel={t(isOwner ? "trip.ownerView" : canEditItinerary ? "trip.editorView" : "trip.viewerView")}
        collaborationConnection={collaborationConnection}
        collaborationLabel={t(`trip.collaboration${collaborationConnection[0].toUpperCase()}${collaborationConnection.slice(1)}`)}
      />

      <section className="mx-auto grid w-full max-w-7xl gap-6 px-4 py-6 lg:grid-cols-[minmax(0,1fr)_24rem]">
        <div className="space-y-6">
          <TripSwitcher
            trips={trips}
            activeTripId={trip.id}
            switchingTripId={switchingTripId}
            onSelectTrip={selectTrip}
            onAddTrip={() => setCreateTripOpen(true)}
          />
          <div className="flex flex-wrap items-center gap-2 rounded-2xl border border-border bg-card p-2 shadow-xs">
            {[
              t("trip.tabItineraryList"),
              t("trip.tabExpensesSplits"),
              t("trip.tabNotesBookings"),
            ].map((tab, index) => (
              <Button key={tab} size="sm" variant={index === 0 ? "default" : "ghost"} className="rounded-full text-xs font-semibold">
                {tab}
              </Button>
            ))}
            <Badge variant="secondary" className="ml-auto rounded-full">
              {itineraryItemCount(itinerary)} {t("common.selected")}
            </Badge>
          </div>
          {canManageOwnedTrip && (
            <TripPlacePool
              tripId={trip.id}
              canEdit={canEditItinerary}
              onSchedule={setSchedulingPlace}
            />
          )}
          <ItineraryList
            trip={trip}
            itinerary={itinerary}
            itemPhotoUrls={itemPhotoUrls}
            submitting={submittingReorder}
            onAddItem={setAddItemDay}
            onReorderItems={handleReorderItems}
            onDeleteItem={handleDeleteItem}
            onEditItem={handleStartEditItem}
            canEdit={canEditItinerary}
          />
        </div>

        <aside className="space-y-5">
          <RouteMapCard places={places} budget={trip.budgetAmount} currency={trip.budgetCurrency} />
          {canManageOwnedTrip && (
            <CommunityPreviewCard
              trip={trip}
              itinerary={itinerary}
              caption={caption}
              publishedPostId={publishedPostId}
              onPublish={() => setShareOpen(true)}
              onOpenVisibility={() => setVisibilityOpen(true)}
              onRemove={() => setRemoveOpen(true)}
            />
          )}
        </aside>
      </section>

      {canManageOwnedTrip && <ShareTripDialog
        open={shareOpen}
        onOpenChange={setShareOpen}
        trip={trip}
        itinerary={itinerary}
        caption={caption}
        onCaptionChange={setCaption}
        visibility={visibility}
        onVisibilityChange={setVisibility}
        userName={user?.name}
        userEmail={user?.email}
        submitting={submittingShare}
        error={shareError}
        onPublish={publishTripShare}
      />}

      {canManageOwnedTrip && <VisibilityDialog
        open={visibilityOpen}
        onOpenChange={setVisibilityOpen}
        visibility={visibility}
        onVisibilityChange={setVisibility}
        publishedPostId={publishedPostId}
        saving={savingVisibility}
        error={visibilityError}
        onSave={savePostVisibility}
      />}
      {canManageOwnedTrip && <RemoveShareDialog
        open={removeOpen}
        onOpenChange={setRemoveOpen}
        tripTitle={displayTripTitle(trip)}
        publishedPostId={publishedPostId}
        removing={removingShare}
        error={removeError}
        onRemove={removeSharedPost}
      />}
      <AddItemDialog
        trip={trip}
        day={addItemDay}
        days={itinerary?.days ?? []}
        onSelectDay={setAddItemDay}
        draft={itemDraft}
        error={itemError}
        submitting={submittingItem}
        onOpenChange={(open) => {
          setAddItemDay(open ? addItemDay : null);
          if (!open) {
            setItemError(null);
            setItemDraft(newItemDraft());
          }
        }}
        onDraftChange={setItemDraft}
        onSubmit={handleAddItem}
        onQuickSubmit={handleQuickAddItem}
      />
      <EditItemDialog
        item={editingItem}
        draft={editItemDraft}
        error={editItemError}
        submitting={submittingEdit}
        onOpenChange={(open) => {
          if (!open) {
            setEditingItem(null);
            setEditItemDraft(null);
            setEditItemError(null);
          }
        }}
        onDraftChange={setEditItemDraft}
        onSubmit={handleUpdateItem}
      />
      {canManageOwnedTrip && <ScheduleTripPlaceDialog
        tripId={trip.id}
        place={schedulingPlace}
        days={itinerary?.days ?? []}
        expectedTripRevision={itinerary?.revision}
        onOpenChange={(open) => setSchedulingPlace(open ? schedulingPlace : null)}
        onScheduled={async () => {
          const freshItinerary = await getItinerary(trip.id);
          setItinerary(chainItineraryResponse(freshItinerary));
          setFeedbackMessage(t("trip.scheduledPlaceSuccess"));
        }}
      />}
      <TripMembersDialog
        tripId={trip.id}
        tripName={displayTripTitle(trip)}
        open={membersDialogOpen}
        onOpenChange={setMembersDialogOpen}
      />
      <CreateTripModal
        isOpen={createTripOpen}
        onClose={() => setCreateTripOpen(false)}
        onTripCreated={handleTripCreatedFromWorkspace}
      />
    </main>
  );
}

function WorkspaceNotification({ message, onDismiss }: { message: string; onDismiss: () => void }) {
  const { t } = useTranslation();
  return (
    <div
      role="status"
      aria-live="polite"
      className="fixed bottom-6 right-6 z-50 flex max-w-sm items-start gap-3 rounded-2xl border border-primary/20 bg-card p-4 text-card-foreground shadow-md"
    >
      <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-primary text-primary-foreground">
        <Check className="h-5 w-5" />
      </span>
      <div className="min-w-0 flex-1">
        <p className="text-sm font-bold">{t("trip.postPublished")}</p>
        <p className="mt-1 text-sm text-muted-foreground">{message}</p>
      </div>
      <Button variant="ghost" size="xs" className="w-8 px-0 rounded-full" onClick={onDismiss} aria-label={t("common.dismissNotification")}>
        <X />
      </Button>
    </div>
  );
}

function TripCover({ trip, className, priority = false }: { trip: TripResponse; className?: string; priority?: boolean }) {
  const defaultCover = coverImageForTrip({ ...trip, coverImageUrl: null });
  const preferredCover = coverImageForTrip(trip);
  const [failedUrl, setFailedUrl] = React.useState<string | null>(null);
  const coverImage = failedUrl === preferredCover ? defaultCover : preferredCover;

  return (
    <Image
      src={coverImage}
      alt={displayTripTitle(trip)}
      fill
      priority={priority}
      sizes="(max-width: 1024px) 100vw, 900px"
      unoptimized={shouldUseUnoptimizedImage(coverImage)}
      onError={() => {
        if (coverImage !== defaultCover) {
          setFailedUrl(preferredCover);
        }
      }}
      className={cn("object-cover", className)}
    />
  );
}

function TripHero({
  trip,
  itinerary,
  userName,
  visibilityLabel,
  onShare,
  onAddPlace,
  onInvite,
  canEdit,
  canShare,
  accessLabel,
  collaborationConnection,
  collaborationLabel,
}: {
  trip: TripResponse;
  itinerary: ItineraryResponse | null;
  userName?: string | null;
  visibilityLabel: string;
  onShare: () => void;
  onAddPlace: () => void;
  onInvite?: () => void;
  canEdit: boolean;
  canShare: boolean;
  accessLabel: string;
  collaborationConnection: "connecting" | "connected" | "reconnecting";
  collaborationLabel: string;
}) {
  const { t } = useTranslation();
  return (
    <section className="relative isolate overflow-hidden">
      <div className="absolute inset-0">
        <TripCover trip={trip} priority />
        <div className="absolute inset-0 bg-primary/70" />
        <div className="absolute inset-0 bg-gradient-to-t from-background via-background/25 to-transparent" />
      </div>
      <div className="relative mx-auto flex min-h-[22rem] max-w-7xl flex-col justify-end px-4 py-8 text-primary-foreground">
        <div className="mb-4 flex flex-wrap items-center gap-2">
          <Badge className="rounded-full bg-background text-foreground hover:bg-background">{t("trip.share.workspaceBadge")}</Badge>
          <Badge className="rounded-full bg-background/90 text-foreground hover:bg-background">
            <ShieldCheck className="mr-1 h-3 w-3" />
            {accessLabel}
          </Badge>
          <Badge className="rounded-full bg-primary text-primary-foreground">
            <Globe2 className="mr-1 h-3 w-3" />
            {visibilityLabel}
          </Badge>
          <Badge className="rounded-full bg-background/90 text-foreground hover:bg-background" role="status" aria-live="polite">
            <Radio className={cn("mr-1 h-3 w-3", collaborationConnection !== "connected" && "animate-pulse")} />
            {collaborationLabel}
          </Badge>
        </div>
        <p className="flex items-center gap-2 text-xs font-semibold uppercase tracking-normal">
          <MapPin className="h-3.5 w-3.5" />
          {titleCaseDestination(trip.destinationName)}
        </p>
        <div className="mt-2 flex flex-col gap-5 lg:flex-row lg:items-end lg:justify-between">
          <div>
            <h1 className="text-4xl font-bold tracking-normal sm:text-5xl">{displayTripTitle(trip)}</h1>
            <div className="mt-4 flex flex-wrap items-center gap-3 text-sm font-semibold">
              <span className="flex items-center gap-1.5"><CalendarDays className="h-4 w-4" /> {formatShortRange(trip.startDate, trip.endDate)}</span>
              <span>{t("trip.daysCount", { count: countTripDays(trip) })}</span>
              <span>{t("trip.curatedStopsCount", { count: itineraryItemCount(itinerary) })}</span>
              <span className="flex items-center gap-1.5"><Users className="h-4 w-4" /> {t("trip.travelerCountPill", { count: trip.travelerCount || 1 })}</span>
            </div>
          </div>
          <div className="flex flex-wrap gap-2 rounded-2xl border border-primary-foreground/20 bg-background/20 p-3 shadow-md backdrop-blur-md">
            {canShare && <Button onClick={onShare} className="rounded-full font-bold">
              <Share2 className="h-4 w-4" />
              {t("trip.shareTrip")}
            </Button>}
            <Button type="button" variant="secondary" className="rounded-full font-bold" onClick={onAddPlace} disabled={!canEdit || !itinerary?.days.length}>
              <Plus className="h-4 w-4" />
              {t("trip.addPlace")}
            </Button>
            <Button variant="secondary" className="rounded-full font-bold" onClick={onInvite}>
              <Users className="h-4 w-4" />
              {t("trip.members")}
            </Button>
            <Button variant="secondary" size="icon" className="rounded-full" aria-label={t("trip.copyTripLink")}>
              <Link2 className="h-4 w-4" />
            </Button>
          </div>
        </div>
        <div className="mt-5 flex -space-x-2">
          <Avatar className="h-8 w-8 border-2 border-background">
            <AvatarFallback>{initials(userName)}</AvatarFallback>
          </Avatar>
        </div>
      </div>
    </section>
  );
}

function TripSwitcher({
  trips,
  activeTripId,
  switchingTripId,
  onSelectTrip,
  onAddTrip,
}: {
  trips: TripResponse[];
  activeTripId: string;
  switchingTripId: string | null;
  onSelectTrip: (tripId: string) => void;
  onAddTrip: () => void;
}) {
  const { t } = useTranslation();
  if (trips.length === 0) return null;

  return (
    <section className="rounded-2xl border border-border bg-card p-4 shadow-xs">
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <div>
          <h2 className="text-sm font-bold uppercase tracking-normal text-muted-foreground">{t("trip.chooseTrip")}</h2>
          <p className="text-sm text-muted-foreground">{t("trip.share.loadedFromTrips")}</p>
        </div>
        <div className="flex items-center gap-2">
          <Button
            type="button"
            size="sm"
            variant="default"
            className="rounded-full text-xs font-bold gap-1 shadow-2xs cursor-pointer h-7 px-3"
            onClick={onAddTrip}
          >
            <Plus className="size-3.5" />
            <span>{t("trip.addTrip")}</span>
          </Button>
          <Badge variant="secondary" className="rounded-full">
            {trips.length}
          </Badge>
        </div>
      </div>
      <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        {trips.map((item) => {
          const selected = item.id === activeTripId;
          const switching = item.id === switchingTripId;

          return (
            <button
              key={item.id}
              type="button"
              onClick={() => onSelectTrip(item.id)}
              disabled={Boolean(switchingTripId)}
              className={cn(
                "group grid min-h-28 grid-cols-[7rem_minmax(0,1fr)] overflow-hidden rounded-xl border border-border bg-background text-left shadow-xs transition-all duration-200 hover:border-primary/50 hover:shadow-sm disabled:cursor-wait disabled:opacity-70",
                selected && "border-primary ring-2 ring-primary/15"
              )}
            >
              <div className="relative h-full min-h-28 bg-muted">
                <TripCover trip={item} />
              </div>
              <div className="min-w-0 p-3">
                <div className="mb-2 flex items-center justify-between gap-2">
                  <Badge variant={selected ? "default" : "secondary"} className="rounded-full text-micro">
                    {selected ? t("common.selected") : t("trip.share.myTripBadge")}
                  </Badge>
                  {switching && <span className="text-xs font-semibold text-muted-foreground">{t("common.loading")}</span>}
                </div>
                <p className="truncate text-sm font-bold text-foreground">{displayTripTitle(item)}</p>
                <p className="mt-1 truncate text-xs font-semibold text-muted-foreground">
                  {titleCaseDestination(item.destinationName)} · {formatShortRange(item.startDate, item.endDate)}
                </p>
              </div>
            </button>
          );
        })}
      </div>
    </section>
  );
}

function ItineraryList({
  trip,
  itinerary,
  itemPhotoUrls,
  submitting,
  onAddItem,
  onReorderItems,
  onDeleteItem,
  onEditItem,
  canEdit,
}: {
  trip: TripResponse;
  itinerary: ItineraryResponse | null;
  itemPhotoUrls: Record<string, string>;
  submitting: boolean;
  onAddItem: (day: ItineraryDayResponse) => void;
  onReorderItems: (day: ItineraryDayResponse, orderedItemIds: string[]) => Promise<void>;
  onDeleteItem?: (item: ItineraryItemResponse) => void;
  onEditItem?: (item: ItineraryItemResponse) => void;
  canEdit: boolean;
}) {
  const { t } = useTranslation();
  const [draggingItemId, setDraggingItemId] = React.useState<string | null>(null);
  const [dropTarget, setDropTarget] = React.useState<{ itemId: string; position: "before" | "after" } | null>(null);

  function updateDropTarget(event: React.DragEvent<HTMLElement>, itemId: string) {
    if (!draggingItemId || draggingItemId === itemId) return;

    const rect = event.currentTarget.getBoundingClientRect();
    const position = event.clientY < rect.top + rect.height / 2 ? "before" : "after";
    setDropTarget({ itemId, position });
  }

  async function handleItemDrop(day: ItineraryDayResponse, targetItemId: string) {
    if (!draggingItemId || draggingItemId === targetItemId || submitting) {
      setDraggingItemId(null);
      setDropTarget(null);
      return;
    }

    const draggedItem = day.items.find((item) => item.id === draggingItemId);
    const targetPosition = dropTarget?.itemId === targetItemId ? dropTarget.position : "before";
    if (!draggedItem) {
      setDraggingItemId(null);
      setDropTarget(null);
      return;
    }

    const reorderedItems = day.items.filter((item) => item.id !== draggingItemId);
    const targetIndex = reorderedItems.findIndex((item) => item.id === targetItemId);
    if (targetIndex < 0) {
      setDraggingItemId(null);
      setDropTarget(null);
      return;
    }

    const insertIndex = targetPosition === "after" ? targetIndex + 1 : targetIndex;
    reorderedItems.splice(insertIndex, 0, draggedItem);
    await onReorderItems(day, reorderedItems.map((item) => item.id));
    setDraggingItemId(null);
    setDropTarget(null);
  }

  if (!itinerary || itinerary.days.length === 0) {
    return <EmptyState icon={Route} title={t("trip.share.noItineraryTitle")} description={t("trip.share.noItineraryDesc")} />;
  }

  return (
    <div className="space-y-8">
      {itinerary.days.map((day) => (
        <section key={day.id} className="relative pl-8">
          <div className="absolute bottom-0 left-3 top-2 w-px bg-border" />
          <div className="mb-4 flex items-start justify-between gap-3">
            <div className="flex gap-3">
              <span className="relative z-10 flex h-8 w-8 items-center justify-center rounded-lg bg-primary text-xs font-bold text-primary-foreground">
                D{day.dayNumber}
              </span>
              <div>
                <h2 className="text-xl font-bold tracking-normal text-foreground">{t("trip.day", { number: day.dayNumber })}</h2>
                <p className="text-sm text-muted-foreground">{day.date}</p>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <Badge variant="secondary" className="rounded-full text-primary">{t("trip.share.stopsCount", { count: day.items.length })}</Badge>
              <Button type="button" size="sm" variant="outline" className="rounded-full" onClick={() => onAddItem(day)} disabled={!canEdit}>
                <Plus className="h-4 w-4" />
                {t("common.add")}
              </Button>
            </div>
          </div>
          <div className="space-y-4">
            {day.items.map((item) => (
              <ItineraryCard
                key={item.id}
                item={item}
                photoUrl={itemPhotoUrls[item.id] ?? fallbackImageForItineraryItem(item, trip)}
                dragging={draggingItemId === item.id}
                dropPosition={dropTarget?.itemId === item.id ? dropTarget.position : null}
                draggable={canEdit && !submitting}
                onDragStart={(event) => {
                  event.dataTransfer.effectAllowed = "move";
                  event.dataTransfer.setData("text/plain", item.id);
                  setDraggingItemId(item.id);
                }}
                onDragEnter={(event) => {
                  event.preventDefault();
                  updateDropTarget(event, item.id);
                }}
                onDragOver={(event) => {
                  event.preventDefault();
                  event.dataTransfer.dropEffect = "move";
                  updateDropTarget(event, item.id);
                }}
                onDragLeave={() => {
                  if (dropTarget?.itemId === item.id) setDropTarget(null);
                }}
                onDrop={(event) => {
                  event.preventDefault();
                  void handleItemDrop(day, item.id);
                }}
                onDragEnd={() => {
                  setDraggingItemId(null);
                  setDropTarget(null);
                }}
                onDelete={canEdit ? onDeleteItem : undefined}
                onEdit={canEdit ? onEditItem : undefined}
              />
            ))}
          </div>
        </section>
      ))}
    </div>
  );
}

interface ItineraryCardProps {
  item: ItineraryItemResponse;
  photoUrl?: string;
  dragging?: boolean;
  dropPosition?: "before" | "after" | null;
  draggable?: boolean;
  onDragStart?: (event: React.DragEvent<HTMLElement>) => void;
  onDragEnter?: (event: React.DragEvent<HTMLElement>) => void;
  onDragOver?: (event: React.DragEvent<HTMLElement>) => void;
  onDragLeave?: (event: React.DragEvent<HTMLElement>) => void;
  onDrop?: (event: React.DragEvent<HTMLElement>) => void;
  onDragEnd?: (event: React.DragEvent<HTMLElement>) => void;
  onDelete?: (item: ItineraryItemResponse) => void;
  onEdit?: (item: ItineraryItemResponse) => void;
}

function ItineraryCard({
  item,
  photoUrl,
  dragging,
  dropPosition,
  draggable,
  onDragStart,
  onDragEnter,
  onDragOver,
  onDragLeave,
  onDrop,
  onDragEnd,
  onDelete,
  onEdit,
}: ItineraryCardProps) {
  const { t } = useTranslation();
  return (
    <article
      draggable={draggable}
      onDragStart={onDragStart}
      onDragEnter={onDragEnter}
      onDragOver={onDragOver}
      onDragLeave={onDragLeave}
      onDrop={onDrop}
      onDragEnd={onDragEnd}
      className={cn(
        "relative rounded-2xl border border-border bg-card p-3 shadow-xs transition-all duration-200 cursor-grab active:cursor-grabbing group",
        dragging && "scale-[0.99] opacity-50",
        dropPosition === "before" && "ring-2 ring-ring ring-offset-2 ring-offset-background",
        dropPosition === "after" && "ring-2 ring-ring ring-offset-2 ring-offset-background"
      )}
    >
      <span className="absolute -left-[1.45rem] top-1/2 h-3 w-3 -translate-y-1/2 rounded-full bg-primary ring-4 ring-background" />
      <div className="grid gap-4 sm:grid-cols-[12rem_minmax(0,1fr)]">
        <div className="relative flex aspect-[16/10] items-center justify-center overflow-hidden rounded-xl bg-muted text-muted-foreground">
          {photoUrl ? (
            <Image
              src={photoUrl}
              alt={item.placeNameSnapshot || item.title}
              fill
              sizes="(max-width: 768px) 90vw, 192px"
              className="object-cover transition-transform duration-300 group-hover:scale-105"
            />
          ) : (
            <MapPin className="h-8 w-8" />
          )}
        </div>
        <div className="min-w-0">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <Badge
              variant="secondary"
              className={cn(
                "rounded-md text-primary transition-colors",
                onEdit && "cursor-pointer hover:bg-primary/20"
              )}
              onClick={(e) => {
                if (onEdit) {
                  e.stopPropagation();
                  onEdit(item);
                }
              }}
              title={onEdit ? t("trip.share.editTimeTooltip") : undefined}
            >
              {formatDisplayTimeRange(item.startTime, item.endTime) || item.type}
            </Badge>
            <div className="flex items-center gap-1.5">
              <span className="text-xs font-semibold text-muted-foreground">{item.status}</span>
              {onEdit && (
                <Button
                  type="button"
                  variant="ghost"
                  size="xs"
                  className="w-8 px-0 rounded-full text-muted-foreground hover:bg-muted hover:text-foreground transition-colors"
                  onClick={(e) => {
                    e.stopPropagation();
                    onEdit(item);
                  }}
                  title={t("trip.share.editStopTooltip")}
                  aria-label={t("trip.share.editStopAria")}
                >
                  <Pencil className="h-3.5 w-3.5" />
                </Button>
              )}
              {onDelete && (
                <Button
                  type="button"
                  variant="ghost"
                  size="xs"
                  className="w-8 px-0 rounded-full text-muted-foreground hover:bg-destructive/10 hover:text-destructive transition-colors"
                  onClick={(e) => {
                    e.stopPropagation();
                    onDelete(item);
                  }}
                  title={t("trip.share.deleteStopTooltip")}
                  aria-label={t("trip.share.deleteStopAria")}
                >
                  <Trash2 className="h-3.5 w-3.5" />
                </Button>
              )}
            </div>
          </div>
          <h3 className="mt-2 text-lg font-bold tracking-normal text-foreground">{item.title}</h3>
          <p className="mt-1 line-clamp-2 text-sm leading-relaxed text-muted-foreground">
            {item.placeNameSnapshot || item.placeAddressSnapshot || item.notes || t("trip.share.noAdditionalNotes")}
          </p>
          <div className="mt-3 flex items-center justify-between gap-3 text-xs font-bold">
            <span className="text-muted-foreground">{item.type}</span>
            <span>
              {item.durationMinutes
                ? t("trip.share.durationMinutes", { count: item.durationMinutes })
                : t("trip.share.noDuration")}
            </span>
          </div>
        </div>
      </div>
    </article>
  );
}

function RouteMapCard({ places, budget, currency }: { places: Place[]; budget: number | null; currency: string | null }) {
  const { t, locale } = useTranslation();
  const [selectedPlaceId, setSelectedPlaceId] = React.useState<string | null>(null);
  const center = firstMapCenter(places);

  return (
    <section className="rounded-2xl border border-border bg-card p-4 shadow-sm">
      <div className="flex items-center justify-between">
        <h2 className="flex items-center gap-2 text-lg font-bold tracking-normal">
          <Compass className="h-5 w-5 text-primary" />
          {t("trip.share.routeMapTitle")}
        </h2>
      </div>
      <div className="mt-4 overflow-hidden rounded-2xl">
        {places.length > 0 && center ? (
          <MapVinaContainer places={places} selectedPlaceId={selectedPlaceId} onSelectPlace={setSelectedPlaceId} center={center} zoom={12} className="h-80 w-full" />
        ) : (
          <div className="flex h-80 flex-col items-center justify-center rounded-2xl bg-muted p-6 text-center">
            <MapPin className="h-8 w-8 text-muted-foreground" />
            <p className="mt-3 text-sm font-semibold text-foreground">{t("trip.share.noMappedTitle")}</p>
            <p className="mt-1 text-sm text-muted-foreground">{t("trip.share.noMappedDesc")}</p>
          </div>
        )}
      </div>
      <div className="mt-4 grid grid-cols-2 gap-3">
        <Metric label={t("trip.budget")} value={budget ? `${budget.toLocaleString(locale === "vi" ? "vi-VN" : "en-US")} ${currency || ""}` : t("trip.share.notSet")} />
        <Metric label={t("trip.share.mappedStops")} value={String(places.length)} />
      </div>
    </section>
  );
}

function Metric({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-xl bg-muted p-3">
      <p className="text-xs font-bold uppercase text-muted-foreground">{label}</p>
      <p className="mt-1 text-base font-bold">{value}</p>
    </div>
  );
}

function CommunityPreviewCard({
  trip,
  itinerary,
  caption,
  publishedPostId,
  onPublish,
  onOpenVisibility,
  onRemove,
}: {
  trip: TripResponse;
  itinerary: ItineraryResponse | null;
  caption: string;
  publishedPostId: string | null;
  onPublish: () => void;
  onOpenVisibility: () => void;
  onRemove: () => void;
}) {
  const { t } = useTranslation();
  return (
    <section className="rounded-2xl border border-border bg-card p-4 shadow-sm">
      <div className="flex items-center justify-between gap-3">
        <h2 className="flex items-center gap-2 text-lg font-bold tracking-normal">
          <MessageSquare className="h-5 w-5 text-primary" />
          {t("trip.share.communityPreviewTitle")}
        </h2>
        <Badge className="rounded-full">{publishedPostId ? t("trip.share.published") : t("trip.share.ready")}</Badge>
      </div>
      <p className="mt-2 text-sm text-muted-foreground">{t("trip.share.communityPreviewDesc")}</p>
      <div className="mt-4 rounded-2xl bg-muted p-3">
        <div className="flex gap-3">
          <div className="relative h-16 w-16 shrink-0 overflow-hidden rounded-xl bg-card">
            <TripCover trip={trip} />
          </div>
          <div className="min-w-0 flex-1">
            <h3 className="truncate text-sm font-bold">{displayTripTitle(trip)}</h3>
            <p className="line-clamp-2 text-xs text-muted-foreground">{caption || `${t("trip.share.stopsCount", { count: itineraryItemCount(itinerary) })} · ${titleCaseDestination(trip.destinationName)}`}</p>
          </div>
          <Button onClick={onPublish} size="sm" className="rounded-full">{publishedPostId ? t("trip.share.manage") : t("trip.share.publish")}</Button>
        </div>
      </div>
      <div className="mt-3 flex flex-wrap gap-2">
        <Button variant="outline" size="sm" className="rounded-full" onClick={onOpenVisibility}>
          <Eye className="h-4 w-4" />
          {t("trip.share.visibilityButton")}
        </Button>
        <Button variant="outline" size="sm" className="rounded-full text-destructive hover:text-destructive" onClick={onRemove}>
          <Trash2 className="h-4 w-4" />
          {t("common.remove")}
        </Button>
      </div>
    </section>
  );
}

function ShareTripDialog({
  open,
  onOpenChange,
  trip,
  itinerary,
  caption,
  onCaptionChange,
  visibility,
  onVisibilityChange,
  userName,
  userEmail,
  submitting,
  error,
  onPublish,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  trip: TripResponse;
  itinerary: ItineraryResponse | null;
  caption: string;
  onCaptionChange: (value: string) => void;
  visibility: ShareWorkspaceVisibility;
  onVisibilityChange: (visibility: ShareWorkspaceVisibility) => void;
  userName?: string | null;
  userEmail?: string | null;
  submitting: boolean;
  error: string | null;
  onPublish: () => void;
}) {
  const { t } = useTranslation();
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-h-[92vh] max-w-3xl overflow-y-auto rounded-3xl p-0">
        <DialogHeader className="border-b border-border px-7 py-6">
          <DialogTitle className="flex items-center gap-3 text-2xl font-bold tracking-normal">
            <span className="flex h-10 w-10 items-center justify-center rounded-full bg-primary/10 text-primary">
              <Share2 className="h-5 w-5" />
            </span>
            {t("trip.share.dialogTitle")}
          </DialogTitle>
          <DialogDescription className="sr-only">{t("trip.share.dialogTitle")}</DialogDescription>
        </DialogHeader>

        <div className="space-y-7 px-7 py-6">
          {error && <ErrorState message={error} />}
          <div className="flex items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <Avatar className="h-14 w-14"><AvatarFallback className="bg-primary text-primary-foreground">{initials(userName)}</AvatarFallback></Avatar>
              <div>
                <h3 className="font-bold">{userName || t("common.guestUser")} <span className="font-medium text-muted-foreground">{userEmail || ""}</span></h3>
                <p className="text-sm font-semibold text-muted-foreground">{t("trip.share.postingAsAuthor")}</p>
              </div>
            </div>
            <Badge variant="secondary" className="rounded-full px-3 py-1">
              <ShieldCheck className="mr-1 h-4 w-4 text-primary" />
              {t("trip.share.tripOwner")}
            </Badge>
          </div>

          <section>
            <div className="mb-2 flex items-center justify-between text-sm font-bold uppercase tracking-normal">
              <span>{t("trip.share.captionLabel")} <span className="font-medium text-muted-foreground">{t("trip.share.optional")}</span></span>
              <span className={cn(caption.length > 300 ? "text-destructive" : "text-primary")}>{caption.length} / 300</span>
            </div>
            <div className="rounded-2xl bg-muted p-4">
              <Textarea
                value={caption}
                maxLength={300}
                onChange={(event) => onCaptionChange(event.target.value)}
                className="min-h-28 resize-none border-0 bg-transparent text-base shadow-none focus-visible:ring-0"
                placeholder={t("trip.share.captionPlaceholder")}
              />
            </div>
          </section>

          <TripArtifact trip={trip} itinerary={itinerary} />
          <VisibilityPicker visibility={visibility} onVisibilityChange={onVisibilityChange} />

          <section className="rounded-2xl bg-primary/10 p-4">
            <h3 className="flex items-center gap-2 text-sm font-bold uppercase tracking-normal text-primary">
              <Info className="h-5 w-5" />
              {t("trip.share.dataSourceTitle")}
            </h3>
            <p className="mt-2 text-sm text-foreground">{t("trip.share.dataSourceDesc")}</p>
          </section>
        </div>

        <footer className="flex flex-col gap-3 border-t border-border bg-muted/60 px-7 py-5 sm:flex-row sm:items-center sm:justify-between">
          <span className="text-sm font-bold text-muted-foreground">{t("trip.share.draftSavedLocally")}</span>
          <div className="flex justify-end gap-3">
            <Button variant="ghost" onClick={() => onOpenChange(false)}>{t("common.cancel")}</Button>
            <Button onClick={onPublish} disabled={submitting} className="rounded-xl px-6 font-bold">
              {submitting ? t("trip.share.sharing") : t("trip.share.sharePostButton")}
              <Send className="h-4 w-4" />
            </Button>
          </div>
        </footer>
      </DialogContent>
    </Dialog>
  );
}

function TripArtifact({ trip, itinerary }: { trip: TripResponse; itinerary: ItineraryResponse | null }) {
  const { t } = useTranslation();
  return (
    <section>
      <div className="mb-3 flex items-center justify-between gap-3">
        <h3 className="text-sm font-bold uppercase tracking-normal">{t("trip.share.attachedArtifact")}</h3>
        <Badge variant="secondary" className="rounded-full">
          <Lock className="mr-1 h-3.5 w-3.5" />
          {t("trip.share.readOnlySnapshot")}
        </Badge>
      </div>
      <div className="grid gap-4 rounded-2xl bg-muted p-4 sm:grid-cols-[13rem_minmax(0,1fr)]">
        <div className="relative aspect-[16/10] overflow-hidden rounded-xl bg-card">
          <TripCover trip={trip} />
        </div>
        <div className="min-w-0">
          <div className="flex flex-wrap gap-2">
            <Badge>{t("trip.share.itinerarySnapshot")}</Badge>
          </div>
          <h3 className="mt-3 text-3xl font-bold tracking-normal">{displayTripTitle(trip)}</h3>
          <p className="mt-2 flex items-center gap-2 text-muted-foreground"><MapPin className="h-4 w-4 text-primary" /> {titleCaseDestination(trip.destinationName)}</p>
          <div className="mt-3 flex flex-wrap gap-4 text-sm font-bold">
            <span>{formatShortRange(trip.startDate, trip.endDate)}</span>
            <span className="text-primary">{t("trip.daysCount", { count: countTripDays(trip) })}</span>
            <span>{t("chat.placeCards.countLabel", { count: itineraryItemCount(itinerary) })}</span>
          </div>
        </div>
      </div>
    </section>
  );
}

function VisibilityPicker({ visibility, onVisibilityChange }: { visibility: ShareWorkspaceVisibility; onVisibilityChange: (visibility: ShareWorkspaceVisibility) => void }) {
  const { t } = useTranslation();
  return (
    <section>
      <h3 className="text-sm font-bold uppercase tracking-normal">{t("trip.share.whoCanSeeTitle")}</h3>
      <p className="text-sm text-muted-foreground">{t("trip.share.whoCanSeeDesc")}</p>
      <div className="mt-4 grid gap-3 md:grid-cols-2">
        {visibilityOptions.map((option) => {
          const Icon = option.icon;
          const selected = visibility === option.value;
          return (
            <button
              key={option.value}
              type="button"
              onClick={() => onVisibilityChange(option.value)}
              className={cn("min-h-40 rounded-2xl border border-border bg-muted p-4 text-left transition-all duration-200", selected && "border-primary bg-primary/10 shadow-sm")}
            >
              <div className="flex items-center justify-between">
                <span className={cn("flex h-9 w-9 items-center justify-center rounded-full bg-background text-muted-foreground", selected && "bg-primary text-primary-foreground")}>
                  <Icon className="h-5 w-5" />
                </span>
                <span className={cn("flex h-7 w-7 items-center justify-center rounded-full bg-background", selected && "bg-primary text-primary-foreground")}>
                  {selected && <Check className="h-4 w-4" />}
                </span>
              </div>
              <h4 className="mt-5 text-lg font-bold">{t(option.titleKey)}</h4>
              <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{t(option.descriptionKey)}</p>
            </button>
          );
        })}
      </div>
    </section>
  );
}

function VisibilityDialog({
  open,
  onOpenChange,
  visibility,
  onVisibilityChange,
  publishedPostId,
  saving,
  error,
  onSave,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  visibility: ShareWorkspaceVisibility;
  onVisibilityChange: (visibility: ShareWorkspaceVisibility) => void;
  publishedPostId: string | null;
  saving: boolean;
  error: string | null;
  onSave: () => void;
}) {
  const { t } = useTranslation();
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-2xl rounded-3xl p-0">
        <DialogHeader className="border-b border-border px-7 py-6">
          <DialogTitle className="text-2xl font-bold tracking-normal">{t("trip.share.manageVisibilityTitle")}</DialogTitle>
          <DialogDescription>{t("trip.share.manageVisibilityDesc")}</DialogDescription>
        </DialogHeader>
        <div className="px-7 py-6">
          {error && <ErrorState message={error} />}
          <VisibilityPicker visibility={visibility} onVisibilityChange={onVisibilityChange} />
          {!publishedPostId && (
            <div className="mt-5 rounded-2xl border border-border bg-muted p-4 text-sm font-semibold text-muted-foreground">
              {t("trip.share.publishFirstVisibility")}
            </div>
          )}
          <div className="mt-5 rounded-2xl border border-primary/20 bg-primary/10 p-4 text-sm">
            <p className="font-bold text-primary">{t("trip.share.dataGuaranteeTitle")}</p>
            <p className="mt-1 text-muted-foreground">{t("trip.share.dataGuaranteeDesc")}</p>
          </div>
        </div>
        <footer className="flex justify-end gap-3 border-t border-border px-7 py-5">
          <Button variant="ghost" onClick={() => onOpenChange(false)}>{t("common.cancel")}</Button>
          <Button onClick={onSave} disabled={saving || !publishedPostId} className="rounded-xl">
            {saving ? t("aiPlanner.saving") : t("common.saveChanges")}
          </Button>
        </footer>
      </DialogContent>
    </Dialog>
  );
}

function RemoveShareDialog({
  open,
  onOpenChange,
  tripTitle,
  publishedPostId,
  removing,
  error,
  onRemove,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  tripTitle: string;
  publishedPostId: string | null;
  removing: boolean;
  error: string | null;
  onRemove: () => void;
}) {
  const { t } = useTranslation();
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-md rounded-3xl">
        <DialogHeader className="items-center text-center">
          <span className="flex h-14 w-14 items-center justify-center rounded-2xl bg-destructive/10 text-destructive">
            <Trash2 className="h-7 w-7" />
          </span>
          <DialogTitle className="text-2xl font-bold tracking-normal">{t("trip.share.removePostTitle")}</DialogTitle>
          <DialogDescription>{t("trip.share.removePostDesc", { tripTitle })}</DialogDescription>
        </DialogHeader>
        <div className="rounded-2xl bg-primary/10 p-4 text-sm">
          <p className="font-bold text-primary">{t("trip.share.protectedTitle")}</p>
          <p className="mt-1 text-muted-foreground">{t("trip.share.protectedDesc")}</p>
        </div>
        {error && <ErrorState message={error} />}
        {!publishedPostId && (
          <div className="rounded-2xl border border-border bg-muted p-4 text-sm font-semibold text-muted-foreground">
            {t("trip.share.publishFirstRemove")}
          </div>
        )}
        <div className="space-y-2 text-sm text-muted-foreground">
          <p className="flex items-center gap-2"><Check className="h-4 w-4 text-primary" /> {t("trip.share.protectedBullet1")}</p>
          <p className="flex items-center gap-2"><Check className="h-4 w-4 text-primary" /> {t("trip.share.protectedBullet2")}</p>
        </div>
        <div className="flex justify-end gap-3">
          <Button variant="ghost" onClick={() => onOpenChange(false)}>{t("common.cancel")}</Button>
          <Button variant="destructive" onClick={onRemove} disabled={removing || !publishedPostId} className="rounded-xl">
            {removing ? t("trip.share.removingPost") : t("trip.share.removePostButton")}
          </Button>
        </div>
      </DialogContent>
    </Dialog>
  );
}
