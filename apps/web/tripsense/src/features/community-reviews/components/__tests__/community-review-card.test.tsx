import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import { CommunityReviewCard } from "../community-review-card";
import type { CommunityReview } from "../../types";

const sampleReview: CommunityReview = {
  id: "rev-1",
  author: {
    userId: "user-2",
    displayName: "Minh Anh",
    avatarUrl: null,
  },
  rating: 5,
  content: "Không gian yên tĩnh, nhân viên rất chu đáo và dễ thương.",
  companionType: "COUPLE",
  highlights: ["CLEAN", "FRIENDLY_STAFF"],
  media: [
    {
      id: "m-1",
      publicId: "tripsense/social/user-2/img1",
      secureUrl: "https://res.cloudinary.com/demo/image/upload/img1.jpg",
    },
  ],
  helpfulCount: 4,
  markedHelpfulByCurrentUser: true,
  createdAt: "2026-12-12T10:00:00Z",
  updatedAt: "2026-12-12T10:00:00Z",
  version: 0,
  ownedByCurrentUser: false,
};

describe("CommunityReviewCard", () => {
  it("renders companion tag, highlights, photos, helpful count, and no hardcoded mock placeholders", () => {
    const html = renderToStaticMarkup(
      <I18nProvider initialLocale="vi">
        <CommunityReviewCard
          review={sampleReview}
          locale="vi"
          referenceTimeMs={Date.parse("2026-12-13T10:00:00Z")}
          writesEnabled
          authenticated
          onEdit={vi.fn()}
          onDelete={vi.fn()}
          onToggleHelpful={vi.fn()}
          onReport={vi.fn()}
          onPreviewPhoto={vi.fn()}
        />
      </I18nProvider>,
    );

    expect(html).toContain("Minh Anh");
    expect(html).toContain("Cặp đôi");
    expect(html).toContain("Sạch sẽ");
    expect(html).toContain("Nhân viên thân thiện");
    expect(html).toContain("https://res.cloudinary.com/demo/image/upload/img1.jpg");
    expect(html).toContain("Hữu ích");
    expect(html).toContain("(4)");
    expect(html).not.toContain("Đã lưu trú");
    expect(html).not.toContain("Phản hồi từ chủ cơ sở");
  });

  it("renders own review badge and edit/delete controls instead of helpful/report", () => {
    const html = renderToStaticMarkup(
      <I18nProvider initialLocale="vi">
        <CommunityReviewCard
          review={{ ...sampleReview, ownedByCurrentUser: true }}
          locale="vi"
          referenceTimeMs={Date.parse("2026-12-13T10:00:00Z")}
          writesEnabled
          authenticated
          isOwnPinned
          onEdit={vi.fn()}
          onDelete={vi.fn()}
          onToggleHelpful={vi.fn()}
          onReport={vi.fn()}
          onPreviewPhoto={vi.fn()}
        />
      </I18nProvider>,
    );

    expect(html).toContain("Đánh giá của bạn");
    expect(html).toContain("Chỉnh sửa");
    expect(html).toContain("Xóa");
    expect(html).not.toContain("Hữu ích");
  });
});

