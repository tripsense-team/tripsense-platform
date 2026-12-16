"use client";

import * as React from "react";
import dynamic from "next/dynamic";
import {
  ChevronLeft,
  ChevronRight,
  Compass,
  RotateCcw,
  Map as MapIcon,
  ListFilter,
} from "lucide-react";
import { Resizable } from "re-resizable";
import { PlaceDetailOverlay } from "./place-detail-overlay";
import {
  ExploreFeedHeader,
  DESTINATION_PRESETS,
  type DestinationPreset,
  EXPLORE_CATEGORY_TABS,
  type CategoryTabItem,
} from "./explore-feed-header";
import { MindtripPlaceCard } from "./mindtrip-place-card";
import { ForYouSections, SECTION_LABELS } from "./for-you-sections";
import { useSectionFeed } from "../hooks/use-section-feed";
import type {
  DiscoverySection,
  RecommendationEventType,
  WeakRecommendationEventType,
} from "../services/recommendations-api";
import { Button } from "@/components/ui/button";
import { searchPlaces, getPlaceDetails } from "../services/places-api";
import {
  getExploreForYou,
  recordRecommendationEvent,
  recordRecommendationEvents,
} from "../services/recommendations-api";
import { RecommendationFeedbackBuffer } from "../services/recommendation-feedback-buffer";
import { MeaningfulViewTimer } from "../services/meaningful-view-timer";
import { useExploreStore } from "../store/use-explore-store";
import type { Place } from "../types";
import { useAuthStore } from "@/features/auth";
import { prefetchUserTrips } from "@/features/trip-management";
import { approvedPhotoGallery, hasFreshPhotoLookup } from "../utils/approved-photo";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import {
  AddToTripDialog,
  SaveToCollectionDialog,
  usePlaceActions,
} from "@/features/place-actions";

const PLACES_PER_PAGE = 16;

const PANEL_WIDTH_STORAGE_KEY = "tripsense.places.panelWidth";
const PANEL_MIN_WIDTH = 340;
const DESKTOP_QUERY = "(min-width: 1024px)";

function subscribeToDesktopQuery(onChange: () => void) {
  if (typeof window.matchMedia !== "function") return () => {};
  const media = window.matchMedia(DESKTOP_QUERY);
  media.addEventListener("change", onChange);
  return () => media.removeEventListener("change", onChange);
}

function usePanelResize() {
  const isDesktop = React.useSyncExternalStore(
    subscribeToDesktopQuery,
    () =>
      typeof window.matchMedia === "function" &&
      window.matchMedia(DESKTOP_QUERY).matches,
    () => false,
  );
  // null = untouched, the panel keeps its default percentage width.
  const [width, setWidth] = React.useState<number | null>(null);

  React.useEffect(() => {
    try {
      const saved = Number(window.localStorage.getItem(PANEL_WIDTH_STORAGE_KEY));
      if (saved >= PANEL_MIN_WIDTH) setWidth(saved);
    } catch {
      // Storage can be unavailable; resizing still works for this visit.
    }
  }, []);

  const persist = React.useCallback((next: number | null) => {
    setWidth(next);
    try {
      if (next === null) window.localStorage.removeItem(PANEL_WIDTH_STORAGE_KEY);
      else window.localStorage.setItem(PANEL_WIDTH_STORAGE_KEY, String(Math.round(next)));
    } catch {
      // See above.
    }
  }, []);

  return { isDesktop, width, persist };
}

// Dynamically import MapVina container with SSR disabled
const MapVinaContainer = dynamic(
  () =>
    import("@/features/map/components/mapvina-container").then(
      (mod) => mod.MapVinaContainer,
    ),
  {
    ssr: false,
    loading: () => (
      <div className="flex h-full w-full items-center justify-center rounded-l-2xl lg:rounded-l-3xl bg-muted/20 text-muted-foreground animate-pulse">
        <Compass className="h-8 w-8 animate-spin text-muted-foreground/40" />
      </div>
    ),
  },
);

export function PlaceDiscoveryView() {
  const { t } = useTranslation();
  const panel = usePanelResize();
  const isAuthenticated = useAuthStore((state) => state.isAuthenticated);
  const authStatus = useAuthStore((state) => state.status);
  const userId = useAuthStore((state) => state.user?.id ?? null);

  React.useEffect(() => {
    if (isAuthenticated) {
      void prefetchUserTrips();
    }
  }, [isAuthenticated]);

  const {
    currentDestination,
    setCurrentDestination,
    activeCategoryId,
    setActiveCategoryId,
    query,
    setQuery,
    committedQuery,
    setCommittedQuery,
    places,
    setPlaces,
    selectedPlaceId,
    setSelectedPlaceId,
    detailPlace,
    setDetailPlace,
    isDetailOpen,
    setIsDetailOpen,
    isLoading,
    setIsLoading,
    isLoadingDetails,
    setIsLoadingDetails,
    isPanelCollapsed,
    setIsPanelCollapsed,
    showExploreAreaBtn,
    setShowExploreAreaBtn,
    mobileTab,
    setMobileTab,
    hasInitialFetched,
    setHasInitialFetched,
    recommendationId,
    recommendationRanks,
    recommendationFallbackLevel,
    recommendationIsStale,
    setRecommendationMeta,
    loadedUserId,
    cacheCategoryResult,
    getCachedCategoryResult,
    resetExploreState,
  } = useExploreStore();

  const currentViewportRef = React.useRef<{
    lat: number;
    lng: number;
    zoom: number;
    radius: number;
  }>({
    lat: DESTINATION_PRESETS[0].lat,
    lng: DESTINATION_PRESETS[0].lng,
    zoom: 13,
    radius: 12000,
  });

  const activeCategoryQueryRef = React.useRef(DESTINATION_PRESETS[0].defaultQuery);
  const viewportDebounceTimer = React.useRef<NodeJS.Timeout | null>(null);
  const explicitSearchControllerRef = React.useRef<AbortController | null>(null);
  const recommendationControllerRef = React.useRef<AbortController | null>(null);
  const viewportSearchControllerRef = React.useRef<AbortController | null>(null);
  const explicitSearchRequestIdRef = React.useRef(0);
  const viewportSearchRequestIdRef = React.useRef(0);
  const explicitSearchPendingRef = React.useRef(false);
  const initialSearchPendingRef = React.useRef(true);
  const inMemoryGridCacheRef = React.useRef<Set<string>>(new Set());
  const recommendationRequestIdRef = React.useRef(0);
  const feedbackKeysRef = React.useRef<Set<string>>(new Set());
  const feedbackBufferRef = React.useRef<RecommendationFeedbackBuffer | null>(null);
  const feedHeadingRef = React.useRef<HTMLDivElement | null>(null);
  const [currentPage, setCurrentPage] = React.useState(1);
  const [sessionId] = React.useState(() =>
    typeof crypto !== "undefined"
      ? `explore.${crypto.randomUUID()}`
      : "explore.session",
  );

  React.useEffect(() => {
    const buffer = new RecommendationFeedbackBuffer((events, keepalive) =>
      recordRecommendationEvents({ events, keepalive }),
    );
    feedbackBufferRef.current = buffer;
    const flushOnHidden = () => {
      if (document.visibilityState === "hidden") void buffer.flush(true);
    };
    const flushOnPageHide = () => void buffer.flush(true);
    document.addEventListener("visibilitychange", flushOnHidden);
    window.addEventListener("pagehide", flushOnPageHide);
    return () => {
      document.removeEventListener("visibilitychange", flushOnHidden);
      window.removeEventListener("pagehide", flushOnPageHide);
      feedbackBufferRef.current = null;
      void buffer.flush(true).finally(() => buffer.dispose());
    };
  }, []);

  // In-memory cache for deep details
  const detailsCacheRef = React.useRef<Record<string, Place>>({});
  const photoCheckedAtRef = React.useRef<Record<string, number>>({});
  const inflightRef = React.useRef<Set<string>>(new Set());
  const sectionsEnabled = isAuthenticated && process.env.NEXT_PUBLIC_EXPLORE_SECTION_FEED_ENABLED === "true";
  const sectionFeed = useSectionFeed(userId, currentDestination.id, sessionId);
  const [sectionDetail, setSectionDetail] = React.useState<DiscoverySection | null>(null);
  const feedScrollRef = React.useRef<HTMLDivElement | null>(null);
  const previewScrollRef = React.useRef(0);
  const groupedPreview = sectionsEnabled && activeCategoryId === "for-you" && !committedQuery && !sectionDetail;
  const sectionLoad = sectionFeed.load;
  const cancelSections = sectionFeed.cancel;

  const executeSections = React.useCallback(async (category: DiscoverySection | null, refresh = false) => {
    recommendationControllerRef.current?.abort();
    recommendationRequestIdRef.current += 1;
    explicitSearchControllerRef.current?.abort();
    explicitSearchRequestIdRef.current += 1;
    viewportSearchControllerRef.current?.abort();
    viewportSearchRequestIdRef.current += 1;
    if (viewportDebounceTimer.current) clearTimeout(viewportDebounceTimer.current);
    const request = recommendationRequestIdRef.current;
    setSectionDetail(category);
    setPlaces([]);
    setSelectedPlaceId(null);
    setRecommendationMeta(null);
    setIsLoading(true);
    explicitSearchPendingRef.current = true;
    const response = await sectionLoad(category, refresh);
    if (request !== recommendationRequestIdRef.current) return;
    if (response) {
      const items = response.sections.flatMap((section) => section.items);
      setPlaces(items.map((item) => item.place));
      setRecommendationMeta({ recommendationId: response.recommendationId,
        ranks: Object.fromEntries(items.map((item) => [item.place.id, item.rank])),
        fallbackLevel: "EXACT", stale: response.stale });
    }
    setCurrentPage(1);
    setIsLoading(false);
    setShowExploreAreaBtn(false);
    explicitSearchPendingRef.current = false;
    initialSearchPendingRef.current = false;
    requestAnimationFrame(() => {
      if (!category) feedScrollRef.current?.scrollTo?.({ top: previewScrollRef.current });
      else { feedScrollRef.current?.scrollTo?.({ top: 0 }); feedHeadingRef.current?.focus({ preventScroll: true }); }
    });
  }, [sectionLoad, setPlaces, setSelectedPlaceId, setRecommendationMeta, setIsLoading, setShowExploreAreaBtn]);

  const executeSearch = React.useCallback(
    async (
      searchQuery: string,
      autoPinFirstMatch: boolean = false,
      useCurrentViewport: boolean = true,
      categoryOverride?: string
    ) => {
      const catId = categoryOverride || activeCategoryId;
      const category = EXPLORE_CATEGORY_TABS.find((tab) => tab.id === catId)?.category;
      const q =
        searchQuery.trim() ||
        activeCategoryQueryRef.current ||
        currentDestination.defaultQuery;

      setIsLoading(true);
      explicitSearchPendingRef.current = true;

      if (viewportDebounceTimer.current) {
        clearTimeout(viewportDebounceTimer.current);
        viewportDebounceTimer.current = null;
      }
      viewportSearchRequestIdRef.current += 1;
      viewportSearchControllerRef.current?.abort();
      viewportSearchControllerRef.current = null;

      explicitSearchControllerRef.current?.abort();
      const controller = new AbortController();
      explicitSearchControllerRef.current = controller;
      const requestId = ++explicitSearchRequestIdRef.current;

      try {
        const searchParams: {
          q: string;
          lat?: number;
          lng?: number;
          radius?: number;
          limit?: number;
          category?: CategoryTabItem["category"];
          signal: AbortSignal;
        } = {
          q,
          signal: controller.signal,
          limit: category ? 48 : 20,
          category,
        };

        if (useCurrentViewport && currentViewportRef.current) {
          searchParams.lat = currentViewportRef.current.lat;
          searchParams.lng = currentViewportRef.current.lng;
          searchParams.radius = currentViewportRef.current.radius;
        } else {
          searchParams.lat = currentDestination.lat;
          searchParams.lng = currentDestination.lng;
        }

        const res = await searchPlaces(searchParams);
        if (
          requestId === explicitSearchRequestIdRef.current &&
          !controller.signal.aborted &&
          res.success &&
          Array.isArray(res.data)
        ) {
          if (res.data.length > 0) {
            setPlaces(res.data);
            setCurrentPage(1);
          }
          const cacheSuffix =
            catId === "for-you" || category ? "" : searchQuery.trim();
          const cacheKey = `${currentDestination.id}:${catId}:${cacheSuffix}`;
          if (res.data.length > 0) cacheCategoryResult(cacheKey, res.data);
          setShowExploreAreaBtn(false);
          if (autoPinFirstMatch && res.data.length > 0) {
            setSelectedPlaceId(res.data[0].id);
          } else if (!autoPinFirstMatch) {
            setSelectedPlaceId((prev) =>
              prev && res.data.some((p) => p.id === prev) ? prev : null
            );
          }
        }
      } catch (err: unknown) {
        if (
          requestId === explicitSearchRequestIdRef.current &&
          (err as Error)?.name !== "AbortError"
        ) {
          if (process.env.NODE_ENV === "development") {
            console.warn("[PlaceDiscovery] Search failed", { operation: "place_search" });
          }
        }
      } finally {
        if (
          requestId === explicitSearchRequestIdRef.current &&
          explicitSearchControllerRef.current === controller
        ) {
          if (!useCurrentViewport) {
            initialSearchPendingRef.current = false;
          }
          explicitSearchPendingRef.current = false;
          explicitSearchControllerRef.current = null;
          setIsLoading(false);
        }
      }
    },
    [
      currentDestination.id,
      currentDestination.lat,
      currentDestination.lng,
      currentDestination.defaultQuery,
      activeCategoryId,
      cacheCategoryResult,
      setPlaces,
      setShowExploreAreaBtn,
      setSelectedPlaceId,
      setIsLoading,
    ]
  );

  const executeForYou = React.useCallback(
    async (submittedQuery: string) => {
      if (!isAuthenticated || authStatus !== "authenticated") return;
      if (sectionsEnabled && !submittedQuery.trim()) {
        await executeSections(null);
        return;
      }
      cancelSections();
      setSectionDetail(null);
      recommendationControllerRef.current?.abort();
      const controller = new AbortController();
      recommendationControllerRef.current = controller;
      const requestId = ++recommendationRequestIdRef.current;
      setIsLoading(true);
      explicitSearchPendingRef.current = true;
      try {
        const response = await getExploreForYou({
          destinationId: currentDestination.id,
          query: submittedQuery,
          sessionId,
          limit: 48,
          signal: controller.signal,
        });
        if (
          requestId !== recommendationRequestIdRef.current ||
          controller.signal.aborted
        ) {
          return;
        }
        const nextPlaces = response.items.map((item) => item.place);
        
        setPlaces(nextPlaces);
        setCurrentPage(1);
        
        if (nextPlaces.length > 0) {
          cacheCategoryResult(
            `${currentDestination.id}:for-you:${submittedQuery.trim()}`,
            nextPlaces,
          );
        }
        
        setSelectedPlaceId((previous) =>
          previous && nextPlaces.some((place) => place.id === previous)
            ? previous
            : null,
        );
        
        setRecommendationMeta({
          recommendationId: response.recommendationId,
          ranks: Object.fromEntries(
            response.items.map((item) => [item.place.id, item.rank]),
          ),
          fallbackLevel: response.fallbackLevel,
          stale: response.stale,
        });
        
        if (nextPlaces.length > 0) {
          feedbackKeysRef.current.clear();
        }
        setShowExploreAreaBtn(false);
      } catch (error: unknown) {
        if (
          requestId === recommendationRequestIdRef.current &&
          (error as Error)?.name !== "AbortError"
        ) {
          if (process.env.NODE_ENV === "development") {
            console.warn("[PlaceDiscovery] Recommendation unavailable; preserving current feed", {
              operation: "explore_for_you",
            });
          }
          // Keep the last compatible feed. The server owns deterministic recommendation fallback.
        }
      } finally {
        if (
          requestId === recommendationRequestIdRef.current &&
          recommendationControllerRef.current === controller
        ) {
          recommendationControllerRef.current = null;
          explicitSearchPendingRef.current = false;
          initialSearchPendingRef.current = false;
          setIsLoading(false);
        }
      }
    }, [
    isAuthenticated,
    authStatus,
    currentDestination.id,
    sessionId,
    sectionsEnabled,
    executeSections,
    cancelSections,
    cacheCategoryResult,
    setIsLoading,
    setPlaces,
    setRecommendationMeta,
    setSelectedPlaceId,
    setShowExploreAreaBtn,
  ],
  );

  const executeForYouRef = React.useRef(executeForYou);
  const executeSearchRef = React.useRef(executeSearch);

  React.useEffect(() => {
    executeForYouRef.current = executeForYou;
    executeSearchRef.current = executeSearch;
  }, [executeForYou, executeSearch]);

  React.useEffect(() => {
    const nextUserId = userId;
    if (loadedUserId === nextUserId) return;
    recommendationControllerRef.current?.abort();
    recommendationRequestIdRef.current += 1;
    cancelSections();
    resetExploreState(nextUserId);
  }, [
    userId,
    loadedUserId,
    resetExploreState,
    cancelSections,
  ]);

  // Initial load
  React.useEffect(() => {
    if (authStatus === "checking") return;
    if (hasInitialFetched && !(sectionsEnabled && initialSearchPendingRef.current)) return;

    initialSearchPendingRef.current = false;
    setHasInitialFetched(true);
    if (isAuthenticated) {
      void executeForYouRef.current("");
    } else {
      void executeSearchRef.current(currentDestination.defaultQuery, false, false);
    }
  }, [
    authStatus,
    isAuthenticated,
    currentDestination.defaultQuery,
    hasInitialFetched,
    setHasInitialFetched,
    sectionsEnabled,
  ]);

  React.useEffect(() => {
    return () => {
      if (viewportDebounceTimer.current) {
        clearTimeout(viewportDebounceTimer.current);
      }
      explicitSearchRequestIdRef.current += 1;
      viewportSearchRequestIdRef.current += 1;
      explicitSearchControllerRef.current?.abort();
      viewportSearchControllerRef.current?.abort();
      recommendationControllerRef.current?.abort();
    };
  }, []);

  // Handle Destination Switcher (e.g. Hue, Da Nang, Hoi An)
  const handleSelectDestination = (dest: DestinationPreset) => {
    cancelSections();
    recommendationControllerRef.current?.abort();
    recommendationRequestIdRef.current += 1;
    explicitSearchControllerRef.current?.abort();
    explicitSearchRequestIdRef.current += 1;
    viewportSearchControllerRef.current?.abort();
    viewportSearchRequestIdRef.current += 1;
    setSectionDetail(null);
    previewScrollRef.current = 0;
    setCurrentDestination(dest);
    setQuery("");
    setCommittedQuery("");
    setActiveCategoryId("for-you");
    activeCategoryQueryRef.current = dest.defaultQuery;
    currentViewportRef.current = {
      lat: dest.lat,
      lng: dest.lng,
      zoom: 13,
      radius: 12000,
    };
    inMemoryGridCacheRef.current.clear();
    setPlaces([]);
    setHasInitialFetched(false);
    setRecommendationMeta(null);
    setCurrentPage(1);
  };

  // Handle category tab switch (Food, Cafés, Stays, Attractions).
  const handleSelectCategory = (tab: CategoryTabItem) => {
    if (sectionsEnabled) {
      if (groupedPreview) previewScrollRef.current = feedScrollRef.current?.scrollTop ?? 0;
      setActiveCategoryId(tab.id);
      setQuery("");
      setCommittedQuery("");
      void executeSections((tab.category as DiscoverySection | undefined) ?? null);
      return;
    }
    setActiveCategoryId(tab.id);
    setCurrentPage(1);
    if (tab.id === "for-you") {
      setQuery("");
      setCommittedQuery("");
      const cachedForYou = getCachedCategoryResult(
        `${currentDestination.id}:for-you:`,
      );
      if (cachedForYou !== undefined) {
        setPlaces(cachedForYou);
        setCurrentPage(1);
        setIsLoading(false);
        setShowExploreAreaBtn(false);
        return;
      }
      setPlaces([]);
      setRecommendationMeta(null);
      if (isAuthenticated) {
        void executeForYou("");
      } else {
        void executeSearch(currentDestination.defaultQuery, false, false, tab.id);
      }
      return;
    }
    setQuery("");
    setCommittedQuery("");
    setRecommendationMeta(null);
    const combinedQuery = `${tab.queryKeyword} ở ${currentDestination.name}`;
    activeCategoryQueryRef.current = combinedQuery;

    const cacheKey = `${currentDestination.id}:${tab.id}:`;
    const cached = getCachedCategoryResult(cacheKey);
    if (cached !== undefined) {
      setPlaces(cached);
      setCurrentPage(1);
      setIsLoading(false);
      setShowExploreAreaBtn(false);
      return;
    }

    setPlaces([]);
    executeSearch(combinedQuery, false, true, tab.id);
  };

  // Viewport change on map pan/zoom
  const handleViewportChange = React.useCallback(
    (viewport: { lat: number; lng: number; zoom: number; radius: number }) => {
      currentViewportRef.current = viewport;
      if (activeCategoryId === "for-you" || (sectionsEnabled && !committedQuery)) {
        setShowExploreAreaBtn(false);
        return;
      }
      setShowExploreAreaBtn(true);

      const activeQ =
        query.trim() ||
        activeCategoryQueryRef.current ||
        currentDestination.defaultQuery;
      const gridKey = `${activeQ}_${viewport.lat.toFixed(2)}_${viewport.lng.toFixed(2)}_${Math.round(viewport.zoom)}`;

      if (inMemoryGridCacheRef.current.has(gridKey)) {
        setShowExploreAreaBtn(false);
        return;
      }

      if (viewportDebounceTimer.current) {
        clearTimeout(viewportDebounceTimer.current);
      }

      // Idle debounced search
      viewportDebounceTimer.current = setTimeout(async () => {
        viewportDebounceTimer.current = null;
        if (initialSearchPendingRef.current || explicitSearchPendingRef.current) return;

        viewportSearchControllerRef.current?.abort();
        const controller = new AbortController();
        viewportSearchControllerRef.current = controller;
        const requestId = ++viewportSearchRequestIdRef.current;

        try {
          const res = await searchPlaces({
            q: activeQ,
            category: EXPLORE_CATEGORY_TABS.find((tab) => tab.id === activeCategoryId)
              ?.category,
            lat: viewport.lat,
            lng: viewport.lng,
            radius: viewport.radius,
            limit: 48,
            signal: controller.signal,
          });

          if (
            requestId === viewportSearchRequestIdRef.current &&
            !controller.signal.aborted &&
            !explicitSearchPendingRef.current &&
            res.success &&
            Array.isArray(res.data) &&
            res.data.length > 0
          ) {
            inMemoryGridCacheRef.current.add(gridKey);
            setShowExploreAreaBtn(false);
            setCurrentPage(1);
            setPlaces((prev) => {
              const map = new Map<string, Place>();
              prev.forEach((p) => map.set(p.id, p));
              res.data.forEach((p) => map.set(p.id, p));
              return Array.from(map.values());
            });
          }
        } catch (err: unknown) {
          if (
            requestId === viewportSearchRequestIdRef.current &&
            (err as Error)?.name !== "AbortError"
          ) {
            if (process.env.NODE_ENV === "development") {
              console.warn("[PlaceDiscovery] Viewport search failed", { operation: "viewport_search" });
            }
          }
        } finally {
          if (
            requestId === viewportSearchRequestIdRef.current &&
            viewportSearchControllerRef.current === controller
          ) {
            viewportSearchControllerRef.current = null;
          }
        }
      }, 700);
    },
    [
      query,
      currentDestination,
      activeCategoryId,
      sectionsEnabled,
      committedQuery,
      setPlaces,
      setShowExploreAreaBtn,
    ]
  );

  const handleManualExploreArea = () => {
    if (activeCategoryId === "for-you" && isAuthenticated) {
      void executeForYou(committedQuery);
      return;
    }
    executeSearch(
      query || activeCategoryQueryRef.current || currentDestination.defaultQuery,
      false,
      true
    );
  };

  const handleSelectPlace = (id: string | null) => {
    setSelectedPlaceId(id);
  };

  const isNameMatch = React.useCallback(
    (nameA: string, nameB: string): boolean => {
      const normalize = (s: string) =>
        s
          .normalize("NFD")
          .replace(/[\u0300-\u036f]/g, "")
          .replace(/đ/gi, "d")
          .toLowerCase()
          .trim();

      const a = normalize(nameA);
      const b = normalize(nameB);
      if (a === b || a.includes(b) || b.includes(a)) return true;

      const tokensA = a.split(/[\s,\-_/.]+/).filter((t) => t.length >= 2);
      const tokensB = b.split(/[\s,\-_/.]+/).filter((t) => t.length >= 2);
      const shorter = tokensA.length <= tokensB.length ? tokensA : tokensB;
      const longerSet = new Set(
        tokensA.length > tokensB.length ? tokensA : tokensB
      );
      if (shorter.length === 0) return false;
      return shorter.filter((t) => longerSet.has(t)).length / shorter.length >= 0.5;
    },
    []
  );

  const handleAddAndSelectPlace = React.useCallback(
    async (place: Place) => {
      setSelectedPlaceId(place.id);
      setPlaces((prev) => {
        if (
          !prev.some(
            (p) =>
              p.id === place.id ||
              (p.name === place.name &&
                Math.abs((p.location?.lat || 0) - (place.location?.lat || 0)) < 0.001)
          )
        ) {
          return [place, ...prev];
        }
        return prev;
      });

      if (place.name && place.location) {
        try {
          const res = await searchPlaces({
            q: place.name,
            lat: place.location.lat,
            lng: place.location.lng,
            radius: 2000,
            limit: 5,
          });
          if (res.success && Array.isArray(res.data) && res.data.length > 0) {
            const match = res.data.find((candidate) => {
              if (!candidate.name) return false;
              if (!isNameMatch(place.name, candidate.name)) return false;
              return true;
            });
            if (match) {
              const enriched: Place = {
                ...place,
                ...match,
                id: place.id,
                providerPlaceId: match.providerPlaceId || match.id,
                address: match.address || place.address,
                categories:
                  match.categories && match.categories.length > 0
                    ? match.categories
                    : place.categories,
              };
              setPlaces((prev) =>
                prev.map((p) => (p.id === place.id ? enriched : p))
              );
            }
          }
        } catch {
          if (process.env.NODE_ENV === "development") {
            console.warn("[PlaceDiscovery] Background enrichment failed", {
              operation: "place_enrichment",
            });
          }
        }
      }
    },
    [isNameMatch, setPlaces, setSelectedPlaceId]
  );

  const handleOpenDetails = React.useCallback(
    async (
      place: Place,
      openImmediately: boolean = true,
      addToFeed: boolean = true,
    ) => {
      const lookupId =
        place.providerPlaceId && !place.providerPlaceId.startsWith("poi_")
          ? place.providerPlaceId
          : place.id;
      setSelectedPlaceId(place.id);

      if (addToFeed) {
        setPlaces((prev) => {
          if (
            !prev.some(
              (p) =>
                p.id === place.id ||
                (p.name === place.name &&
                  Math.abs((p.location?.lat || 0) - (place.location?.lat || 0)) < 0.001)
            )
          ) {
            return [place, ...prev];
          }
          return prev;
        });
      }

      const cached = lookupId ? detailsCacheRef.current[lookupId] : undefined;
      const photoEnabled = process.env.NEXT_PUBLIC_PLACE_PHOTOS_ENABLED === "true";
      const photoCheckedAt = lookupId ? photoCheckedAtRef.current[lookupId] : undefined;
      if (cached && (!photoEnabled || hasFreshPhotoLookup(cached, photoCheckedAt))) {
        setDetailPlace(cached);
        setIsDetailOpen(true);
        setIsLoadingDetails(false);
        return;
      }

      if (openImmediately) {
        setDetailPlace(place);
        setIsDetailOpen(true);
      }

      const existingPhoto = approvedPhotoGallery(place.photoGallery, place.primaryPhoto)[0];
      const existingPhotoCheckedAt = existingPhoto ? Date.parse(existingPhoto.fetchedAt) : undefined;
      const hasFullRichData =
        place.reviews &&
        place.reviews.length > 0 &&
        place.openingHours &&
        (!photoEnabled || hasFreshPhotoLookup(place, existingPhotoCheckedAt));

      if (hasFullRichData) {
        if (lookupId) {
          detailsCacheRef.current[lookupId] = place;
          if (photoEnabled && existingPhotoCheckedAt !== undefined) {
            photoCheckedAtRef.current[lookupId] = existingPhotoCheckedAt;
          }
        }
        setDetailPlace(place);
        setIsDetailOpen(true);
        setIsLoadingDetails(false);
        return;
      }

      if (!lookupId || inflightRef.current.has(lookupId)) {
        if (!openImmediately) {
          setDetailPlace(place);
          setIsDetailOpen(true);
        }
        return;
      }

      inflightRef.current.add(lookupId);
      setIsLoadingDetails(true);

      try {
        const res = await getPlaceDetails(
          lookupId,
          place.name,
          place.location?.lat,
          place.location?.lng,
          undefined,
          photoEnabled
        );
        if (res && res.success && res.data) {
          const enriched = photoEnabled
            ? { ...place, ...res.data, primaryPhoto: res.data.primaryPhoto, photoGallery: res.data.photoGallery }
            : { ...place, ...res.data };
          detailsCacheRef.current[lookupId] = enriched;
          if (photoEnabled) photoCheckedAtRef.current[lookupId] = Date.now();

          setDetailPlace(enriched);
          setIsDetailOpen(true);

          setPlaces((prevPlaces) =>
            prevPlaces.map((p) =>
              p.id === place.id || p.providerPlaceId === place.providerPlaceId
                ? enriched
                : p
            )
          );
        } else if (!openImmediately) {
          setDetailPlace(place);
          setIsDetailOpen(true);
        }
      } catch {
        if (process.env.NODE_ENV === "development") {
          console.warn("[PlaceDiscovery] Details fetch failed", { operation: "place_details" });
        }
        if (!openImmediately) {
          setDetailPlace(place);
          setIsDetailOpen(true);
        }
      } finally {
        inflightRef.current.delete(lookupId);
        setIsLoadingDetails(false);
      }
    },
    [
      setDetailPlace,
      setIsDetailOpen,
      setIsLoadingDetails,
      setPlaces,
      setSelectedPlaceId,
    ]
  );

  const [saveDialogPlace, setSaveDialogPlace] = React.useState<Place | null>(null);
  const [tripDialogPlace, setTripDialogPlace] = React.useState<Place | null>(null);

  const emitFeedback = React.useCallback(
    async (
      placeId: string,
      eventType: RecommendationEventType,
    ) => {
      if (!isAuthenticated) return;
      const position = recommendationRanks[placeId];
      if (!recommendationId || !position) return;
      const key = `${recommendationId}:${placeId}:${eventType}`;
      const isWeakEvent =
        eventType === "IMPRESSION" ||
        eventType === "CLICK" ||
        eventType === "DETAIL_VIEW";
      if (isWeakEvent) {
        if (feedbackKeysRef.current.has(key)) return;
        const queued = feedbackBufferRef.current?.enqueue({
          recommendationId,
          placeId,
          eventType: eventType as WeakRecommendationEventType,
          position,
        });
        if (queued) feedbackKeysRef.current.add(key);
        return;
      }
      try {
        await recordRecommendationEvent({
          recommendationId,
          placeId,
          eventType,
          position,
          idempotencyKey: crypto.randomUUID(),
        });
      } catch {
        // Telemetry failure must not roll back the completed user action.
      }
    },
    [isAuthenticated, recommendationId, recommendationRanks],
  );

  const handleToggleFavorite = React.useCallback(
    (placeId: string) => {
      const place =
        (detailPlace?.id === placeId ? detailPlace : null) ??
        places.find((candidate) => candidate.id === placeId) ??
        null;
      setSaveDialogPlace(place);
    },
    [detailPlace, places],
  );

  const handleAddToTrip = React.useCallback(
    (place: Place) => {
      setTripDialogPlace(place);
    },
    [],
  );

  const handleSelectCard = React.useCallback(
    (place: Place) => {
      setSelectedPlaceId(place.id);
      void emitFeedback(place.id, "CLICK");
      void handleOpenDetails(place);
    },
    [emitFeedback, handleOpenDetails, setSelectedPlaceId],
  );

  const handleOpenDetailsForPlace = React.useCallback(
    (place: Place) => {
      void handleOpenDetails(place);
    },
    [handleOpenDetails]
  );

  const handleMapAddAndSelectPlace = React.useCallback(
    async (place: Place) => {
      if (activeCategoryId === "for-you") {
        setSelectedPlaceId(place.id);
        await handleOpenDetails(place, true, false);
        return;
      }
      await handleAddAndSelectPlace(place);
    },
    [
      activeCategoryId,
      handleAddAndSelectPlace,
      handleOpenDetails,
      setSelectedPlaceId,
    ],
  );

  const handleMapViewDetails = React.useCallback(
    async (place: Place) => {
      await handleOpenDetails(place, true, activeCategoryId !== "for-you");
    },
    [activeCategoryId, handleOpenDetails],
  );

  const totalPages = Math.max(1, Math.ceil(places.length / PLACES_PER_PAGE));
  const displayedPage = Math.min(currentPage, totalPages);
  const pagePlaces = React.useMemo(
    () =>
      places.slice(
        (displayedPage - 1) * PLACES_PER_PAGE,
        displayedPage * PLACES_PER_PAGE,
      ),
    [displayedPage, places],
  );
  const visiblePlaceRefs = React.useMemo(
    () => [...pagePlaces.map((place) => place.id), ...(detailPlace ? [detailPlace.id] : [])],
    [detailPlace, pagePlaces],
  );
  const { savedByPlace, tripsByPlace } = usePlaceActions(visiblePlaceRefs);

  React.useEffect(() => {
    if (
      !isAuthenticated ||
      !isDetailOpen ||
      !detailPlace ||
      !recommendationId ||
      !recommendationRanks[detailPlace.id]
    ) {
      return;
    }
    const timer = new MeaningfulViewTimer(
      () => void emitFeedback(detailPlace.id, "DETAIL_VIEW"),
      () => document.visibilityState === "visible",
    );
    const handleVisibility = () => timer.restart();
    document.addEventListener("visibilitychange", handleVisibility);
    timer.restart();
    return () => {
      document.removeEventListener("visibilitychange", handleVisibility);
      timer.cancel();
    };
  }, [
    detailPlace,
    emitFeedback,
    isAuthenticated,
    isDetailOpen,
    recommendationId,
    recommendationRanks,
  ]);

  React.useEffect(() => {
    if (!isAuthenticated || !recommendationId || pagePlaces.length === 0) return;

    const timers: NodeJS.Timeout[] = [];
    pagePlaces.forEach((place, index) => {
      if (recommendationRanks[place.id]) {
        const timer = setTimeout(() => {
          void emitFeedback(place.id, "IMPRESSION");
        }, index * 60);
        timers.push(timer);
      }
    });
    return () => {
      timers.forEach(clearTimeout);
    };
  }, [emitFeedback, isAuthenticated, pagePlaces, recommendationId, recommendationRanks]);

  const changePage = React.useCallback(
    (page: number) => {
      setCurrentPage(Math.min(Math.max(page, 1), totalPages));
      setSelectedPlaceId(null);
      feedHeadingRef.current?.scrollIntoView?.({ behavior: "smooth", block: "start" });
    },
    [setSelectedPlaceId, totalPages],
  );

  const activeCategoryTitle = React.useMemo(() => {
    if (sectionsEnabled && sectionDetail && !committedQuery) return t(SECTION_LABELS[sectionDetail]);
    const tab = EXPLORE_CATEGORY_TABS.find((t) => t.id === activeCategoryId);
    if (!tab) return t("places.categories.food", { defaultValue: "Food" });
    const catKey = tab.id === "for-you" ? "forYou" : tab.id;
    return t(`places.categories.${catKey}`, { defaultValue: tab.label });
  }, [activeCategoryId, t, sectionsEnabled, sectionDetail, committedQuery]);

  return (
    <div className="relative flex flex-col lg:flex-row h-full w-full overflow-hidden bg-background">
      {/* Mobile Tab Switcher (Floating at bottom center on mobile/tablet) */}
      <div className="lg:hidden absolute bottom-4 left-1/2 -translate-x-1/2 z-40 flex items-center rounded-full bg-background/95 border border-border/80 shadow-lg p-1">
        <button
          type="button"
          onClick={() => setMobileTab("list")}
          className={cn(
            "flex items-center gap-1.5 px-4 py-1.5 rounded-full text-xs font-semibold transition-colors",
            mobileTab === "list"
              ? "bg-primary text-primary-foreground shadow-2xs"
              : "text-muted-foreground hover:text-foreground"
          )}
        >
          <ListFilter className="h-3.5 w-3.5" />
          <span>{t("places.listTab", { defaultValue: "List" })}</span>
        </button>
        <button
          type="button"
          onClick={() => setMobileTab("map")}
          className={cn(
            "flex items-center gap-1.5 px-4 py-1.5 rounded-full text-xs font-semibold transition-colors",
            mobileTab === "map"
              ? "bg-primary text-primary-foreground shadow-2xs"
              : "text-muted-foreground hover:text-foreground"
          )}
        >
          <MapIcon className="h-3.5 w-3.5" />
          <span>{t("places.mapTab", { defaultValue: "Map" })}</span>
        </button>
      </div>

      {/* LEFT PANEL: Explore Feed & Controls (Mindtrip 2-Column Cards) */}
      <Resizable
        as="div"
        size={{
          width: !panel.isDesktop ? "100%" : (panel.width ?? ""),
          height: "100%",
        }}
        minWidth={panel.isDesktop ? PANEL_MIN_WIDTH : undefined}
        maxWidth={panel.isDesktop ? "75%" : undefined}
        enable={panel.isDesktop ? { right: true } : false}
        onResizeStart={(_event, _direction, element) => panel.persist(element.offsetWidth)}
        onResizeStop={(_event, _direction, element) => panel.persist(element.offsetWidth)}
        handleStyles={{ right: { width: 12, right: -6, zIndex: 30 } }}
        handleComponent={{
          right: (
            <div
              role="separator"
              aria-orientation="vertical"
              aria-label={t("places.resizePanel")}
              title={t("places.resizePanel")}
              onDoubleClick={() => panel.persist(null)}
              className="group flex h-full w-full items-center justify-center"
            >
              <span className="h-12 w-1.5 rounded-full bg-border shadow-xs transition-colors group-hover:bg-foreground/40 group-active:bg-foreground/60" />
            </div>
          ),
        }}
        style={isPanelCollapsed ? { display: "none" } : undefined}
        className={cn(
          "!h-full shrink-0 border-r border-border/70",
          panel.width === null && "lg:!w-[48%] xl:!w-[46%]",
          mobileTab === "map" && "max-lg:!hidden"
        )}
      >
      <div
        ref={feedScrollRef}
        className="h-full w-full overflow-y-auto scrollbar-thin px-4 py-4 sm:px-6 sm:py-5 flex flex-col"
      >
        {/* Feed Header */}
        <ExploreFeedHeader
          currentDestination={currentDestination}
          onSelectDestination={handleSelectDestination}
          searchQuery={query}
          onSearchChange={setQuery}
          onSearchSubmit={(val) => {
            const normalized = val.trim();
            if (sectionsEnabled) {
              setActiveCategoryId("for-you");
              setCommittedQuery(normalized);
              void executeForYou(normalized);
              return;
            }
            if (activeCategoryId === "for-you" && isAuthenticated) {
              setCommittedQuery(normalized);
              void executeForYou(normalized);
              return;
            }
            void executeSearch(normalized, true, false);
          }}
          onSelectPlace={async (place) => {
            setSelectedPlaceId(place.id);
            await handleOpenDetails(
              place,
              false,
              activeCategoryId !== "for-you",
            );
          }}
          activeCategoryId={activeCategoryId}
          onSelectCategory={handleSelectCategory}
          isLoading={isLoading}
          className="shrink-0 mb-4"
        />

        {/* Section Heading & Result Count */}
        {activeCategoryId === "for-you" &&
          (recommendationIsStale ||
            recommendationFallbackLevel === "DESTINATION_BASELINE" ||
            recommendationFallbackLevel === "RELAXED_RETRIEVAL") && (
            <p className="mb-2 rounded-xl bg-muted/60 px-3 py-2 text-xs text-muted-foreground">
              {recommendationIsStale
                ? t("places.forYouShowingSaved")
                : recommendationFallbackLevel === "DESTINATION_BASELINE"
                  ? t("places.forYouRelatedAlternatives")
                  : t("places.forYouExpandedArea")}
            </p>
          )}
        <div
          ref={feedHeadingRef}
          tabIndex={-1}
          className="flex items-center justify-between gap-2 pt-1 pb-3 shrink-0"
        >
          <h2 className={cn("text-xl sm:text-2xl font-bold tracking-tight text-foreground", groupedPreview && "sr-only")}>
            {activeCategoryTitle}
          </h2>
          <span className="text-xs text-muted-foreground font-medium">
            {t("places.placesCount", { count: places.length })}
          </span>
        </div>

        {sectionsEnabled && sectionDetail && !committedQuery && <Button variant="ghost" className="mb-4 self-start" onClick={() => {
          setActiveCategoryId("for-you"); setQuery(""); setCommittedQuery(""); void executeSections(null);
        }}><ChevronLeft className="mr-1 h-4 w-4" />{t("places.discoverySections.back")}</Button>}

        {/* 2-Column Grid of Mindtrip Place Cards */}
        {groupedPreview ? <ForYouSections
          feed={sectionFeed.response}
          loading={isLoading || sectionFeed.loading}
          error={sectionFeed.error}
          onRetry={() => { void executeSections(null, true); }}
          onMore={(category) => {
            previewScrollRef.current = feedScrollRef.current?.scrollTop ?? 0;
            const tab = EXPLORE_CATEGORY_TABS.find((tab) => tab.category === category);
            setActiveCategoryId(tab?.id ?? "for-you");
            void executeSections(category);
          }}
          renderCard={(place) => <MindtripPlaceCard key={place.id} place={place}
            isSelected={selectedPlaceId === place.id}
            isFavorite={savedByPlace.get(place.id)?.saved ?? false}
            isAddedToTrip={tripsByPlace.get(place.id)?.added ?? false}
            onToggleFavorite={handleToggleFavorite} onAddToTrip={handleAddToTrip}
            onClick={() => handleSelectCard(place)} onViewDetails={() => handleOpenDetailsForPlace(place)} />}
        /> : sectionsEnabled && sectionDetail && (sectionFeed.error || sectionFeed.response?.sections.some((section) => section.status === "ERROR")) ? <div role="alert" className="rounded-xl border border-border p-4 text-sm">
          <p>{t("places.discoverySections.loadError")}</p><Button variant="outline" className="mt-3" onClick={() => { void executeSections(sectionDetail, true); }}>{t("common.retry")}</Button>
        </div> : isLoading && places.length === 0 ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5 flex-1 min-h-[400px]">
            {[1, 2, 3, 4, 5, 6].map((idx) => (
              <div
                key={idx}
                className="flex flex-col rounded-2xl border border-border/50 bg-card overflow-hidden animate-pulse shadow-xs"
              >
                <div className="aspect-[4/3] min-h-[160px] w-full bg-muted" />
                <div className="p-3.5 space-y-2">
                  <div className="h-4 w-3/4 rounded bg-muted" />
                  <div className="h-3 w-1/2 rounded bg-muted" />
                  <div className="h-3 w-1/3 rounded bg-muted" />
                </div>
              </div>
            ))}
          </div>
        ) : places.length === 0 ? (
          <div className="flex flex-col items-center justify-center p-8 text-center flex-1 text-muted-foreground space-y-3 min-h-[300px]">
            <Compass className="h-10 w-10 text-muted-foreground/60 stroke-1" />
            <div>
              <p className="font-semibold text-sm text-foreground">
                {t("places.noPlacesFound", { defaultValue: "No places found" })}
              </p>
              <p className="text-xs text-muted-foreground mt-1">
                {t("places.noPlacesFoundHint", {
                  defaultValue: "Try changing search keywords or selecting another category",
                })}
              </p>
            </div>
            <button
              type="button"
              onClick={() => {
                setQuery("");
                setCommittedQuery("");
                setActiveCategoryId("for-you");
                if (isAuthenticated) void executeForYou("");
                else void executeSearch(currentDestination.defaultQuery, false, false);
              }}
              className="mt-2 inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full border border-border text-xs font-semibold text-foreground hover:bg-muted transition-colors cursor-pointer"
            >
              <RotateCcw className="h-3.5 w-3.5" />
              <span>{t("places.resetFilters", { defaultValue: "Reset filters" })}</span>
            </button>
          </div>
        ) : (
          <div
            className={cn(
              "grid grid-cols-1 sm:grid-cols-2 gap-x-4 gap-y-7 pb-16 lg:pb-8 shrink-0 transition-opacity duration-200",
              isLoading && places.length > 0 && "opacity-60 pointer-events-none"
            )}
          >
            {pagePlaces.map((place) => (
              <MindtripPlaceCard
                key={place.id}
                place={place}
                isSelected={selectedPlaceId === place.id}
                isFavorite={savedByPlace.get(place.id)?.saved ?? false}
                isAddedToTrip={tripsByPlace.get(place.id)?.added ?? false}
                onToggleFavorite={handleToggleFavorite}
                onAddToTrip={handleAddToTrip}
                onClick={() => handleSelectCard(place)}
                onViewDetails={() => handleOpenDetailsForPlace(place)}
              />
            ))}
            {totalPages > 1 && (
              <nav
                aria-label={t("places.pageOf", {
                  page: displayedPage,
                  total: totalPages,
                })}
                className="col-span-full flex items-center justify-center gap-5 pt-3"
              >
                <button
                  type="button"
                  aria-label={t("places.previousPage")}
                  disabled={displayedPage === 1}
                  onClick={() => changePage(displayedPage - 1)}
                  className="inline-flex h-10 w-10 items-center justify-center rounded-full border border-border bg-background transition-colors hover:bg-muted disabled:cursor-not-allowed disabled:opacity-35"
                >
                  <ChevronLeft className="h-5 w-5" />
                </button>
                <span className="min-w-24 text-center text-sm font-medium text-muted-foreground">
                  {t("places.pageOf", { page: displayedPage, total: totalPages })}
                </span>
                <button
                  type="button"
                  aria-label={t("places.nextPage")}
                  disabled={displayedPage === totalPages}
                  onClick={() => changePage(displayedPage + 1)}
                  className="inline-flex h-10 w-10 items-center justify-center rounded-full border border-border bg-background transition-colors hover:bg-muted disabled:cursor-not-allowed disabled:opacity-35"
                >
                  <ChevronRight className="h-5 w-5" />
                </button>
              </nav>
            )}
          </div>
        )}
      </div>
      </Resizable>

      {/* RIGHT PANEL: Interactive Map Canvas & Place Detail Overlay */}
      <div
        className={cn(
          "h-full relative overflow-hidden flex-1 min-w-0 w-full",
          mobileTab === "list" && !isPanelCollapsed && !isDetailOpen ? "hidden lg:block" : "block"
        )}
      >
        <MapVinaContainer
          places={pagePlaces}
          selectedPlaceId={selectedPlaceId}
          onSelectPlace={handleSelectPlace}
          onAddAndSelectPlace={handleMapAddAndSelectPlace}
          onViewDetails={handleMapViewDetails}
          onViewportChange={handleViewportChange}
          center={[currentDestination.lng, currentDestination.lat]}
          zoom={13}
          showExploreThisArea={showExploreAreaBtn}
          onExploreAreaClick={handleManualExploreArea}
          onToggleCollapsePanel={() => setIsPanelCollapsed((prev) => !prev)}
          isPanelCollapsed={isPanelCollapsed}
          weatherText={`⛅ 79°F ${t("places.weatherBrokenClouds", { defaultValue: "Broken clouds" })}`}
          className={cn(
            "h-full w-full rounded-r-none border-0 shadow-none",
            isPanelCollapsed ? "rounded-none" : "rounded-l-2xl lg:rounded-l-3xl",
          )}
        />

        {/* Place Detail Map Overlay (Mindtrip 1:1) */}
        {isDetailOpen && detailPlace && (
          <PlaceDetailOverlay
            place={detailPlace}
            isLoadingDetails={isLoadingDetails}
            isFavorite={savedByPlace.get(detailPlace.id)?.saved ?? false}
            isAddedToTrip={tripsByPlace.get(detailPlace.id)?.added ?? false}
            onClose={() => {
              setIsDetailOpen(false);
              setIsLoadingDetails(false);
            }}
            onToggleFavorite={handleToggleFavorite}
            onAddToTrip={handleAddToTrip}
            isPanelCollapsed={isPanelCollapsed}
            onTogglePanel={() => setIsPanelCollapsed((prev) => !prev)}
          />
        )}
      </div>

      <SaveToCollectionDialog
        key={
          saveDialogPlace
            ? `${saveDialogPlace.id}:${[...(savedByPlace.get(saveDialogPlace.id)?.collectionIds ?? [])].sort().join(",")}`
            : "closed-save-dialog"
        }
        place={saveDialogPlace}
        open={saveDialogPlace !== null}
        selectedCollectionIds={
          saveDialogPlace
            ? savedByPlace.get(saveDialogPlace.id)?.collectionIds ?? []
            : []
        }
        onOpenChange={(open) => !open && setSaveDialogPlace(null)}
        onSaved={(saved) => {
          if (saveDialogPlace) void emitFeedback(saveDialogPlace.id, saved ? "SAVE" : "UNSAVE");
        }}
      />
      <AddToTripDialog
        key={
          tripDialogPlace
            ? `${tripDialogPlace.id}:${[...(tripsByPlace.get(tripDialogPlace.id)?.tripIds ?? [])].sort().join(",")}`
            : "closed-trip-dialog"
        }
        place={tripDialogPlace}
        open={tripDialogPlace !== null}
        selectedTripIds={
          tripDialogPlace ? tripsByPlace.get(tripDialogPlace.id)?.tripIds ?? [] : []
        }
        onOpenChange={(open) => !open && setTripDialogPlace(null)}
        onAdded={(added) => {
          if (tripDialogPlace) void emitFeedback(tripDialogPlace.id, added ? "ADD_TO_TRIP" : "REMOVE_FROM_TRIP");
        }}
      />
    </div>
  );
}
