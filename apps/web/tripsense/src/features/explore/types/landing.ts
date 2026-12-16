import type { Place } from "@/features/places";
import type { SocialPost } from "@/features/social-post/types";

export interface LandingDestinationPreset {
  id: string;
  name: string;
  lat: number;
  lng: number;
  radiusMeters: number;
}

export type LandingDiscoveryCategory = "ATTRACTION" | "FOOD" | "CAFE" | "STAY";

export interface LandingCategoryGroup {
  category: LandingDiscoveryCategory;
  status: string;
  places: Place[];
}

export interface LandingDataState {
  hotPlaces: Place[];
  heroPlace: Place | null;
  samplePlaces: Place[];
  popularPlaces: Place[];
  aiPreviewPlaces: Place[];
  foodPlaces: Place[];
  communityPosts: SocialPost[];
  featuredTripShare: SocialPost | null;
  isLoadingPlaces: boolean;
  isLoadingSocial: boolean;
}

