import { describe, expect, it } from "vitest";
import {
  renderMeetupMarker,
  renderMemberMarker,
  renderPickMarker,
  type MemberMarkerOptions,
} from "../utils/marker-element";

const base: MemberMarkerOptions = {
  color: "#E8590C",
  initial: "N",
  label: "Nhi",
  isSelf: false,
  moving: false,
  headingDeg: null,
  stale: false,
};

const render = (over: Partial<MemberMarkerOptions> = {}) =>
  renderMemberMarker(document.createElement("div"), { ...base, ...over });

describe("member marker", () => {
  it("shows the initial on a pin in the member's colour with the name under it", () => {
    const root = render();
    expect(root.textContent).toContain("N");
    expect(root.textContent).toContain("Nhi");
    expect(root.querySelector("[data-pin-body]")?.getAttribute("fill")).toBe("#E8590C");
  });

  it("shrinks to a pin without a name when the map is zoomed far out", () => {
    const small = render({ compact: true });
    expect(small.textContent).toBe("N");
    expect(small.querySelector("[data-pin]")?.getAttribute("data-pin")).toBe("compact");
    expect(Number(small.querySelector("svg")?.getAttribute("width"))).toBeLessThan(
      Number(render().querySelector("svg")?.getAttribute("width")),
    );
  });

  it("never turns a name into markup", () => {
    const root = render({ label: '<img src=x onerror="alert(1)">', initial: "<" });
    expect(root.querySelector("img")).toBeNull();
    expect(root.textContent).toContain('<img src=x onerror="alert(1)">');
  });

  it("makes your own pin bigger with a glow", () => {
    const self = render({ isSelf: true });
    const other = render();
    expect(Number(self.querySelector("svg")?.getAttribute("width"))).toBeGreaterThan(
      Number(other.querySelector("svg")?.getAttribute("width")),
    );
    expect(self.querySelectorAll("circle").length).toBeGreaterThan(other.querySelectorAll("circle").length);
  });

  it("fades a member whose signal is stale", () => {
    expect(render({ stale: true }).style.opacity).toBe("0.55");
    expect(render().style.opacity).toBe("1");
  });

  it("points an arrow along the heading, faded while standing still", () => {
    expect(render().querySelector("[data-heading]")).toBeNull();
    expect(render({ moving: true, headingDeg: null }).querySelector("[data-heading]")).toBeNull();
    const still = render({ moving: false, headingDeg: 90 }).querySelector<HTMLElement>("[data-heading]");
    expect(still?.getAttribute("opacity")).toBe("0.45");
    const arrow = render({ moving: true, headingDeg: 215.4 }).querySelector("[data-heading]");
    expect(arrow?.getAttribute("data-heading")).toBe("215");
  });

  it("can be redrawn in place without piling up children", () => {
    const root = document.createElement("div");
    renderMemberMarker(root, base);
    const before = root.childElementCount;
    renderMemberMarker(root, { ...base, label: "Alice", initial: "A" });
    expect(root.childElementCount).toBe(before);
    expect(root.textContent).toContain("Alice");
    expect(root.textContent).not.toContain("Nhi");
  });
});

describe("flag and pick markers", () => {
  it("draws the flag with its label as plain text", () => {
    const root = renderMeetupMarker(document.createElement("div"), "<b>Cho Han</b>");
    expect(root.querySelector("b")).toBeNull();
    expect(root.textContent).toBe("<b>Cho Han</b>");
    expect(root.getAttribute("data-live-meetup")).toBe("true");
  });

  it("draws the flag without a label bubble when there is none", () => {
    const root = renderMeetupMarker(document.createElement("div"), null);
    expect(root.textContent).toBe("");
  });

  it("draws a ring for the point being picked", () => {
    const root = renderPickMarker(document.createElement("div"));
    expect(root.getAttribute("data-live-pick")).toBe("true");
  });
});
