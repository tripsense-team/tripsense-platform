/**
 * Turns the routes the server sent into lines the map can draw. Pure functions, no DOM.
 *
 * A route is computed every ~45 s, but people keep walking in between, so the part of the line
 * already behind a member is cut off on the client: the line starts where the member is now.
 */
import type { LiveMeetup, LiveRoute } from "../types";
import { haversineMeters } from "./geo";
import { answerOf } from "./members";
import type { MemberView } from "./view-model";

export interface RouteLineProperties {
  userId: string;
  color: string;
  /** This member is the one picked in the list or on the map. */
  selected: boolean;
  /** Another member is picked, so this line is drawn faded. */
  faded: boolean;
  isSelf: boolean;
  /** Pixels to the side of the road, so people sharing a road keep their own line. */
  offset: number;
}

export type RouteLineFeature = GeoJSON.Feature<GeoJSON.LineString, RouteLineProperties>;
export type RouteLineCollection = GeoJSON.FeatureCollection<GeoJSON.LineString, RouteLineProperties>;

const EARTH_RADIUS_M = 6_371_000;

interface Local {
  x: number;
  y: number;
}

/** Equirectangular metres around a reference latitude: exact enough for a city-sized route. */
function toLocal(lng: number, lat: number, refLat: number): Local {
  const perDegree = (Math.PI * EARTH_RADIUS_M) / 180;
  return { x: lng * perDegree * Math.cos((refLat * Math.PI) / 180), y: lat * perDegree };
}

/**
 * The route from the member's current position onward. The line is cut at the point of the route
 * nearest to the member; if the member is far from every segment it is kept whole, because
 * cutting would draw a misleading stub.
 */
export function trimPathToPosition(
  path: readonly [number, number][],
  lat: number,
  lng: number,
  maxOffsetM = 150,
): [number, number][] {
  if (path.length < 2) return [...path];
  const me = toLocal(lng, lat, lat);
  let bestIndex = 0;
  let bestT = 0;
  let bestDistance = Number.POSITIVE_INFINITY;
  for (let i = 0; i + 1 < path.length; i++) {
    const a = toLocal(path[i][0], path[i][1], lat);
    const b = toLocal(path[i + 1][0], path[i + 1][1], lat);
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const lengthSquared = dx * dx + dy * dy;
    const t =
      lengthSquared === 0
        ? 0
        : Math.max(0, Math.min(1, ((me.x - a.x) * dx + (me.y - a.y) * dy) / lengthSquared));
    const distance = Math.hypot(me.x - (a.x + t * dx), me.y - (a.y + t * dy));
    if (distance < bestDistance) {
      bestDistance = distance;
      bestIndex = i;
      bestT = t;
    }
  }
  if (bestDistance > maxOffsetM) return [...path];
  const from = path[bestIndex];
  const to = path[bestIndex + 1];
  const start: [number, number] = [
    from[0] + (to[0] - from[0]) * bestT,
    from[1] + (to[1] - from[1]) * bestT,
  ];
  return [start, ...path.slice(bestIndex + 1)];
}

function validPath(path: unknown): path is [number, number][] {
  return (
    Array.isArray(path) &&
    path.length >= 2 &&
    path.every(
      (p) =>
        Array.isArray(p) &&
        p.length >= 2 &&
        Number.isFinite(p[0]) &&
        Number.isFinite(p[1]) &&
        Math.abs(p[1]) <= 90 &&
        Math.abs(p[0]) <= 180,
    )
  );
}

const LINE_STEP_PX = 6;
const LINE_SPREAD_PX = 24;

/** Gives every line its own lane, in user id order so it keeps the same side. */
function spreadSideBySide(features: RouteLineFeature[]): void {
  if (features.length < 2) return;
  const order = features.map((f) => f.properties.userId).sort();
  const step = Math.min(LINE_STEP_PX, LINE_SPREAD_PX / (features.length - 1));
  for (const feature of features) {
    feature.properties.offset =
      (order.indexOf(feature.properties.userId) - (order.length - 1) / 2) * step;
  }
}

function pathMeters(path: readonly [number, number][]): number {
  let total = 0;
  for (let i = 0; i + 1 < path.length; i++) {
    total += haversineMeters(path[i][1], path[i][0], path[i + 1][1], path[i + 1][0]);
  }
  return total;
}

/** How much of the path is still ahead of a position, from 1 (all) down to 0. */
export function shareAhead(path: readonly [number, number][], lat: number, lng: number): number {
  const whole = pathMeters(path);
  if (whole <= 0) return 1;
  return Math.min(1, pathMeters(trimPathToPosition(path, lat, lng)) / whole);
}

/** Metres from a position to the closest point of a path. */
export function metersFromPath(path: readonly [number, number][], lat: number, lng: number): number {
  if (path.length < 2) return Number.POSITIVE_INFINITY;
  const [start] = trimPathToPosition(path, lat, lng, Number.POSITIVE_INFINITY);
  return haversineMeters(lat, lng, start[1], start[0]);
}

export function buildRouteLines(args: {
  routes: readonly LiveRoute[];
  members: readonly MemberView[];
  meetup: LiveMeetup | null;
  selectedUserId: string | null;
  /** When false only your own line is hidden; everyone else's stays. */
  showAll: boolean;
}): RouteLineCollection {
  const { routes, members, meetup, selectedUserId, showAll } = args;
  const features: RouteLineFeature[] = [];
  if (!meetup) return { type: "FeatureCollection", features };

  const byId = new Map(members.map((m) => [m.userId, m]));
  const hasSelection = selectedUserId !== null && byId.has(selectedUserId);

  for (const route of routes) {
    const member = byId.get(route.userId);
    if (!member || member.arrived) continue;
    if (answerOf(meetup, member.userId) !== "going") continue;
    const selected = member.userId === selectedUserId;
    if (!showAll && member.isSelf) continue;

    // Only real roads are drawn: a straight line would cut through houses and rivers.
    if (route.source !== "ROUTE" || !validPath(route.path)) continue;
    const coordinates = trimPathToPosition(route.path, member.lat, member.lng);
    if (coordinates.length < 2) continue;

    features.push({
      type: "Feature",
      geometry: { type: "LineString", coordinates },
      properties: {
        userId: member.userId,
        color: member.color,
        selected,
        faded: hasSelection && !selected,
        isSelf: member.isSelf,
        offset: 0,
      },
    });
  }
  spreadSideBySide(features);
  // The selected member's line is drawn last so nothing covers it.
  features.sort((a, b) => Number(a.properties.selected) - Number(b.properties.selected));
  return { type: "FeatureCollection", features };
}
