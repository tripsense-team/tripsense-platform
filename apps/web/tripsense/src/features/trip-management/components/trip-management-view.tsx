"use client";

import * as React from "react";
import { Sparkles } from "lucide-react";
import { useRouter } from "next/navigation";
import { toast } from "sonner";
import { EmptyState } from "@/components/shared";
import { ApiError } from "@/services/api-client";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { useTranslation } from "@/i18n";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { AuthModal } from "@/features/auth";
import { useTripStore } from "../store/use-trip-store";
import { useCollaborativeItinerarySync } from "../hooks";
import { CreateTripDialog } from "./create-trip-dialog";
import { CalendarScreen } from "./calendar-screen";
import type { UpdateItemTimePayload } from "./mindtrip-itinerary-view";
import {
  AddItemDialog,
  ChangeCoverPhotoDialog,
  DeleteTripDialog,
  EditItemDialog,
  EditTripDialog,
} from "./trip-dialogs";
import { TripDetailScreen } from "./trip-detail-screen";
import { TripsScreen } from "./trips-screen";
import {
  deleteTrip as deleteTripRequest,
  createItineraryItem,
  createTrip,
  deleteItineraryItem,
  getItinerary,
  getTrip,
  reorderItineraryItems,
  updateItineraryItem,
  updateTrip,
} from "../services/trip-management-api";
import { cloneTrip } from "../utils/clone-trip";
import type {
  CreateItineraryItemRequest,
  CreateTripRequest,
  ItineraryDayResponse,
  ItineraryItemResponse,
  ItineraryResponse,
  TripResponse,
  UpdateItineraryItemRequest,
  UpdateTripRequest,
} from "../types";
import { titleCaseDestination } from "../utils/format";
import { isoDateFromToday } from "../utils/date";
import {
  chainItineraryItemsTimes,
  itemDurationMinutes,
  sortItineraryItemsByTime,
} from "../utils/time";

type TripScreen = "trips" | "calendar" | "detail";

interface TripManagementViewProps {
  initialTripId?: string;
  initialCreateOpen?: boolean;
  screen?: TripScreen;
}

function newTripDraft(): CreateTripRequest {
  return {
    name: "",
    destinationName: "",
    startDate: isoDateFromToday(14),
    endDate: isoDateFromToday(15),
    travelerCount: 2,
    budgetAmount: null,
    budgetCurrency: "VND",
    notes: "",
  };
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

export function TripManagementView({
  initialTripId,
  initialCreateOpen = false,
  screen = initialTripId ? "detail" : "trips",
}: TripManagementViewProps) {
  const router = useRouter();
  const { t } = useTranslation();
  const authStatus = useAuthStore((state) => state.status);
  const isAuthenticated = useAuthStore((state) => state.isAuthenticated);
  const trips = useTripStore((state) => state.trips);
  const loadingTrips = useTripStore((state) => state.loading);
  const loadingMoreTrips = useTripStore((state) => state.loadingMore);
  const hasMoreTrips = useTripStore((state) => state.hasMore);
  const totalTrips = useTripStore((state) => state.totalElements);
  const loadMoreTrips = useTripStore((state) => state.loadMoreTrips);
  const fetchTrips = useTripStore((state) => state.fetchTrips);
  const updateTripInStore = useTripStore((state) => state.updateTripInStore);
  const removeTripFromStore = useTripStore((state) => state.removeTripFromStore);
  const [trip, setTrip] = React.useState<TripResponse | null>(null);
  const [itinerary, setItinerary] = React.useState<ItineraryResponse | null>(
    null,
  );
  const [loadingDetail, setLoadingDetail] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const [createOpen, setCreateOpen] = React.useState(initialCreateOpen);
  const [addItemDay, setAddItemDay] =
    React.useState<ItineraryDayResponse | null>(null);
  const [deleteTrip, setDeleteTrip] = React.useState<TripResponse | null>(null);
  const [photoTrip, setPhotoTrip] = React.useState<TripResponse | null>(null);
  const [editingTrip, setEditingTrip] = React.useState<TripResponse | null>(
    null,
  );
  const [editingItem, setEditingItem] =
    React.useState<ItineraryItemResponse | null>(null);
  const [tripDraft, setTripDraft] = React.useState<CreateTripRequest>(() =>
    newTripDraft(),
  );
  const [editTripDraft, setEditTripDraft] =
    React.useState<UpdateTripRequest | null>(null);
  const [itemDraft, setItemDraft] = React.useState<CreateItineraryItemRequest>(
    () => newItemDraft(),
  );
  const [editItemDraft, setEditItemDraft] =
    React.useState<UpdateItineraryItemRequest | null>(null);
  const [submitting, setSubmitting] = React.useState(false);
  const [authModalOpen, setAuthModalOpen] = React.useState(false);
  const [chatText, setChatText] = React.useState("");
  const [chatMessages, setChatMessages] = React.useState(() => [
    t("trip.management.assistantInitialMessage"),
  ]);

  const loadTrips = React.useCallback(
    async (force = false) => {
      if (!isAuthenticated) return;
      setError(null);
      try {
        await fetchTrips(force);
      } catch (err) {
        setError(
          err instanceof Error
            ? err.message
            : t("trip.management.loadTripsError"),
        );
      }
    },
    [isAuthenticated, fetchTrips, t],
  );

  const loadDetail = React.useCallback(async (tripId: string) => {
    setLoadingDetail(true);
    setError(null);
    try {
      const [nextTrip, nextItinerary] = await Promise.all([
        getTrip(tripId),
        getItinerary(tripId),
      ]);
      setTrip(nextTrip);
      setItinerary(nextItinerary);
      if (typeof window !== "undefined") {
        try {
          localStorage.setItem(
            `tripsense:offline:trip:${tripId}`,
            JSON.stringify({ trip: nextTrip, itinerary: nextItinerary, syncedAt: new Date().toISOString() }),
          );
        } catch {
          // Ignore
        }
      }
    } catch (err) {
      let recovered = false;
      if (typeof window !== "undefined") {
        try {
          const cached = localStorage.getItem(`tripsense:offline:trip:${tripId}`);
          if (cached) {
            const parsed = JSON.parse(cached);
            if (parsed.trip && parsed.itinerary) {
              setTrip(parsed.trip);
              setItinerary(parsed.itinerary);
              recovered = true;
            }
          }
        } catch {
          // Ignore
        }
      }

      if (!recovered) {
        setError(getSafeErrorMessage(err));
      }
    } finally {
      setLoadingDetail(false);
    }
  }, []);

  const activeTripId = trip?.id ?? null;
  const refreshCollaborativeItinerary = React.useCallback(async () => {
    if (!activeTripId) return;
    const nextItinerary = await getItinerary(activeTripId);
    setItinerary(nextItinerary);
    return nextItinerary.revision ?? 0;
  }, [activeTripId]);

  const collaborationState = useCollaborativeItinerarySync({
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

  React.useEffect(() => {
    if (isAuthenticated) {
      void loadTrips(true);
    }
  }, [isAuthenticated, loadTrips]);

  React.useEffect(() => {
    if (isAuthenticated && initialTripId) {
      void Promise.resolve().then(() => loadDetail(initialTripId));
    }
  }, [initialTripId, isAuthenticated, loadDetail]);

  function removeItemFromItinerary(itemId: string) {
    setItinerary((current) =>
      current
        ? {
            ...current,
            days: current.days.map((day) => ({
              ...day,
              items: day.items.filter((candidate) => candidate.id !== itemId),
            })),
          }
        : current,
    );
  }

  function handleCreateOpenChange(open: boolean) {
    setCreateOpen(open);

    if (!open && initialCreateOpen) {
      router.replace("/trips");
    }
  }

  function handleStartEditTrip(nextTrip: TripResponse) {
    setEditingTrip(nextTrip);
    setEditTripDraft({
      name: nextTrip.name,
      destinationName: nextTrip.destinationName,
      destinationPlaceId: nextTrip.destinationPlaceId,
      startDate: nextTrip.startDate,
      endDate: nextTrip.endDate,
      dateChangePolicy: "BLOCK_IF_ITEMS_OUTSIDE_RANGE",
      status: nextTrip.status,
      travelerCount: nextTrip.travelerCount,
      budgetAmount: nextTrip.budgetAmount,
      budgetCurrency: nextTrip.budgetCurrency || "VND",
      notes: nextTrip.notes,
      coverImageUrl: nextTrip.coverImageUrl,
    });
  }

  function handleStartEditItem(item: ItineraryItemResponse) {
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

  async function handleCreateTrip(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      const destinationName = tripDraft.destinationName.trim();
      const draftName = tripDraft.name.trim();
      const tripName =
        destinationName && (!draftName || /^Trip to\b/i.test(draftName))
          ? t("trip.management.tripToDestination", {
              destination: titleCaseDestination(destinationName),
            })
          : draftName || t("trip.management.newTripDefaultName");
      const created = await createTrip({
        ...tripDraft,
        name: tripName,
        destinationName,
        destinationPlaceId: tripDraft.destinationPlaceId || null,
        travelerCount: tripDraft.travelerCount
          ? Number(tripDraft.travelerCount)
          : null,
        budgetAmount: tripDraft.budgetAmount
          ? Number(tripDraft.budgetAmount)
          : null,
      });
      useTripStore.getState().addTrip(created);
      setCreateOpen(false);
      setTripDraft(newTripDraft());
      await loadTrips(true);
      router.push(`/trips/${created.id}`);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : t("trip.management.createTripError"),
      );
    } finally {
      setSubmitting(false);
    }
  }

  async function handleAddItem(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!trip || !addItemDay) return;
    setSubmitting(true);
    setError(null);
    try {
      await createItineraryItem(trip.id, addItemDay.id, {
        ...itemDraft,
        startTime: itemDraft.startTime || null,
        endTime: itemDraft.endTime || null,
        durationMinutes: itemDurationMinutes(itemDraft),
        expectedTripRevision: itinerary?.revision,
      });
      setAddItemDay(null);
      setItemDraft(newItemDraft());
      await loadDetail(trip.id);
    } catch (err) {
      setError(getSafeErrorMessage(err));
    } finally {
      setSubmitting(false);
    }
  }

  async function handleQuickAddItem(payload: CreateItineraryItemRequest) {
    if (!trip || !addItemDay) return;

    setSubmitting(true);
    setError(null);
    try {
      await createItineraryItem(trip.id, addItemDay.id, {
        ...payload,
        startTime: payload.startTime || null,
        endTime: payload.endTime || null,
        durationMinutes: itemDurationMinutes(payload),
        expectedTripRevision: itinerary?.revision,
      });
      setAddItemDay(null);
      setItemDraft(newItemDraft());
      await loadDetail(trip.id);
    } catch (err) {
      setError(getSafeErrorMessage(err));
    } finally {
      setSubmitting(false);
    }
  }

  async function handleUpdateTrip(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!editingTrip || !editTripDraft) return;

    setSubmitting(true);
    setError(null);
    try {
      const updated = await updateTrip(editingTrip.id, {
        ...editTripDraft,
        name: editTripDraft.name?.trim() || editingTrip.name,
        destinationName:
          editTripDraft.destinationName?.trim() || editingTrip.destinationName,
        travelerCount: editTripDraft.travelerCount
          ? Number(editTripDraft.travelerCount)
          : null,
        budgetAmount: editTripDraft.budgetAmount
          ? Number(editTripDraft.budgetAmount)
          : null,
        budgetCurrency: editTripDraft.budgetCurrency || "VND",
      });
      setEditingTrip(null);
      setEditTripDraft(null);
      setTrip(updated);
      await loadTrips();
      await loadDetail(updated.id);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : t("trip.management.updateTripError"),
      );
    } finally {
      setSubmitting(false);
    }
  }

  async function handleUpdateItem(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!trip || !editingItem || !editItemDraft) return;

    setSubmitting(true);
    setError(null);
    try {
      await updateItineraryItem(trip.id, editingItem.id, {
        ...editItemDraft,
        title: editItemDraft.title?.trim() || editingItem.title,
        durationMinutes: itemDurationMinutes(editItemDraft),
        version: editingItem.version,
        expectedTripRevision: itinerary?.revision,
      });
      setEditingItem(null);
      setEditItemDraft(null);
      await loadDetail(trip.id);
    } catch (err) {
      setError(getSafeErrorMessage(err));
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDeleteItem(item: ItineraryItemResponse) {
    if (!trip) return;
    setSubmitting(true);
    setError(null);
    removeItemFromItinerary(item.id);
    try {
      await deleteItineraryItem(trip.id, item.id, itinerary?.revision, item.version);
      await loadDetail(trip.id);
      removeItemFromItinerary(item.id);
      if (editingItem?.id === item.id) {
        setEditingItem(null);
        setEditItemDraft(null);
      }
    } catch (err) {
      if (err instanceof ApiError && err.status === 404) {
        await loadDetail(trip.id);
        removeItemFromItinerary(item.id);
        if (editingItem?.id === item.id) {
          setEditingItem(null);
          setEditItemDraft(null);
        }
        return;
      }
      setError(getSafeErrorMessage(err));
    } finally {
      setSubmitting(false);
    }
  }

  function sendChatMessage() {
    const text = chatText.trim();
    if (!text) return;
    setChatText("");
    setChatMessages((current) => [...current, text]);
  }

  const content = (() => {
    if (
      authStatus !== "initializing" &&
      authStatus !== "checking" &&
      !isAuthenticated
    ) {
      return (
        <div className="flex min-h-screen items-center justify-center p-8">
          <EmptyState
            icon={Sparkles}
            title={t("trip.management.signInTitle")}
            description={t("trip.management.signInDesc")}
            action={
              <button
                type="button"
                onClick={() => setAuthModalOpen(true)}
                className="inline-flex h-10 items-center justify-center rounded-full bg-primary px-6 text-sm font-bold text-primary-foreground shadow-sm hover:bg-primary/90 cursor-pointer"
              >
                {t("trip.management.signInAction")}
              </button>
            }
          />
          <AuthModal
            open={authModalOpen}
            onOpenChange={setAuthModalOpen}
            initialMode="signin"
          />
        </div>
      );
    }

    if (screen === "calendar") {
      return (
        <CalendarScreen
          trips={trips}
          loading={loadingTrips}
          error={error}
          onRetry={loadTrips}
        />
      );
    }

    if (screen === "detail") {
      return (
        <TripDetailScreen
          trip={trip}
          itinerary={itinerary}
          loading={loadingDetail}
          error={error}
          submitting={submitting}
          collaborationState={collaborationState}
          chatText={chatText}
          chatMessages={chatMessages}
          onChatTextChange={setChatText}
          onSendChat={sendChatMessage}
          onEditTrip={handleStartEditTrip}
          onAddItem={setAddItemDay}
          onEditItem={handleStartEditItem}
          onUpdateItemTime={handleUpdateItemTime}
          onDeleteItem={handleDeleteItem}
          onMoveItem={handleMoveItem}
          onReorderItems={handleReorderItems}
          onSortAllDaysByTime={handleSortAllDaysByTime}
          onCreateTrip={() => setCreateOpen(true)}
          onRequestDeleteTrip={requestDeleteTrip}
        />
      );
    }

    return (
      <TripsScreen
        trips={trips}
        loading={loadingTrips}
        loadingMore={loadingMoreTrips}
        hasMore={hasMoreTrips}
        totalElements={totalTrips}
        onLoadMore={loadMoreTrips}
        error={error}
        submitting={submitting}
        onRetry={loadTrips}
        onCreateTrip={() => setCreateOpen(true)}
        onRequestEditTrip={handleStartEditTrip}
        onRequestDeleteTrip={requestDeleteTrip}
        onRequestChangePhoto={setPhotoTrip}
        onRequestShareTrip={handleShareTrip}
        onRequestCloneTrip={handleCloneTripFromList}
      />
    );
  })();

  async function handleCloneTripFromList(tripToClone: TripResponse) {
    setSubmitting(true);
    setError(null);
    try {
      const cloned = await cloneTrip(tripToClone, {
        newName: t("trip.management.clonedTripName", {
          name: tripToClone.name,
        }),
      });
      await loadTrips(true);
      router.push(`/trips/${cloned.id}`);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : t("trip.management.cloneTripError"),
      );
    } finally {
      setSubmitting(false);
    }
  }

  function handleShareTrip(tripToShare: TripResponse) {
    router.push(
      `/community?composer=trip&tripId=${encodeURIComponent(tripToShare.id)}`,
    );
  }

  function requestDeleteTrip(tripToDelete: TripResponse) {
    setError(null);
    setDeleteTrip(tripToDelete);
  }

  async function handleConfirmDeleteTrip() {
    if (!deleteTrip) return;

    const deletedId = deleteTrip.id;
    setSubmitting(true);
    setError(null);
    try {
      await deleteTripRequest(deletedId);
      removeTripFromStore(deletedId);
      setDeleteTrip(null);
      await loadTrips();
      if (screen === "detail" || initialTripId === deletedId) {
        router.push("/trips");
      }
    } catch (err) {
      if (err instanceof ApiError && (err.status === 404 || err.status === 403)) {
        // Gone already, or not ours to delete: refresh the list, then explain.
        await loadTrips();
        setError(t("trip.management.deleteTripNotAllowed"));
      } else {
        setError(
          err instanceof ApiError && err.status >= 500
            ? err.message
            : t("trip.management.deleteTripError"),
        );
      }
    } finally {
      setSubmitting(false);
    }
  }

  async function handleMoveItem(
    day: ItineraryDayResponse,
    item: ItineraryItemResponse,
    direction: -1 | 1,
  ) {
    if (!trip) return;

    const currentIndex = day.items.findIndex(
      (candidate) => candidate.id === item.id,
    );
    const nextIndex = currentIndex + direction;
    if (currentIndex < 0 || nextIndex < 0 || nextIndex >= day.items.length)
      return;

    const orderedItemIds = day.items.map((candidate) => candidate.id);
    [orderedItemIds[currentIndex], orderedItemIds[nextIndex]] = [
      orderedItemIds[nextIndex],
      orderedItemIds[currentIndex],
    ];

    await handleReorderItems(day, orderedItemIds);
  }

  async function handleUpdateItemTime(
    day: ItineraryDayResponse,
    item: ItineraryItemResponse,
    payload: UpdateItemTimePayload,
    retryOnConflict = true,
  ) {
    if (!trip) return;

    const clearTimes = Boolean(payload.clearTimes);
    const nextStartTime = clearTimes ? null : payload.startTime || null;
    const nextEndTime = clearTimes ? null : payload.endTime || null;
    const nextDuration = clearTimes
      ? null
      : itemDurationMinutes({
          startTime: nextStartTime,
          endTime: nextEndTime,
          durationMinutes: null,
        });

    setSubmitting(true);
    setError(null);
    try {
      const updated = await updateItineraryItem(trip.id, item.id, {
        startTime: nextStartTime,
        endTime: nextEndTime,
        durationMinutes: nextDuration,
        clearTimes,
        version: item.version,
        expectedTripRevision: itinerary?.revision,
      });

      setItinerary((current) =>
        current
          ? {
              ...current,
              revision:
                current.revision != null ? current.revision + 1 : current.revision,
              days: current.days.map((candidate) =>
                candidate.id === day.id
                  ? {
                      ...candidate,
                      items: candidate.items.map((existing) =>
                        existing.id === updated.id ? updated : existing,
                      ),
                    }
                  : candidate,
              ),
            }
          : current,
      );
      toast.success(t("trip.timeUpdated"));
    } catch (err) {
      if (retryOnConflict && err instanceof ApiError && err.status === 409) {
        try {
          const freshItinerary = await getItinerary(trip.id);
          setItinerary(freshItinerary);
          const freshDay = freshItinerary.days.find(
            (candidate) => candidate.id === day.id,
          );
          const freshItem = freshDay?.items.find(
            (candidate) => candidate.id === item.id,
          );
          if (freshDay && freshItem) {
            const retried = await updateItineraryItem(trip.id, freshItem.id, {
              startTime: nextStartTime,
              endTime: nextEndTime,
              durationMinutes: nextDuration,
              clearTimes,
              version: freshItem.version,
              expectedTripRevision: freshItinerary.revision,
            });
            setItinerary({
              ...freshItinerary,
              revision:
                freshItinerary.revision != null
                  ? freshItinerary.revision + 1
                  : freshItinerary.revision,
              days: freshItinerary.days.map((candidate) =>
                candidate.id === freshDay.id
                  ? {
                      ...candidate,
                      items: candidate.items.map((existing) =>
                        existing.id === retried.id ? retried : existing,
                      ),
                    }
                  : candidate,
              ),
            });
            toast.success(t("trip.timeUpdated"));
            return;
          }
        } catch (retryErr) {
          const msg = getSafeErrorMessage(retryErr);
          setError(msg);
          toast.error(msg);
          return;
        }
      }
      const msg = getSafeErrorMessage(err);
      setError(msg);
      toast.error(msg);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleReorderItems(
    day: ItineraryDayResponse,
    orderedItemIds: string[],
    options?: { preserveTimes?: boolean },
    retryOnConflict = true,
  ) {
    if (!trip) return;

    const preserveTimes = options?.preserveTimes ?? true;
    const currentOrder = day.items.map((candidate) => candidate.id).join("|");
    const nextOrder = orderedItemIds.join("|");
    if (preserveTimes && currentOrder === nextOrder) return;

    const itemMap = new Map(day.items.map((item) => [item.id, item]));
    const reorderedRaw = orderedItemIds
      .map((id) => itemMap.get(id))
      .filter((item): item is ItineraryItemResponse => Boolean(item));
    const optimisticItems = preserveTimes
      ? reorderedRaw
      : chainItineraryItemsTimes(reorderedRaw);

    setItinerary((current) =>
      current
        ? {
            ...current,
            days: current.days.map((candidate) =>
              candidate.id === day.id
                ? { ...candidate, items: optimisticItems }
                : candidate,
            ),
          }
        : current,
    );

    setSubmitting(true);
    setError(null);
    try {
      const nextDay = await reorderItineraryItems(trip.id, day.id, {
        orderedItemIds,
        version: day.version,
        expectedTripRevision: itinerary?.revision,
        preserveTimes,
      });

      setItinerary((current) =>
        current
          ? {
              ...current,
              revision:
                current.revision != null ? current.revision + 1 : current.revision,
              days: current.days.map((candidate) =>
                candidate.id === nextDay.id ? nextDay : candidate,
              ),
            }
          : current,
      );
      toast.success(t("trip.orderUpdated"));
    } catch (err) {
      if (retryOnConflict && err instanceof ApiError && err.status === 409) {
        try {
          const freshItinerary = await getItinerary(trip.id);
          setItinerary(freshItinerary);
          const freshDay = freshItinerary.days.find(
            (candidate) => candidate.id === day.id,
          );
          if (freshDay) {
            const nextDay = await reorderItineraryItems(trip.id, freshDay.id, {
              orderedItemIds,
              version: freshDay.version,
              expectedTripRevision: freshItinerary.revision,
              preserveTimes,
            });
            setItinerary({
              ...freshItinerary,
              revision:
                freshItinerary.revision != null
                  ? freshItinerary.revision + 1
                  : freshItinerary.revision,
              days: freshItinerary.days.map((candidate) =>
                candidate.id === nextDay.id ? nextDay : candidate,
              ),
            });
            toast.success(t("trip.orderUpdated"));
            return;
          }
        } catch (retryErr) {
          const msg = getSafeErrorMessage(retryErr);
          setError(msg);
          toast.error(msg);
          return;
        }
      }
      const msg = getSafeErrorMessage(err);
      setError(msg);
      toast.error(msg);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleSortAllDaysByTime() {
    if (!trip || !itinerary?.days) return;
    setSubmitting(true);
    setError(null);
    try {
      let currentItinerary = itinerary;
      let changedCount = 0;

      for (const day of currentItinerary.days) {
        if (!day.items || day.items.length < 2) continue;
        const sortedIds = sortItineraryItemsByTime(day.items).map((it) => it.id);
        const currentIds = day.items.map((it) => it.id);
        if (sortedIds.every((id, idx) => id === currentIds[idx])) continue;

        const nextDay = await reorderItineraryItems(trip.id, day.id, {
          orderedItemIds: sortedIds,
          version: day.version,
          expectedTripRevision: currentItinerary.revision,
          preserveTimes: true,
        });
        changedCount += 1;
        currentItinerary = {
          ...currentItinerary,
          revision:
            currentItinerary.revision != null
              ? currentItinerary.revision + 1
              : currentItinerary.revision,
          days: currentItinerary.days.map((candidate) =>
            candidate.id === nextDay.id ? nextDay : candidate,
          ),
        };
      }

      setItinerary(currentItinerary);
      if (changedCount > 0) {
        toast.success(t("trip.orderUpdated"));
      } else {
        toast.info(t("trip.alreadySortedByTime"));
      }
    } catch (err) {
      const msg = getSafeErrorMessage(err);
      setError(msg);
      toast.error(msg);
      await loadDetail(trip.id);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleChangeCoverPhoto(coverImageUrl: string) {
    if (!photoTrip) return;

    setSubmitting(true);
    setError(null);
    try {
      const updated = await updateTrip(photoTrip.id, { coverImageUrl });
      const nextTrip = {
        ...updated,
        coverImageUrl: updated.coverImageUrl || coverImageUrl,
      };

      updateTripInStore(nextTrip);
      setTrip((current) => (current?.id === nextTrip.id ? nextTrip : current));
      setPhotoTrip(null);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : t("trip.management.changeCoverError"),
      );
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <>
      {content}
      <CreateTripDialog
        open={createOpen}
        draft={tripDraft}
        submitting={submitting}
        error={error}
        onOpenChange={handleCreateOpenChange}
        onDraftChange={setTripDraft}
        onSubmit={handleCreateTrip}
      />
      <DeleteTripDialog
        trip={deleteTrip}
        submitting={submitting}
        error={error}
        onOpenChange={(open) => {
          if (!open) setError(null);
          setDeleteTrip(open ? deleteTrip : null);
        }}
        onConfirm={handleConfirmDeleteTrip}
      />
      <EditTripDialog
        trip={editingTrip}
        draft={editTripDraft}
        submitting={submitting}
        onOpenChange={(open) => {
          setEditingTrip(open ? editingTrip : null);
          setEditTripDraft(open ? editTripDraft : null);
        }}
        onDraftChange={setEditTripDraft}
        onSubmit={handleUpdateTrip}
      />
      <ChangeCoverPhotoDialog
        trip={photoTrip}
        submitting={submitting}
        onOpenChange={(open) => setPhotoTrip(open ? photoTrip : null)}
        onSelectCover={handleChangeCoverPhoto}
      />
      <AddItemDialog
        trip={trip}
        day={addItemDay}
        days={itinerary?.days ?? []}
        onSelectDay={setAddItemDay}
        draft={itemDraft}
        error={error}
        submitting={submitting}
        onOpenChange={(open) => setAddItemDay(open ? addItemDay : null)}
        onDraftChange={setItemDraft}
        onSubmit={handleAddItem}
        onQuickSubmit={handleQuickAddItem}
      />
      <EditItemDialog
        item={editingItem}
        draft={editItemDraft}
        submitting={submitting}
        onOpenChange={(open) => {
          setEditingItem(open ? editingItem : null);
          setEditItemDraft(open ? editItemDraft : null);
        }}
        onDraftChange={setEditItemDraft}
        onSubmit={handleUpdateItem}
      />
      <AuthModal
        open={authModalOpen}
        onOpenChange={setAuthModalOpen}
        initialMode="signin"
      />
    </>
  );
}
