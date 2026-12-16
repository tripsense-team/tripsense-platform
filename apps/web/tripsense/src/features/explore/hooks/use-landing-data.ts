"use client";

import * as React from "react";
import type { Place } from "@/features/places";
import type { SocialPost } from "@/features/social-post/types";
import {
  fetchLandingCommunityPosts,
  fetchLandingHotPlaces,
} from "../services/landing-api";
import type { LandingCategoryGroup, LandingDataState } from "../types/landing";

export function useLandingData(enabled = true): LandingDataState {
  const [placesState, setPlacesState] = React.useState<{
    loaded: boolean;
    places: Place[];
    groups: LandingCategoryGroup[];
  }>({
    loaded: false,
    places: [],
    groups: [],
  });
  const [socialState, setSocialState] = React.useState<{
    loaded: boolean;
    posts: SocialPost[];
  }>({
    loaded: false,
    posts: [],
  });

  React.useEffect(() => {
    if (!enabled) return;

    const controller = new AbortController();

    fetchLandingHotPlaces(controller.signal)
      .then((res) => {
        if (controller.signal.aborted) return;
        setPlacesState({
          loaded: true,
          places: res.places,
          groups: res.groups,
        });
      })
      .catch(() => {
        if (!controller.signal.aborted) {
          setPlacesState({ loaded: true, places: [], groups: [] });
        }
      });

    fetchLandingCommunityPosts(6, controller.signal)
      .then((posts) => {
        if (controller.signal.aborted) return;
        setSocialState({ loaded: true, posts });
      })
      .catch(() => {
        if (!controller.signal.aborted) {
          setSocialState({ loaded: true, posts: [] });
        }
      });

    return () => controller.abort();
  }, [enabled]);

  const hotPlaces = placesState.places;
  const groups = placesState.groups;
  const communityPosts = socialState.posts;
  const isLoadingPlaces = enabled && !placesState.loaded;
  const isLoadingSocial = enabled && !socialState.loaded;

  const heroPlace = React.useMemo(() => hotPlaces[0] ?? null, [hotPlaces]);

  // Ảnh 3: Top 3 hottest places in DB
  const samplePlaces = React.useMemo(
    () => hotPlaces.slice(0, 3),
    [hotPlaces],
  );

  // Ảnh 4: Next 3 hottest places in DB (always fills up to 3 cards)
  const popularPlaces = React.useMemo(() => {
    const nextThree = hotPlaces.slice(3, 6);
    if (nextThree.length === 3) return nextThree;
    return hotPlaces.slice(-3);
  }, [hotPlaces]);

  const aiPreviewPlaces = React.useMemo(() => {
    const picks: Place[] = [];
    const seen = new Set<string>();
    const preferredOrder = ["ATTRACTION", "FOOD", "CAFE", "STAY"] as const;

    for (const cat of preferredOrder) {
      const group = groups.find((g) => g.category === cat);
      const match = group?.places?.find((p) => !seen.has(p.id));
      if (match) {
        seen.add(match.id);
        picks.push(match);
      }
      if (picks.length >= 2) break;
    }

    if (picks.length < 2) {
      for (const place of hotPlaces) {
        if (!seen.has(place.id)) {
          seen.add(place.id);
          picks.push(place);
        }
        if (picks.length >= 2) break;
      }
    }

    return picks;
  }, [groups, hotPlaces]);

  // Food & cafe places from the catalog, skipping the ones already shown above
  const foodPlaces = React.useMemo(() => {
    const shown = new Set(
      [...samplePlaces, ...popularPlaces].map((place) => place.id),
    );
    return hotPlaces
      .filter(
        (place) =>
          !shown.has(place.id) &&
          groups.some(
            (g) =>
              (g.category === "FOOD" || g.category === "CAFE") &&
              g.places.some((p) => p.id === place.id),
          ),
      )
      .slice(0, 3);
  }, [groups, hotPlaces, samplePlaces, popularPlaces]);

  const featuredTripShare = React.useMemo(
    () =>
      communityPosts.find((p) => p.type === "TRIP_SHARE" && Boolean(p.trip)) ??
      null,
    [communityPosts],
  );

  return {
    hotPlaces,
    heroPlace,
    samplePlaces,
    popularPlaces,
    aiPreviewPlaces,
    foodPlaces,
    communityPosts: communityPosts.slice(0, 3),
    featuredTripShare,
    isLoadingPlaces,
    isLoadingSocial,
  };
}
