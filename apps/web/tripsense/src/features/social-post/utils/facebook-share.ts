import type { SocialPost } from "../types";

export type ShareCandidate = Pick<SocialPost, "id" | "type" | "visibility" | "trip">;

const postIdPattern = /^[a-f\d]{8}-(?:[a-f\d]{4}-){3}[a-f\d]{12}$/i;

// Trust only the deployment setting, never a request Host header or return URL.
function publicSite(): URL | null {
  const origin = process.env.NEXT_PUBLIC_SITE_URL;
  if (!origin) return null;
  // Require a canonical HTTPS DNS origin. Exclude IP literals and intranet names.
  if (!/^https:\/\/(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}\/?$/i.test(origin))
    return null;
  const url = new URL(origin);
  if (/\.(localhost|local|internal|test|invalid|example|onion|home\.arpa)$/i.test(url.hostname))
    return null;
  return url;
}

export function publicPostUrl(id: string): URL | null {
  const site = publicSite();
  return site && postIdPattern.test(id) ? new URL(`/community/posts/${id}`, site) : null;
}

export function canShareOnFacebook(): boolean {
  const appId = process.env.NEXT_PUBLIC_FACEBOOK_APP_ID?.trim();
  return (
    process.env.NEXT_PUBLIC_USE_SOCIAL_POST_MOCK !== "true" &&
    !!publicSite() &&
    (!appId || /^[1-9]\d*$/.test(appId))
  );
}

export function isPublicTripPost(post: ShareCandidate): boolean {
  return (
    process.env.NEXT_PUBLIC_USE_SOCIAL_POST_MOCK !== "true" &&
    post.type === "TRIP_SHARE" &&
    post.visibility === "PUBLIC" &&
    !!post.trip &&
    postIdPattern.test(post.id)
  );
}

export function facebookShareUrl(post: ShareCandidate): string | null {
  if (!isPublicTripPost(post)) return null;
  const permalink = publicPostUrl(post.id);
  if (!permalink) return null;

  const appId = process.env.NEXT_PUBLIC_FACEBOOK_APP_ID?.trim();
  if (!appId) {
    const sharer = new URL("https://www.facebook.com/sharer/sharer.php");
    sharer.searchParams.set("u", permalink.href);
    return sharer.href;
  }
  if (!/^[1-9]\d*$/.test(appId)) return null;

  const dialog = new URL("https://www.facebook.com/dialog/share");
  dialog.search = new URLSearchParams({
    app_id: appId,
    display: "popup",
    href: permalink.href,
    redirect_uri: permalink.origin + "/",
  }).toString();
  return dialog.href;
}
