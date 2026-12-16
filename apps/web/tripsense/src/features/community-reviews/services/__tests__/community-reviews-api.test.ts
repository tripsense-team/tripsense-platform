import { beforeEach, describe, expect, it, vi } from "vitest";
import { apiClient } from "@/services/api-client";
import {
  createCommunityReview,
  getCommunityReviews,
  setCommunityReviewHelpful,
  uploadCommunityReviewPhoto,
} from "../community-reviews-api";

vi.mock("@/services/api-client", () => ({
  apiClient: vi.fn(),
}));

describe("community reviews API", () => {
  beforeEach(() => {
    vi.mocked(apiClient).mockReset();
  });

  it("queries community reviews with rating filter and sort params", async () => {
    vi.mocked(apiClient).mockResolvedValue({
      success: true,
      data: {
        placeRef: "place-1",
        summary: { averageRating: 4.5, reviewCount: 2, ratingCounts: { "5": 1, "4": 1 } },
        page: 0,
        size: 10,
        totalElements: 2,
        totalPages: 1,
        items: [],
        currentUserReview: null,
      },
    });

    await getCommunityReviews("place/1", 0, 10, { rating: 5, sort: "HELPFUL" });

    expect(apiClient).toHaveBeenCalledWith(
      "/api/social/places/place%2F1/reviews?page=0&size=10&rating=5&sort=HELPFUL",
    );
  });

  it("submits review payload with companionType, highlights, and media", async () => {
    vi.mocked(apiClient).mockResolvedValue({
      success: true,
      data: { id: "rev-1" },
    });

    const payload = {
      rating: 5,
      content: "Trải nghiệm rất tốt, không gian yên tĩnh và sạch sẽ.",
      companionType: "COUPLE" as const,
      highlights: ["CLEAN", "SCENIC"] as const,
      media: [
        {
          publicId: "tripsense/social/u1/p1",
          secureUrl: "https://res.cloudinary.com/demo/image/upload/p1.jpg",
          width: 1200,
          height: 900,
        },
      ],
    };

    await createCommunityReview("place-1", {
      ...payload,
      highlights: [...payload.highlights],
    });

    expect(apiClient).toHaveBeenCalledWith("/api/social/places/place-1/reviews", {
      method: "POST",
      body: JSON.stringify(payload),
    });
  });

  it("uses PUT and DELETE to toggle helpful votes", async () => {
    vi.mocked(apiClient).mockResolvedValue({
      success: true,
      data: { reviewId: "rev-1", helpfulCount: 1, markedHelpfulByCurrentUser: true },
    });

    await setCommunityReviewHelpful("rev-1", true);
    expect(apiClient).toHaveBeenCalledWith("/api/social/place-reviews/rev-1/helpful", {
      method: "PUT",
    });

    await setCommunityReviewHelpful("rev-1", false);
    expect(apiClient).toHaveBeenCalledWith("/api/social/place-reviews/rev-1/helpful", {
      method: "DELETE",
    });
  });

  it("rejects non-image uploads before requesting a signature", async () => {
    const invalidFile = new File(["hello"], "note.txt", { type: "text/plain" });
    await expect(uploadCommunityReviewPhoto(invalidFile)).rejects.toThrow("UNSUPPORTED_IMAGE_TYPE");
    expect(apiClient).not.toHaveBeenCalled();
  });
});

