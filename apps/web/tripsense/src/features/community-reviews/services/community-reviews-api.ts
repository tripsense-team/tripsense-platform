import { apiClient } from "@/services/api-client";
import type {
  CommunityReview,
  CommunityReviewHelpfulResult,
  CommunityReviewInput,
  CommunityReviewMedia,
  CommunityReviewsPage,
  ReviewSortOption,
} from "../types";

interface Envelope<T> {
  success: boolean;
  data: T;
}

interface UploadSignatureResponse {
  cloudName: string;
  apiKey: string;
  timestamp: number;
  signature: string;
  folder: string;
  resourceType: string;
  allowedFormats: string[];
}

export interface GetCommunityReviewsOptions {
  rating?: number | null;
  sort?: ReviewSortOption;
}

const ALLOWED_IMAGE_MIME_TYPES = new Set([
  "image/jpeg",
  "image/jpg",
  "image/png",
  "image/webp",
  "image/avif",
]);
const MAX_REVIEW_PHOTO_BYTES = 5 * 1024 * 1024;

export async function getCommunityReviews(
  placeRef: string,
  page = 0,
  size = 10,
  options?: GetCommunityReviewsOptions,
): Promise<CommunityReviewsPage> {
  const params = new URLSearchParams({
    page: String(page),
    size: String(size),
  });
  if (options?.rating && options.rating >= 1 && options.rating <= 5) {
    params.set("rating", String(options.rating));
  }
  if (options?.sort) {
    params.set("sort", options.sort);
  }
  return (
    await apiClient<Envelope<CommunityReviewsPage>>(
      `/api/social/places/${encodeURIComponent(placeRef)}/reviews?${params.toString()}`,
    )
  ).data;
}

export async function createCommunityReview(
  placeRef: string,
  input: CommunityReviewInput,
): Promise<CommunityReview> {
  return (
    await apiClient<Envelope<CommunityReview>>(
      `/api/social/places/${encodeURIComponent(placeRef)}/reviews`,
      { method: "POST", body: JSON.stringify(input) },
    )
  ).data;
}

export async function updateCommunityReview(
  reviewId: string,
  input: CommunityReviewInput,
): Promise<CommunityReview> {
  return (
    await apiClient<Envelope<CommunityReview>>(`/api/social/place-reviews/${reviewId}`, {
      method: "PATCH",
      body: JSON.stringify(input),
    })
  ).data;
}

export async function deleteCommunityReview(reviewId: string): Promise<void> {
  await apiClient(`/api/social/place-reviews/${reviewId}`, { method: "DELETE" });
}

export async function setCommunityReviewHelpful(
  reviewId: string,
  helpful: boolean,
): Promise<CommunityReviewHelpfulResult> {
  return (
    await apiClient<Envelope<CommunityReviewHelpfulResult>>(
      `/api/social/place-reviews/${reviewId}/helpful`,
      { method: helpful ? "PUT" : "DELETE" },
    )
  ).data;
}

export async function uploadCommunityReviewPhoto(file: File): Promise<CommunityReviewMedia> {
  if (!ALLOWED_IMAGE_MIME_TYPES.has(file.type.toLowerCase())) {
    throw new Error("UNSUPPORTED_IMAGE_TYPE");
  }
  if (file.size > MAX_REVIEW_PHOTO_BYTES) {
    throw new Error("IMAGE_TOO_LARGE");
  }

  const signature = (
    await apiClient<Envelope<UploadSignatureResponse>>("/api/social/media/upload-signature", {
      method: "POST",
      body: JSON.stringify({ resourceType: "image" }),
    })
  ).data;

  const body = new FormData();
  body.append("file", file);
  body.append("api_key", signature.apiKey);
  body.append("timestamp", String(signature.timestamp));
  body.append("signature", signature.signature);
  if (signature.signature.length === 64) {
    body.append("signature_algorithm", "sha256");
  }
  body.append("folder", signature.folder);

  const uploadRes = await fetch(
    `https://api.cloudinary.com/v1_1/${encodeURIComponent(signature.cloudName)}/image/upload`,
    { method: "POST", body },
  );
  if (!uploadRes.ok) {
    throw new Error("IMAGE_UPLOAD_FAILED");
  }
  const uploaded = (await uploadRes.json()) as {
    public_id?: string;
    secure_url?: string;
    width?: number;
    height?: number;
  };
  if (!uploaded.public_id || !uploaded.secure_url) {
    throw new Error("IMAGE_UPLOAD_FAILED");
  }
  return {
    publicId: uploaded.public_id,
    secureUrl: uploaded.secure_url,
    width: uploaded.width ?? null,
    height: uploaded.height ?? null,
  };
}
