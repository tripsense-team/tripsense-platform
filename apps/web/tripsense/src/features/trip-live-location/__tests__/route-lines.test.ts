import { beforeEach, describe, expect, it, vi } from "vitest";
import { buildRouteLines, trimPathToPosition } from "../utils/route-lines";
import { buildMemberViews } from "../utils/view-model";
import type { LiveMeetup, LiveRoute, LiveSnapshot } from "../types";
import type { MemberView } from "../utils/view-model";

const apiClient = vi.fn();
vi.mock("@/services/api-client", () => ({ apiClient: (...args: unknown[]) => apiClient(...args) }));

import { liveLocationService } from "../services/live-location-service";

// A straight route going south along lng 108.22, from lat 16.07 to 16.06.
const PATH: [number, number][] = [
  [108.22, 16.07],
  [108.22, 16.065],
  [108.22, 16.06],
];

const MEETUP: LiveMeetup = {
  id: "flag-1",
  lat: 16.06,
  lng: 108.22,
  label: null,
  travelMode: "moto",
  setByUserId: "a",
  setAt: "2026-12-06T10:00:00Z",
  expiresAt: "2026-12-06T12:00:00Z",
};

const view = (over: Partial<MemberView> = {}): MemberView => ({
  userId: "a",
  name: "Alice",
  initial: "A",
  color: "#E8590C",
  avatarUrl: null,
  isSelf: false,
  lat: 16.07,
  lng: 108.22,
  accuracyM: 10,
  headingDeg: null,
  stale: false,
  ageSeconds: 3,
  movement: "moving",
  speedMps: 1,
  trend: "closer",
  trendMeters: 0,
  arrived: false,
  distanceM: 1000,
  durationS: 200,
  distanceSource: "ROUTE",
  answer: null,
  ...over,
});

const route = (over: Partial<LiveRoute> = {}): LiveRoute => ({
  userId: "a",
  source: "ROUTE",
  distanceM: 1234,
  durationS: 321,
  computedAt: "2026-12-06T10:00:00Z",
  originLat: 16.07,
  originLng: 108.22,
  path: PATH,
  ...over,
});

describe("trimPathToPosition", () => {
  it("starts the line where the member is now", () => {
    const trimmed = trimPathToPosition(PATH, 16.0675, 108.22);
    expect(trimmed[0][1]).toBeCloseTo(16.0675, 4);
    expect(trimmed[0][0]).toBeCloseTo(108.22, 5);
    expect(trimmed.slice(1)).toEqual([
      [108.22, 16.065],
      [108.22, 16.06],
    ]);
  });

  it("keeps the whole line when the member has not moved off its start", () => {
    const trimmed = trimPathToPosition(PATH, 16.07, 108.22);
    expect(trimmed).toHaveLength(3);
    expect(trimmed[0][1]).toBeCloseTo(16.07, 6);
  });

  it("drops the passed middle points", () => {
    const trimmed = trimPathToPosition(PATH, 16.0625, 108.22);
    expect(trimmed).toHaveLength(2);
    expect(trimmed[1]).toEqual([108.22, 16.06]);
  });

  it("keeps the line whole when the member is far from every segment", () => {
    // About 1 km east of the route: cutting at the nearest point would draw a misleading stub.
    expect(trimPathToPosition(PATH, 16.065, 108.23)).toEqual(PATH);
  });

  it("leaves too-short paths alone", () => {
    expect(trimPathToPosition([[108.22, 16.07]], 16.07, 108.22)).toEqual([[108.22, 16.07]]);
    expect(trimPathToPosition([], 16.07, 108.22)).toEqual([]);
  });
});

describe("buildRouteLines", () => {
  const base = { meetup: MEETUP, selectedUserId: null, showAll: true };

  it("draws a road route in the member's colour", () => {
    const lines = buildRouteLines({ ...base, routes: [route()], members: [view()] });
    expect(lines.features).toHaveLength(1);
    expect(lines.features[0].properties).toEqual({
      userId: "a",
      color: "#E8590C",
      selected: false,
      faded: false,
      isSelf: false,
      offset: 0,
    });
    expect(lines.features[0].geometry.coordinates[0]).toEqual([108.22, 16.07]);
  });

  it("draws no line at all when there is no road route", () => {
    const lines = buildRouteLines({
      ...base,
      routes: [route({ source: "ESTIMATE", path: null })],
      members: [view()],
    });
    expect(lines.features).toEqual([]);
  });

  it("draws nothing without a flag, for arrived members, or for unknown members", () => {
    expect(buildRouteLines({ ...base, meetup: null, routes: [route()], members: [view()] }).features).toEqual([]);
    expect(buildRouteLines({ ...base, routes: [route()], members: [view({ arrived: true })] }).features).toEqual([]);
    expect(buildRouteLines({ ...base, routes: [route({ userId: "ghost" })], members: [view()] }).features).toEqual([]);
  });

  it("draws nothing for a malformed path", () => {
    const bad = route({ path: [[999, 16.07], [108.22, 16.06]] as [number, number][] });
    expect(buildRouteLines({ ...base, routes: [bad], members: [view()] }).features).toEqual([]);
  });

  it("highlights the selected member, fades the others, and draws the selected one last", () => {
    const lines = buildRouteLines({
      ...base,
      selectedUserId: "a",
      routes: [route({ userId: "a" }), route({ userId: "b" })],
      members: [view({ userId: "a" }), view({ userId: "b", color: "#1971C2" })],
    });
    const byUser = Object.fromEntries(lines.features.map((f) => [f.properties.userId, f.properties]));
    expect(byUser.a).toMatchObject({ selected: true, faded: false });
    expect(byUser.b).toMatchObject({ selected: false, faded: true });
    expect(lines.features[lines.features.length - 1].properties.userId).toBe("a");
  });

  it("hides only your own line when your route is switched off", () => {
    const routes = [route({ userId: "a" }), route({ userId: "b" })];
    const members = [view({ userId: "a", isSelf: true }), view({ userId: "b" })];
    const lines = buildRouteLines({ ...base, showAll: false, routes, members });
    expect(lines.features.map((f) => f.properties.userId)).toEqual(["b"]);
  });
});

describe("buildMemberViews with routes", () => {
  const snapshot: LiveSnapshot = {
    serverTime: "2026-12-06T10:00:10Z",
    members: [
      {
        userId: "a",
        lat: 16.07,
        lng: 108.22,
        accuracyM: 10,
        speedMps: null,
        headingDeg: null,
        updatedAt: "2026-12-06T10:00:05Z",
        sharingUntil: "2026-12-06T11:00:00Z",
        stale: false,
      },
    ],
    self: { sharing: false, sharingUntil: null },
    meetup: MEETUP,
    travel: {
      mode: "moto",
      computedAt: "2026-12-06T10:00:00Z",
      members: [{ userId: "a", distanceM: 5000, durationS: 900, source: "ROUTE" }],
    },
  };
  const args = { snapshot, identities: [], selfId: "x", history: new Map(), fallbackName: "Member" };

  it("uses the figures of the route being drawn so list and line agree", () => {
    const views = buildMemberViews({ ...args, routes: [route()] });
    expect(views[0]).toMatchObject({ distanceM: 1234, durationS: 321, distanceSource: "ROUTE" });
  });

  it("keeps the snapshot's figures for an estimate or when there are no routes", () => {
    expect(buildMemberViews({ ...args, routes: [route({ source: "ESTIMATE", path: null })] })[0]).toMatchObject({
      distanceM: 5000,
      durationS: 900,
    });
    expect(buildMemberViews({ ...args })[0]).toMatchObject({ distanceM: 5000, durationS: 900 });
  });
});

describe("liveLocationService.getRoutes", () => {
  beforeEach(() => apiClient.mockReset());

  it("reads the routes of the trip and unwraps the envelope", async () => {
    apiClient.mockResolvedValue({ success: true, data: { meetupId: "flag-1", routes: [] } });
    await expect(liveLocationService.getRoutes("trip 1")).resolves.toEqual({ meetupId: "flag-1", routes: [] });
    expect(apiClient).toHaveBeenCalledWith("/api/trips/trip%201/live-location/routes");
  });
});
