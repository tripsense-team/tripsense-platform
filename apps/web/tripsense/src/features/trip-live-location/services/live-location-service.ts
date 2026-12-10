import { apiClient } from "@/services/api-client";
import type { ApiResponse } from "@/features/trip-management/types";
import type {
  LiveMeetup,
  LiveRoutes,
  LiveSnapshot,
  MeetupPayload,
  PositionPayload,
  SharingDuration,
  SharingState,
} from "../types";

const base = (tripId: string) =>
  `/api/trips/${encodeURIComponent(tripId)}/live-location`;

async function unwrap<T>(request: Promise<ApiResponse<T>>): Promise<T> {
  return (await request).data;
}

export const liveLocationService = {
  getSnapshot(tripId: string): Promise<LiveSnapshot> {
    return unwrap(apiClient<ApiResponse<LiveSnapshot>>(base(tripId)));
  },

  getRoutes(tripId: string): Promise<LiveRoutes> {
    return unwrap(apiClient<ApiResponse<LiveRoutes>>(`${base(tripId)}/routes`));
  },

  startSharing(tripId: string, durationMinutes: SharingDuration): Promise<SharingState> {
    return unwrap(
      apiClient<ApiResponse<SharingState>>(`${base(tripId)}/sharing`, {
        method: "PUT",
        body: JSON.stringify({ durationMinutes }),
      }),
    );
  },

  async stopSharing(tripId: string): Promise<void> {
    await apiClient<unknown>(`${base(tripId)}/sharing`, { method: "DELETE" });
  },

  async sendPosition(tripId: string, payload: PositionPayload): Promise<void> {
    await apiClient<unknown>(base(tripId), {
      method: "PUT",
      body: JSON.stringify(payload),
    });
  },

  setMeetup(tripId: string, payload: MeetupPayload): Promise<LiveMeetup> {
    return unwrap(
      apiClient<ApiResponse<LiveMeetup>>(`${base(tripId)}/meetup`, {
        method: "PUT",
        body: JSON.stringify(payload),
      }),
    );
  },

  /** Says whether you are coming to the flag [meetupId]. */
  async answerMeetup(tripId: string, meetupId: string, going: boolean): Promise<void> {
    await apiClient<unknown>(`${base(tripId)}/meetup/response`, {
      method: "PUT",
      body: JSON.stringify({ meetupId, going }),
    });
  },

  async clearMeetup(tripId: string): Promise<void> {
    await apiClient<unknown>(`${base(tripId)}/meetup`, { method: "DELETE" });
  },
};

/** True when the server says the feature is switched off (hide the entry point). */
export function isFeatureDisabledError(error: unknown): boolean {
  if (!error || typeof error !== "object") return false;
  const status = (error as { status?: number }).status;
  const data = (error as { data?: { code?: string } }).data;
  return status === 404 && data?.code === "FEATURE_DISABLED";
}

/** Server code of an API error, when it sent one. */
export function apiErrorCode(error: unknown): string | null {
  if (!error || typeof error !== "object") return null;
  const data = (error as { data?: { code?: unknown } }).data;
  return typeof data?.code === "string" ? data.code : null;
}
