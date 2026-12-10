import * as React from "react";
import { describe, expect, it, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";

vi.mock("@/i18n", () => ({
  useTranslation: () => ({
    locale: "en",
    t: (key: string, params?: Record<string, string | number>) =>
      params ? `${key}:${JSON.stringify(params)}` : key,
  }),
}));

import { MemberList } from "../components/member-list";
import type { MemberView } from "../utils/view-model";

const view = (over: Partial<MemberView> = {}): MemberView => ({
  userId: "u1",
  name: "Alice",
  initial: "A",
  color: "#E8590C",
  avatarUrl: null,
  isSelf: false,
  lat: 16.05,
  lng: 108.2,
  accuracyM: null,
  headingDeg: null,
  stale: false,
  ageSeconds: 8,
  movement: "still",
  speedMps: null,
  trend: "unknown",
  trendMeters: 0,
  arrived: false,
  distanceM: null,
  durationS: null,
  distanceSource: null,
  answer: null,
  ...over,
});

const html = (views: MemberView[]) =>
  renderToStaticMarkup(<MemberList views={views} selectedUserId={null} onSelect={() => {}} />);

describe("MemberList", () => {
  it("invites you to wait when nobody is sharing", () => {
    expect(html([])).toContain("trip.liveLocation.empty");
  });

  it("shows the name, the initial and how fresh the position is", () => {
    const out = html([view()]);
    expect(out).toContain("Alice");
    expect(out).toContain(">A<");
    expect(out).toContain("trip.liveLocation.still");
    expect(out).toContain("trip.liveLocation.agoSeconds");
  });

  it("calls you 'You' instead of your own name", () => {
    const out = html([view({ isSelf: true, name: "Nhi" })]);
    expect(out).toContain("trip.liveLocation.you");
    expect(out).not.toContain(">Nhi<");
  });

  it("shows speed in km/h while moving and 'signal lost' when stale", () => {
    expect(html([view({ movement: "moving", speedMps: 1.4 })])).toContain('{&quot;speed&quot;:5}');
    const stale = html([view({ stale: true, ageSeconds: 70 })]);
    expect(stale).toContain("trip.liveLocation.lostSignal");
    expect(stale).not.toContain("agoSeconds");
  });

  it("shows road distance and time, and marks estimates", () => {
    const route = html([view({ distanceM: 1500, durationS: 204.9, distanceSource: "ROUTE" })]);
    expect(route).toContain("1.5 km");
    expect(route).toContain("3 min");
    expect(route).not.toContain("trip.liveLocation.estimate");

    const estimate = html([view({ distanceM: 850, durationS: null, distanceSource: "ESTIMATE" })]);
    expect(estimate).toContain("850 m");
    expect(estimate).toContain("trip.liveLocation.estimate");
  });

  it("shows 'arrived' instead of a distance once there", () => {
    const out = html([view({ arrived: true, distanceM: 20, durationS: 10, distanceSource: "ROUTE" })]);
    expect(out).toContain("trip.liveLocation.arrived");
    expect(out).not.toContain("20 m");
  });

  it("shows whether someone is getting closer or moving away", () => {
    expect(html([view({ trend: "closer" })])).toContain("trip.liveLocation.closer");
    expect(html([view({ trend: "farther" })])).toContain("trip.liveLocation.farther");
    expect(html([view({ trend: "steady" })])).not.toContain("trip.liveLocation.closer");
  });

  it("escapes names", () => {
    const out = html([view({ name: "<script>x</script>" })]);
    expect(out).not.toContain("<script>");
  });
});
