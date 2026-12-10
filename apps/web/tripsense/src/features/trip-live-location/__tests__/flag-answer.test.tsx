import * as React from "react";
import { describe, expect, it, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";

vi.mock("@/i18n", () => ({
  useTranslation: () => ({ locale: "en", t: (key: string) => key }),
}));
const apiClient = vi.fn();
vi.mock("@/services/api-client", () => ({ apiClient: (...args: unknown[]) => apiClient(...args) }));

import { FlagAnswerCard } from "../components/flag-answer-card";
import { liveLocationService } from "../services/live-location-service";
import { answerOf } from "../utils/members";
import { buildRouteLines } from "../utils/route-lines";
import { buildMemberViews } from "../utils/view-model";
import type { LiveMeetup, LiveSnapshot } from "../types";

const meetup: LiveMeetup = {
  id: "flag-1",
  lat: 16.06,
  lng: 108.22,
  label: null,
  travelMode: "moto",
  setByUserId: "a",
  setAt: "2026-12-06T10:00:00Z",
  expiresAt: "2026-12-06T12:00:00Z",
  goingUserIds: ["a"],
  declinedUserIds: ["c"],
};

const member = (userId: string) => ({
  userId,
  lat: 16.07,
  lng: 108.22,
  accuracyM: null,
  speedMps: null,
  headingDeg: null,
  updatedAt: "2026-12-06T10:00:00Z",
  sharingUntil: "2026-12-06T11:00:00Z",
  stale: false,
});

const snapshot: LiveSnapshot = {
  serverTime: "2026-12-06T10:00:05Z",
  members: ["a", "b", "c"].map(member),
  self: { sharing: true, sharingUntil: null },
  meetup,
  travel: null,
};

describe("who is coming to the flag", () => {
  it("reads each member's answer; a server that does not ask means everyone", () => {
    expect(["a", "b", "c"].map((id) => answerOf(meetup, id))).toEqual(["going", "pending", "declined"]);
    expect(answerOf({}, "b")).toBe("going");
  });

  it("gives distance and a line only to those coming", () => {
    const views = buildMemberViews({
      snapshot,
      identities: [],
      selfId: "b",
      history: new Map(),
      fallbackName: "Member",
    });
    const distances = Object.fromEntries(views.map((v) => [v.userId, v.distanceM !== null]));
    expect(distances).toEqual({ a: true, b: false, c: false });

    const lines = buildRouteLines({
      routes: ["a", "b", "c"].map((userId) => ({
        userId,
        source: "ROUTE" as const,
        distanceM: 1000,
        durationS: 200,
        computedAt: "2026-12-06T10:00:00Z",
        originLat: 16.07,
        originLng: 108.22,
        path: [
          [108.22, 16.07],
          [108.22, 16.06],
        ] as [number, number][],
      })),
      members: views,
      meetup,
      selectedUserId: null,
      showAll: true,
    });
    expect(lines.features.map((f) => f.properties.userId)).toEqual(["a"]);
  });

  it("asks only while you have not answered", () => {
    const html = (answer: "going" | "declined" | "pending") =>
      renderToStaticMarkup(
        <FlagAnswerCard answer={answer} question="Coming?" busy={false} onAnswer={() => {}} />,
      );
    expect(html("pending")).toContain("Coming?");
    expect(html("pending")).toContain("trip.liveLocation.answer.yes");
    expect(html("going")).toContain("trip.liveLocation.answer.stop");
    expect(html("declined")).toContain("trip.liveLocation.answer.join");
    expect(html("going")).not.toContain("Coming?");
  });

  it("sends the answer for the flag it was about", async () => {
    apiClient.mockResolvedValue(undefined);
    await liveLocationService.answerMeetup("trip-1", "flag-1", false);
    expect(apiClient).toHaveBeenCalledWith("/api/trips/trip-1/live-location/meetup/response", {
      method: "PUT",
      body: JSON.stringify({ meetupId: "flag-1", going: false }),
    });
  });
});
