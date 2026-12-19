import * as React from "react";
import { createRoot } from "react-dom/client";
import { afterEach, expect, it, vi } from "vitest";
import { PostComposer } from "../components/post-composer";
import { PostActionsBar } from "../components/post-actions-bar";
import type { SocialPost } from "../types";

const { publish, store, t } = vi.hoisted(() => {
  const trips = [{ id: "source", name: "Trip", destinationName: "Hue" }];
  return {
    publish: vi.fn(),
    store: { trips, fetchTrips: async () => trips },
    t: (key: string) => key,
  };
});

vi.mock("@/i18n", () => ({ useTranslation: () => ({ t }) }));
vi.mock("@/features/auth", () => ({ useAuth: () => ({ isAuthenticated: true }) }));
vi.mock("@/features/profile", () => ({ useUserProfile: () => ({}) }));
vi.mock("@/features/trip-management", () => ({
  useTripStore: (select: (state: typeof store) => unknown) => select(store),
}));
vi.mock("../hooks", () => ({ useCreatePost: () => ({ clearError: vi.fn() }) }));
vi.mock("../hooks/use-post-like", () => ({ usePostLike: () => ({ likeCount: 0 }) }));
vi.mock("../services", () => ({
  socialPostRepository: {
    createTripShare: publish,
    previewTripShare: async () => ({
      snapshot: { summary: store.trips[0], days: [] },
      warnings: [], snapshotFingerprint: "preview", consentVersion: "1",
    }),
  },
}));

const id = "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee";
const container = document.createElement("div");

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
  vi.useRealTimers();
  container.remove();
  vi.restoreAllMocks();
  vi.clearAllMocks();
});

const site = "https://tripsense.duckdns.org";

it.each([
  { appId: "123456", param: "href", origin: site },
  { appId: undefined, param: "u", origin: site },
  { appId: undefined, param: null, origin: undefined },
])("shows the publication state for origin $origin and parameter $param", async ({ appId, param, origin }) => {
  vi.stubGlobal("IS_REACT_ACT_ENVIRONMENT", true);
  vi.stubEnv("NEXT_PUBLIC_SITE_URL", origin);
  vi.stubEnv("NEXT_PUBLIC_FACEBOOK_APP_ID", appId);
  vi.stubEnv("NEXT_PUBLIC_USE_SOCIAL_POST_MOCK", "false");
  vi.useFakeTimers();
  document.body.append(container);
  publish.mockResolvedValue({ id, type: "TRIP_SHARE", visibility: "PUBLIC", trip: store.trips[0] });
  const root = createRoot(container);
  function Feed() {
    const [posts, setPosts] = React.useState<SocialPost[]>([]);
    return <>
      <PostComposer posts={posts} onPostCreated={(post) => setPosts([post])} />
      <button id="remove" onClick={() => setPosts([])}>Remove</button>
    </>;
  }
  try {
    await React.act(async () => root.render(<Feed />));
    const tripTab = Array.from(container.querySelectorAll("button"))
      .find((button) => button.textContent?.trim() === "social.shareTrip")!;
    await React.act(async () => tripTab.click());
    await React.act(async () => { await vi.advanceTimersByTimeAsync(10); });
    const form = container.querySelector("form")!;
    const facebook = () => form.querySelector<HTMLButtonElement>('button[aria-haspopup="dialog"]');
    expect(facebook()?.textContent).toContain("social.shareOnFacebook");
    expect(facebook()?.type).toBe("button");
    const visibility = form.querySelector<HTMLSelectElement>("#community-visibility")!;
    for (const value of ["PRIVATE", "UNLISTED", "PUBLIC"]) {
      await React.act(async () => {
        visibility.value = value;
        visibility.dispatchEvent(new Event("change", { bubbles: true }));
      });
      expect(!!facebook()).toBe(value === "PUBLIC");
    }
    await React.act(async () => facebook()!.click());
    const dialog = document.querySelector('[role="dialog"]')!;
    expect(dialog.textContent).toContain(param ? "social.facebookConfirmDescription" : "social.facebookLocalNotice");
    expect(publish).not.toHaveBeenCalled();
    const cancel = Array.from(dialog.querySelectorAll("button"))
      .find((button) => button.textContent === (param ? "common.cancel" : "common.close"))!;
    await React.act(async () => cancel.click());
    expect(publish).not.toHaveBeenCalled();
    expect(document.querySelector('[role="dialog"]')).toBeNull();

    if (param === "u") {
      const navigate = vi.spyOn(HTMLAnchorElement.prototype, "click").mockImplementation(() => {});
      await React.act(async () => facebook()!.click());
      const confirm = Array.from(document.querySelectorAll<HTMLButtonElement>('[role="dialog"] button'))
        .find((button) => button.textContent === "social.facebookConfirm")!;
      await React.act(async () => confirm.click());
      expect(navigate).toHaveBeenCalledTimes(1);
      const destination = new URL((navigate.mock.contexts[0] as HTMLAnchorElement).href);
      expect(destination.hostname).toBe("www.facebook.com");
      expect(destination.searchParams.get("u")).toBe(site + "/community/posts/" + id);
      navigate.mockRestore();
    } else {
      await React.act(async () => container.querySelector<HTMLButtonElement>("button[type=submit]")!.click());
    }
    const notice = container.querySelector('[role="status"]')!;
    const link = notice.querySelector<HTMLAnchorElement>("a[target=_blank]");
    expect(notice.textContent).toContain("social.composer.shareSuccess");
    if (param) {
      expect(new URL(link!.href).searchParams.get(param)).toBe(
        site + "/community/posts/" + id,
      );
      expect(form.querySelector("a")?.href).toBe(link!.href);
      link!.addEventListener("click", (event) => event.preventDefault());
      await React.act(async () => link!.click());
    } else {
      expect(link).toBeNull();
      expect(notice.textContent).toContain("social.facebookPublicLinkRequired");
    }
    expect(publish).toHaveBeenCalledTimes(1);
    await React.act(async () => container.querySelector<HTMLButtonElement>("#remove")!.click());
    expect(container.querySelector("a[target=_blank]")).toBeNull();
  } finally {
    await React.act(async () => root.unmount());
  }
});

it.each([true, false])("keeps native share and copy fallback (native %s)", async (native) => {
  vi.stubGlobal("IS_REACT_ACT_ENVIRONMENT", true);
  const share = vi.fn().mockResolvedValue(undefined);
  const writeText = vi.fn().mockResolvedValue(undefined);
  vi.stubGlobal("navigator", { share: native ? share : undefined, clipboard: { writeText } });
  const root = createRoot(container);
  try {
    await React.act(async () => root.render(<PostActionsBar postId={id} />));
    await React.act(async () => container.querySelector<HTMLButtonElement>('[aria-label="social.sharePost"]')!.click());
    const url = location.origin + "/community/posts/" + id;
    if (native) expect(share).toHaveBeenCalledWith(expect.objectContaining({ url }));
    else expect(writeText).toHaveBeenCalledWith(url);
    expect(publish).not.toHaveBeenCalled();
  } finally {
    await React.act(async () => root.unmount());
  }
});
