"use client";

import * as React from "react";
import * as mapvinagl from "mapvina-gl";
import "mapvina-gl/dist/mapvina-gl.css";
import {
  COMPACT_BELOW_ZOOM,
  renderMeetupMarker,
  renderMemberMarker,
  renderPickMarker,
} from "../utils/marker-element";
import { glideAt, glideTowards, type Glide } from "../utils/glide";
import type { LiveMeetup } from "../types";
import type { RouteLineCollection } from "../utils/route-lines";
import type { MemberView } from "../utils/view-model";
import { dayColor, type TripPin } from "../utils/trip-pins";

const ROUTES_SOURCE = "live-routes";
const SELF_GLIDE_MS = 700;
const OTHERS_GLIDE_MS = 2_000;
const EMPTY_ROUTES: RouteLineCollection = { type: "FeatureCollection", features: [] };

/** Adds the route source and layers once the style is ready; later calls only swap the data. */
function drawRoutes(map: mapvinagl.Map, data: RouteLineCollection) {
  const existing = map.getSource(ROUTES_SOURCE) as mapvinagl.GeoJSONSource | undefined;
  if (existing) {
    existing.setData(data);
    return;
  }
  map.addSource(ROUTES_SOURCE, { type: "geojson", data });
  // Your own line is a little bolder, the picked one boldest.
  const width = ["case", ["get", "selected"], 6, ["get", "isSelf"], 5.5, 4] as mapvinagl.ExpressionSpecification;
  const offset = ["get", "offset"] as mapvinagl.ExpressionSpecification;
  const opacity = ["case", ["get", "faded"], 0.35, 0.95] as mapvinagl.ExpressionSpecification;
  map.addLayer({
    id: "live-routes-casing",
    type: "line",
    source: ROUTES_SOURCE,
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": "#ffffff",
      "line-width": ["case", ["get", "selected"], 10, ["get", "isSelf"], 8.5, 7] as mapvinagl.ExpressionSpecification,
      "line-offset": offset,
      "line-opacity": ["case", ["get", "faded"], 0.3, 0.9] as mapvinagl.ExpressionSpecification,
    },
  });
  map.addLayer({
    id: "live-routes-line",
    type: "line",
    source: ROUTES_SOURCE,
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": ["get", "color"],
      "line-width": width,
      "line-opacity": opacity,
      "line-offset": offset,
    },
  });
}

const MAPVINA_API_KEY = process.env.NEXT_PUBLIC_MAPVINA_API_KEY;
const STYLE_URL = MAPVINA_API_KEY
  ? `https://maps.mapvina.com/styles/v2/streets.json?key=${encodeURIComponent(MAPVINA_API_KEY)}`
  : null;

/** Plain raster map when no MapVina key is configured (local development). */
const FALLBACK_STYLE: mapvinagl.StyleSpecification = {
  version: 8,
  sources: {
    tiles: {
      type: "raster",
      tiles: ["https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png"],
      tileSize: 256,
      attribution:
        '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> &copy; CARTO',
    },
  },
  layers: [{ id: "tiles", type: "raster", source: "tiles" }],
};

const DEFAULT_CENTER: [number, number] = [108.2022, 16.0544];

export interface FocusPoint {
  lat: number;
  lng: number;
  /** Changes every time the same point should be focused again. */
  nonce: number;
}

export interface GroupMapProps {
  members: MemberView[];
  meetup: LiveMeetup | null;
  /** Lines from each member to the flag; omit for none. */
  routeLines?: RouteLineCollection;
  youLabel: string;
  selectedUserId: string | null;
  onSelectMember: (userId: string) => void;
  /** While true a click on the map picks a point for the flag. */
  pickMode: boolean;
  pickedPoint: { lat: number; lng: number } | null;
  onPickPoint: (point: { lat: number; lng: number }) => void;
  focusPoint: FocusPoint | null;
  /** The camera keeps this member centred as they move. */
  followUserId?: string | null;
  /** Changes every time the whole group should be brought back into view. */
  fitNonce?: number;
  /** The user dragged the map, so it should stop following anyone. */
  onUserMove?: () => void;
  /** Itinerary places, drawn under everything that is about people. */
  places?: TripPin[];
  /** Set when the user picked days: the camera then shows those places. */
  placesFocusKey?: string | null;
  onSelectPlace?: (itemId: string) => void;
}

const SVG = (paths: string) =>
  `<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`;

/** Fixed icon markup only; nothing from the server goes through innerHTML. */
const PLACE_ICONS = {
  MEAL: SVG('<path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/>'),
  HOTEL: SVG('<path d="M2 4v16"/><path d="M2 8h18a2 2 0 0 1 2 2v10"/><path d="M2 17h20"/><path d="M6 8v9"/>'),
  CAFE: SVG('<path d="M10 2v2"/><path d="M14 2v2"/><path d="M6 2v2"/><path d="M16 8a1 1 0 0 1 1 1v8a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V9a1 1 0 0 1 1-1h14a4 4 0 1 1 0 8h-1"/>'),
  PLACE: SVG('<circle cx="12" cy="12" r="10"/><path d="M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20"/><path d="M2 12h20"/>'),
};

const span = (className: string, text = "") => {
  const element = document.createElement("span");
  element.className = className;
  element.textContent = text;
  return element;
};

/**
 * A named card pointing at the place: what it is, its position in the day (on a badge in the day's
 * colour), its name and its rating.
 */
function createPlaceMarker(pin: TripPin, onSelect: () => void): HTMLButtonElement {
  const element = document.createElement("button");
  element.type = "button";
  element.title = pin.title;
  element.setAttribute("aria-label", `${pin.order}. ${pin.title}`);
  element.className = "group block pb-2";
  element.style.zIndex = "1";

  const card = span(
    "relative flex items-center gap-2 rounded-full bg-white py-1.5 pl-1.5 pr-3.5 text-slate-800 shadow-lg ring-1 ring-black/5 group-hover:bg-slate-50 group-focus-visible:ring-2 group-focus-visible:ring-slate-900",
  );
  const circle = span("flex size-8 shrink-0 items-center justify-center rounded-full text-white");
  const kind = pin.isCafe ? "CAFE" : pin.type === "MEAL" || pin.type === "HOTEL" ? pin.type : "PLACE";
  circle.style.backgroundColor = { CAFE: "#d9730d", MEAL: "#f76707", HOTEL: "#8d5a3b", PLACE: "#12b886" }[kind];
  circle.innerHTML = PLACE_ICONS[kind];
  const badge = span(
    "absolute -left-1 -top-1.5 flex size-5 items-center justify-center rounded-full border-2 border-white text-[11px] font-bold text-white",
    String(pin.order),
  );
  badge.style.backgroundColor = dayColor(pin.dayNumber);
  card.append(circle, badge, span("max-w-40 truncate text-sm font-bold", pin.title));
  if (pin.rating !== null) {
    card.append(span("text-sm font-bold text-amber-500", `★${pin.rating.toFixed(1)}`));
  }
  element.append(card, span("absolute bottom-0.5 left-1/2 size-3 -translate-x-1/2 rotate-45 bg-white"));
  element.addEventListener("click", (event) => {
    event.stopPropagation();
    onSelect();
  });
  return element;
}

/** Everyone, the flag and the drawn roads in one view. */
function fitGroup(map: mapvinagl.Map, props: GroupMapProps, duration: number) {
  const bounds = new mapvinagl.LngLatBounds();
  props.members.forEach((m) => bounds.extend([m.lng, m.lat]));
  if (props.meetup) bounds.extend([props.meetup.lng, props.meetup.lat]);
  props.routeLines?.features.forEach((feature) =>
    feature.geometry.coordinates.forEach((p) => bounds.extend([p[0], p[1]])),
  );
  if (bounds.isEmpty()) return;
  if (props.members.length + (props.meetup ? 1 : 0) === 1) {
    map.easeTo({ center: bounds.getCenter(), zoom: 15, duration });
  } else {
    map.fitBounds(bounds, { padding: 70, maxZoom: 16, duration });
  }
}

export function GroupMap(props: GroupMapProps) {
  const containerRef = React.useRef<HTMLDivElement | null>(null);
  const mapRef = React.useRef<mapvinagl.Map | null>(null);
  const memberMarkers = React.useRef(new Map<string, mapvinagl.Marker>());
  const glides = React.useRef(new Map<string, Glide>());
  const frame = React.useRef<number | null>(null);
  const [compact, setCompact] = React.useState(false);

  /** Moves the sliding markers every frame until they have all arrived. */
  const animate = React.useCallback(() => {
    if (frame.current !== null) return;
    const step = () => {
      const now = performance.now();
      let moving = false;
      glides.current.forEach((glide, id) => {
        const here = glideAt(glide, now);
        memberMarkers.current.get(id)?.setLngLat([here.lng, here.lat]);
        moving = moving || now - glide.start < glide.length;
      });
      frame.current = moving ? requestAnimationFrame(step) : null;
    };
    frame.current = requestAnimationFrame(step);
  }, []);
  React.useEffect(
    () => () => {
      if (frame.current !== null) cancelAnimationFrame(frame.current);
      frame.current = null;
    },
    [],
  );
  const meetupMarker = React.useRef<mapvinagl.Marker | null>(null);
  const pickMarker = React.useRef<mapvinagl.Marker | null>(null);
  const placeMarkers = React.useRef<mapvinagl.Marker[]>([]);
  const fittedPlaces = React.useRef<string | null>(null);
  const fitted = React.useRef(false);
  const latest = React.useRef(props);
  React.useEffect(() => {
    latest.current = props;
  });

  // Create the map once.
  React.useEffect(() => {
    if (!containerRef.current) return;
    const map = new mapvinagl.Map({
      container: containerRef.current,
      style: STYLE_URL ?? FALLBACK_STYLE,
      center: DEFAULT_CENTER,
      zoom: 12,
      attributionControl: { compact: true },
    });
    map.addControl(new mapvinagl.NavigationControl({ showCompass: false }), "top-right");
    map.on("click", (event) => {
      const current = latest.current;
      if (current.pickMode) {
        current.onPickPoint({ lat: event.lngLat.lat, lng: event.lngLat.lng });
      }
    });
    map.on("dragstart", () => latest.current.onUserMove?.());
    map.on("zoomend", () => setCompact(map.getZoom() < COMPACT_BELOW_ZOOM));
    mapRef.current = map;
    const markers = memberMarkers.current;
    const slides = glides.current;
    return () => {
      markers.forEach((marker) => marker.remove());
      markers.clear();
      slides.clear();
      meetupMarker.current?.remove();
      pickMarker.current?.remove();
      map.remove();
      mapRef.current = null;
      fitted.current = false;
    };
  }, []);

  // Routes to the flag. The data is applied now if the style is ready, otherwise when it is.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    const data = props.routeLines ?? EMPTY_ROUTES;
    const apply = () => drawRoutes(map, data);
    try {
      apply();
      return;
    } catch {
      // The style is not done loading yet: draw as soon as it is.
    }
    map.once("load", apply);
    return () => {
      map.off("load", apply);
    };
  }, [props.routeLines]);

  // Members.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    const seen = new Set<string>();
    for (const member of props.members) {
      seen.add(member.userId);
      let marker = memberMarkers.current.get(member.userId);
      if (!marker) {
        const element = document.createElement("div");
        element.addEventListener("click", (event) => {
          event.stopPropagation();
          latest.current.onSelectMember(member.userId);
        });
        marker = new mapvinagl.Marker({ element, anchor: "bottom" })
          .setLngLat([member.lng, member.lat])
          .addTo(map);
        memberMarkers.current.set(member.userId, marker);
      }
      const point = { lat: member.lat, lng: member.lng };
      const glide = glides.current.get(member.userId);
      if (!glide) {
        glides.current.set(member.userId, { from: point, to: point, start: 0, length: 0 });
      } else if (glide.to.lat !== point.lat || glide.to.lng !== point.lng) {
        const length = member.isSelf ? SELF_GLIDE_MS : OTHERS_GLIDE_MS;
        glides.current.set(member.userId, glideTowards(glide, point, performance.now(), length));
      }
      renderMemberMarker(marker.getElement(), {
        color: member.color,
        initial: member.initial,
        label: member.isSelf ? props.youLabel : member.name,
        isSelf: member.isSelf,
        moving: member.movement === "moving",
        headingDeg: member.headingDeg,
        stale: member.stale,
        compact: compact && member.userId !== props.selectedUserId,
      });
      marker.getElement().style.zIndex = member.isSelf ? "3" : "2";
    }
    memberMarkers.current.forEach((marker, id) => {
      if (!seen.has(id)) {
        marker.remove();
        memberMarkers.current.delete(id);
        glides.current.delete(id);
      }
    });
    animate();

    // Show everyone once, then leave the camera to the user.
    if (!fitted.current && (props.members.length > 0 || props.meetup)) {
      fitGroup(map, latest.current, 0);
      fitted.current = true;
    }
  }, [props.members, props.meetup, props.youLabel, props.selectedUserId, compact, animate]);

  // The flag.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    if (!props.meetup) {
      meetupMarker.current?.remove();
      meetupMarker.current = null;
      return;
    }
    if (!meetupMarker.current) {
      meetupMarker.current = new mapvinagl.Marker({
        element: document.createElement("div"),
        anchor: "bottom",
      })
        .setLngLat([props.meetup.lng, props.meetup.lat])
        .addTo(map);
    }
    meetupMarker.current.setLngLat([props.meetup.lng, props.meetup.lat]);
    renderMeetupMarker(meetupMarker.current.getElement(), props.meetup.label);
  }, [props.meetup]);

  // Itinerary places.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    placeMarkers.current = (props.places ?? []).map((pin) =>
      new mapvinagl.Marker({
        element: createPlaceMarker(pin, () => latest.current.onSelectPlace?.(pin.itemId)),
        anchor: "bottom",
      })
        .setLngLat([pin.lng, pin.lat])
        .addTo(map),
    );
    return () => {
      placeMarkers.current.forEach((marker) => marker.remove());
      placeMarkers.current = [];
    };
  }, [props.places]);

  // Show the places of the days the user picked, once their positions are all known.
  React.useEffect(() => {
    const map = mapRef.current;
    const key = props.placesFocusKey;
    if (!map || !key || key === fittedPlaces.current || !props.places?.length) return;
    fittedPlaces.current = key;
    const bounds = new mapvinagl.LngLatBounds();
    props.places.forEach((pin) => bounds.extend([pin.lng, pin.lat]));
    const current = latest.current;
    current.members.forEach((m) => bounds.extend([m.lng, m.lat]));
    if (current.meetup) bounds.extend([current.meetup.lng, current.meetup.lat]);
    // Room for the day chips above and half a place card at the sides.
    map.fitBounds(bounds, {
      padding: { top: 120, bottom: 80, left: 110, right: 110 },
      maxZoom: 15,
      duration: 600,
    });
  }, [props.placesFocusKey, props.places]);

  // The point being picked for a new flag.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    if (!props.pickedPoint) {
      pickMarker.current?.remove();
      pickMarker.current = null;
      return;
    }
    if (!pickMarker.current) {
      pickMarker.current = new mapvinagl.Marker({
        element: document.createElement("div"),
        anchor: "center",
      })
        .setLngLat([props.pickedPoint.lng, props.pickedPoint.lat])
        .addTo(map);
      renderPickMarker(pickMarker.current.getElement());
    }
    pickMarker.current.setLngLat([props.pickedPoint.lng, props.pickedPoint.lat]);
  }, [props.pickedPoint]);

  // Move to the chosen member.
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map || !props.selectedUserId) return;
    const member = latest.current.members.find((m) => m.userId === props.selectedUserId);
    if (member) map.flyTo({ center: [member.lng, member.lat], zoom: Math.max(map.getZoom(), 15), duration: 600 });
  }, [props.selectedUserId]);

  // Stay on the followed member as they move.
  const followed = props.followUserId
    ? props.members.find((m) => m.userId === props.followUserId)
    : undefined;
  const followedLat = followed?.lat;
  const followedLng = followed?.lng;
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map || followedLat === undefined || followedLng === undefined) return;
    map.easeTo({
      center: [followedLng, followedLat],
      zoom: Math.max(map.getZoom(), 15),
      duration: 600,
    });
  }, [followedLat, followedLng]);

  React.useEffect(() => {
    const map = mapRef.current;
    if (map && props.fitNonce) fitGroup(map, latest.current, 600);
  }, [props.fitNonce]);

  // Move to a requested point (the flag).
  React.useEffect(() => {
    const map = mapRef.current;
    if (!map || !props.focusPoint) return;
    map.flyTo({
      center: [props.focusPoint.lng, props.focusPoint.lat],
      zoom: Math.max(map.getZoom(), 15),
      duration: 600,
    });
  }, [props.focusPoint]);

  React.useEffect(() => {
    const canvas = mapRef.current?.getCanvas();
    if (canvas) canvas.style.cursor = props.pickMode ? "crosshair" : "";
  }, [props.pickMode]);

  return <div ref={containerRef} className="size-full min-h-[320px]" data-testid="group-map" />;
}
