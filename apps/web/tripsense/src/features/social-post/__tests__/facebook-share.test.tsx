import * as React from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { FacebookTripShare } from "../components/facebook-trip-share";
import { facebookShareUrl, type ShareCandidate } from "../utils/facebook-share";

vi.mock("@/i18n", () => ({ useTranslation: () => ({ t: (key: string) => key }) }));
vi.mock("@/features/social-post", () => ({ PostDetailScreen: () => null }));

const post: ShareCandidate = {
  id: "ad132efa-9386-49b2-aec1-c9ce06c9ab95",
  type: "TRIP_SHARE",
  visibility: "PUBLIC",
  trip: { name: "Private title", destinationName: "Private destination" },
};
const origin = "https://tripsense.duckdns.org";
const permalink = `${origin}/community/posts/${post.id}`;

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_SITE_URL", origin + "/");
  vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", "123456");
  vi.stubEnv("NEXT_PUBLIC_USE_SOCIAL_POST_MOCK", "false");
});
afterEach(() => { vi.unstubAllEnvs(); });

describe("Facebook trip sharing", () => {
  it("renders a keyboard-accessible, isolated link with only the four dialog parameters", () => {
    const node = document.createElement("div");
    node.innerHTML = renderToStaticMarkup(<FacebookTripShare post={post} />);
    const link = node.querySelector("a")!;
    expect(link.textContent).toBe("social.shareOnFacebook");
    expect(link.tabIndex).toBe(0);
    expect(link.target).toBe("_blank");
    expect(link.rel).toBe("noopener noreferrer");
    const url = new URL(link.href);
    expect(url.origin + url.pathname).toBe("https://www.facebook.com/dialog/share");
    expect(Object.fromEntries(url.searchParams)).toEqual({
      app_id: "123456", display: "popup", href: permalink, redirect_uri: origin + "/",
    });
  });

  it.each<Partial<ShareCandidate>>([
    { type: "STANDARD" }, { type: "GUIDE_PROMOTION" }, { type: undefined },
    { visibility: "PRIVATE" }, { visibility: "UNLISTED" }, { visibility: undefined },
    { trip: null }, { id: post.id + "?token=secret" }, { id: "../private" },
  ])("hides the action for an ineligible post %o", (changes) => {
    expect(renderToStaticMarkup(<FacebookTripShare post={{ ...post, ...changes }} />)).toBe("");
  });

  it.each(["", "http://tripsense.duckdns.org", "https://localhost", "https://127.0.0.1",
    "https://[::1]", "https://db.internal", "https://user@host.com", origin + "/other",
    origin + "?token=value", origin + "#secret", "//example.com",
  ])("rejects unsafe site configuration %s", (value) => {
    vi.stubEnv("NEXT_PUBLIC_SITE_URL", value);
    expect(facebookShareUrl(post)).toBeNull();
  });

  it.each([undefined, "", "   "])("uses only the permalink without an app ID (%s)", (value) => {
    vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", value);
    const url = new URL(facebookShareUrl(post)!);
    expect(url.origin + url.pathname).toBe("https://www.facebook.com/sharer/sharer.php");
    expect([...url.searchParams]).toEqual([["u", permalink]]);
    expect(url.hash).toBe("");
  });

  it("fails closed for mocks and malformed app IDs", () => {
    vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", "");
    vi.stubEnv("NEXT_PUBLIC_USE_SOCIAL_POST_MOCK", "true");
    expect(facebookShareUrl(post)).toBeNull();
    vi.stubEnv("NEXT_PUBLIC_USE_SOCIAL_POST_MOCK", "false");
    for (const id of ["0", "123&href=evil"]) {
      vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", id);
      expect(facebookShareUrl(post)).toBeNull();
    }
  });

  it("explains missing HTTPS only on a public trip publication notice", () => {
    vi.stubEnv("NEXT_PUBLIC_SITE_URL", undefined);
    vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", undefined);
    const markup = renderToStaticMarkup(<FacebookTripShare post={post} showSetupHint />);
    expect(markup).toContain("social.facebookPublicLinkRequired");
    expect(markup).not.toContain("href=");
    expect(renderToStaticMarkup(<FacebookTripShare post={post} />)).toBe("");
    for (const visibility of ["PRIVATE", "UNLISTED"] as const) {
      const restricted = { ...post, visibility };
      expect(renderToStaticMarkup(<FacebookTripShare post={restricted} showSetupHint />)).toBe("");
    }
  });

  it("returns generic preview tags without fetching trip data", async () => {
    const { generateMetadata } = await import("@/app/(main)/community/posts/[postId]/page");
    const fetchSpy = vi.spyOn(globalThis, "fetch");
    const metadata = await generateMetadata({ params: Promise.resolve({ postId: post.id }) });
    expect(fetchSpy).not.toHaveBeenCalled();
    expect(metadata.openGraph).toMatchObject({
      title: "TripSense", url: new URL(permalink),
      images: [new URL(origin + "/images/tripsense-logo.png")],
    });
    expect(await generateMetadata({ params: Promise.resolve({ postId: "bad" }) })).toEqual({});
  });
});
