export type ReviewCompanionType = "SOLO" | "COUPLE" | "FAMILY" | "FRIENDS" | "BUSINESS";

export type ReviewHighlight =
  | "CLEAN"
  | "GREAT_LOCATION"
  | "GOOD_VALUE"
  | "FRIENDLY_STAFF"
  | "SCENIC"
  | "GOOD_FOOD"
  | "QUIET"
  | "FAMILY_FRIENDLY";

export type ReviewSortOption = "RECENT" | "HIGHEST" | "LOWEST" | "HELPFUL";

export interface CommunityReviewAuthor {
  userId: string;
  displayName: string;
  avatarUrl: string | null;
}

export interface CommunityReviewMedia {
  id?: string;
  publicId: string;
  secureUrl: string;
  width?: number | null;
  height?: number | null;
  sortOrder?: number;
}

export interface CommunityReview {
  id: string;
  author: CommunityReviewAuthor;
  rating: number;
  content: string;
  companionType?: ReviewCompanionType | null;
  highlights?: ReviewHighlight[];
  media?: CommunityReviewMedia[];
  helpfulCount: number;
  markedHelpfulByCurrentUser: boolean;
  createdAt: string;
  updatedAt: string;
  version: number;
  ownedByCurrentUser: boolean;
}

export interface CommunityReviewSummary {
  averageRating: number;
  reviewCount: number;
  ratingCounts?: Record<string, number>;
}

export interface CommunityReviewsPage {
  placeRef: string;
  summary: CommunityReviewSummary;
  page: number;
  size: number;
  totalElements: number;
  totalPages: number;
  items: CommunityReview[];
  currentUserReview: CommunityReview | null;
}

export interface CommunityReviewInput {
  rating: number;
  content: string;
  companionType?: ReviewCompanionType | null;
  highlights?: ReviewHighlight[];
  media?: Array<{
    publicId: string;
    secureUrl: string;
    width?: number | null;
    height?: number | null;
  }>;
  version?: number;
}

export interface CommunityReviewHelpfulResult {
  reviewId: string;
  helpfulCount: number;
  markedHelpfulByCurrentUser: boolean;
}
