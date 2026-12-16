import * as React from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { renderToStaticMarkup } from "react-dom/server";
import { afterEach, describe, expect, it, vi } from "vitest";
import { I18nProvider } from "@/i18n";
import type { Place } from "@/features/places";
import { LandingHero } from "./landing-hero";
import { LandingDestinationsSection } from "./landing-destinations-section";
import { LandingTestimonials } from "./landing-testimonials";
import { LandingAiChatDemo } from "./landing-ai-chat-demo";
import { LandingHowItWorks } from "./landing-how-it-works";
import { LandingUserGuide } from "./landing-user-guide";

vi.mock("@/features/auth", () => ({
  useAuth: () => ({ isAuthenticated: false, user: null }),
}));

const samplePlace: Place = {
  id: "place-1",
  name: "Cầu Rồng Đà Nẵng",
  city: "Đà Nẵng",
  address: "Đường Trần Hưng Đạo, Sơn Trà, Đà Nẵng",
  categories: ["tourist_attraction"],
  primaryType: "tourist_attraction",
  rating: 4.8,
  userRatingCount: 540,
  photos: ["https://res.cloudinary.com/demo/image/upload/v1/cau-rong.jpg"],
};

const samplePlaceWithoutPhoto: Place = {
  id: "place-2",
  name: "Bún chả cá Bà Lữ",
  city: "Đà Nẵng",
  address: "319 Hùng Vương, Thanh Khê, Đà Nẵng",
  categories: ["restaurant"],
  primaryType: "restaurant",
  rating: 4.5,
  userRatingCount: 190,
  photos: [],
};

const samplePlaceThree: Place = {
  id: "place-3",
  name: "Phố cổ Hội An",
  city: "Hội An",
  address: "Hội An, Quảng Nam",
  categories: ["heritage"],
  primaryType: "heritage",
  rating: 4.9,
  userRatingCount: 2100,
  photos: [],
};

describe("Landing sections with original layout and real DB data", () => {
  afterEach(() => {
    document.body.innerHTML = "";
  });

  it("keeps Play video button on LandingHero and triggers auth modal on click while showing real heroPlace", () => {
    const onOpenAuthModal = vi.fn();
    const container = document.createElement("div");
    document.body.appendChild(container);
    const root = createRoot(container);

    act(() => {
      root.render(
        <I18nProvider initialLocale="en">
          <LandingHero
            heroPlace={samplePlace}
            isLoading={false}
            onOpenAuthModal={onOpenAuthModal}
          />
        </I18nProvider>,
      );
    });

    expect(container.textContent).toContain("Play video");
    expect(container.textContent).toContain("Cầu Rồng Đà Nẵng");
    expect(container.textContent).not.toContain("Eiffel Tower");

    const buttons = Array.from(container.querySelectorAll("button"));
    const playVideoBtn = buttons.find((b) =>
      b.textContent?.includes("Play video"),
    );
    expect(playVideoBtn).toBeDefined();

    act(() => {
      playVideoBtn?.click();
    });
    expect(onOpenAuthModal).toHaveBeenCalledWith("signin");

    act(() => {
      root.unmount();
    });
  });

  it("opens auth modal redirecting to /ai-planner with prompt when clicking Ask AI in LandingHowItWorks", () => {
    const onOpenAuthModal = vi.fn();
    const container = document.createElement("div");
    document.body.appendChild(container);
    const root = createRoot(container);

    act(() => {
      root.render(
        <I18nProvider initialLocale="vi">
          <LandingHowItWorks
            samplePlaces={[samplePlace, samplePlaceWithoutPhoto, samplePlaceThree]}
            isLoading={false}
            onOpenAuthModal={onOpenAuthModal}
          />
        </I18nProvider>,
      );
    });

    expect(container.textContent).toContain("Cầu Rồng Đà Nẵng");
    expect(container.textContent).toContain("Phố cổ Hội An");
    expect(container.textContent).not.toContain("Kyoto Gardens");
    expect(container.textContent).not.toContain("Amalfi Coast");

    const input = container.querySelector("input") as HTMLInputElement;
    expect(input).not.toBeNull();

    act(() => {
      const setter = Object.getOwnPropertyDescriptor(
        window.HTMLInputElement.prototype,
        "value",
      )?.set;
      setter?.call(input, "3 days in Hue");
      input.dispatchEvent(new Event("input", { bubbles: true }));
    });

    const form = container.querySelector("form") as HTMLFormElement;
    act(() => {
      form.dispatchEvent(
        new Event("submit", { bubbles: true, cancelable: true }),
      );
    });

    expect(onOpenAuthModal).toHaveBeenCalledWith(
      "signin",
      "/ai-planner?prompt=3%20days%20in%20Hue",
    );

    act(() => {
      root.unmount();
    });
  });

  it("renders 3 hot places in Popular Destinations without mock Paris/Tokyo/Swiss Alps and opens auth on click", () => {
    const onSelectPlace = vi.fn();
    const container = document.createElement("div");
    document.body.appendChild(container);
    const root = createRoot(container);

    act(() => {
      root.render(
        <I18nProvider initialLocale="en">
          <LandingDestinationsSection
            places={[samplePlace, samplePlaceWithoutPhoto, samplePlaceThree]}
            isLoading={false}
            onSelectPlace={onSelectPlace}
          />
        </I18nProvider>,
      );
    });

    const html = container.innerHTML;
    expect(html).toContain("Popular Destinations");
    expect(html).toContain("Tourist Attraction");
    expect(html).toContain("Cầu Rồng Đà Nẵng");
    expect(html).toContain("Bún chả cá Bà Lữ");
    expect(html).toContain("Phố cổ Hội An");
    expect(html).not.toContain("Swiss Alps");
    expect(html).not.toContain("Tokyo");
    expect(html).not.toContain("Paris");

    const firstHeading = container.querySelector("h3");
    act(() => {
      firstHeading?.dispatchEvent(new MouseEvent("click", { bubbles: true }));
    });
    expect(onSelectPlace).toHaveBeenCalledWith(samplePlace);

    act(() => {
      root.unmount();
    });
  });

  it("renders Testimonials only from real community posts, and real places in AiChatDemo", () => {
    const testimonialsHtml = renderToStaticMarkup(
      <I18nProvider initialLocale="vi">
        <LandingTestimonials
          posts={[
            {
              id: "post-1",
              author: { id: "u1", name: "Minh Anh" },
              content: "Hai ngày ở Sơn Trà rất đáng đi.",
              createdAt: "2026-12-01T00:00:00Z",
              likeCount: 3,
              commentCount: 1,
            },
          ]}
        />
      </I18nProvider>,
    );
    expect(
      renderToStaticMarkup(
        <I18nProvider initialLocale="vi">
          <LandingTestimonials />
        </I18nProvider>,
      ),
    ).toBe("");
    expect(testimonialsHtml).toContain("Minh Anh");
    expect(testimonialsHtml).toContain("Hai ngày ở Sơn Trà rất đáng đi.");

    const aiDemoHtml = renderToStaticMarkup(
      <I18nProvider initialLocale="vi">
        <LandingAiChatDemo
          places={[samplePlace, samplePlaceWithoutPhoto]}
          isLoading={false}
        />
      </I18nProvider>,
    );
    expect(aiDemoHtml).toContain("Cầu Rồng Đà Nẵng");
    expect(aiDemoHtml).toContain("Điểm tham quan");
    expect(aiDemoHtml).toContain("Lên kế hoạch chuyến đi");
    expect(aiDemoHtml).not.toContain("Colosseum");

    const viHeroHtml = renderToStaticMarkup(
      <I18nProvider initialLocale="vi">
        <LandingHero heroPlace={samplePlace} isLoading={false} />
      </I18nProvider>,
    );
    expect(viHeroHtml).toContain("Xem giới thiệu");
    expect(viHeroHtml).toContain("Bắt đầu chuyến đi");

    const enDiscoveryCardHtml = renderToStaticMarkup(
      <I18nProvider initialLocale="en">
        <LandingDestinationsSection
          places={[
            {
              ...samplePlace,
              primaryType: "Địa Điểm Khám Phá",
              categories: ["Địa Điểm Khám Phá"],
            },
          ]}
          isLoading={false}
        />
      </I18nProvider>,
    );
    expect(enDiscoveryCardHtml).toContain("Discovery Spot");
  });

  it("renders 4-step User Guide with FAQ toggle and EN/VI localization", () => {
    const onOpenAuthModal = vi.fn();
    const container = document.createElement("div");
    document.body.appendChild(container);
    const root = createRoot(container);

    act(() => {
      root.render(
        <I18nProvider initialLocale="vi">
          <LandingUserGuide onOpenAuthModal={onOpenAuthModal} />
        </I18nProvider>,
      );
    });

    expect(container.textContent).toContain("Bắt đầu trong 4 bước");
    expect(container.textContent).toContain("Đăng ký & Chọn gu du lịch");
    expect(container.textContent).toContain("Đi cùng nhóm & Chia sẻ");

    const faqButtons = Array.from(container.querySelectorAll("button[aria-expanded]"));
    expect(faqButtons).toHaveLength(4);
    expect(faqButtons[0]?.getAttribute("aria-expanded")).toBe("true");
    expect(faqButtons[1]?.getAttribute("aria-expanded")).toBe("false");

    act(() => {
      (faqButtons[1] as HTMLButtonElement).click();
    });
    expect(faqButtons[1]?.getAttribute("aria-expanded")).toBe("true");
    expect(container.textContent).toContain("Chuyến đi của tôi");

    const ctaBtn = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Bắt đầu ngay"),
    );
    expect(ctaBtn).toBeDefined();
    act(() => {
      ctaBtn?.click();
    });
    expect(onOpenAuthModal).toHaveBeenCalledWith("signup", "/ai-planner");

    expect(container.textContent).toContain("Trở thành đối tác TripSense");
    expect(container.textContent).toContain("Tiếp cận đúng khách qua AI");
    const partnerCtaBtn = Array.from(container.querySelectorAll("button")).find((b) =>
      b.textContent?.includes("Trở thành Đối tác"),
    );
    expect(partnerCtaBtn).toBeDefined();
    act(() => {
      partnerCtaBtn?.click();
    });
    expect(onOpenAuthModal).toHaveBeenCalledWith("signup", "/partner");

    act(() => {
      root.unmount();
    });

    const enGuideHtml = renderToStaticMarkup(
      <I18nProvider initialLocale="en">
        <LandingUserGuide />
      </I18nProvider>,
    );
    expect(enGuideHtml).toContain("Get started in 4 steps");
    expect(enGuideHtml).toContain("Get started now");
    expect(enGuideHtml).toContain("Become a TripSense partner");
    expect(enGuideHtml).toContain("Become a Partner");
  });
});

