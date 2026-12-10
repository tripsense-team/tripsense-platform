"use client";

import * as React from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  apiErrorCode,
  isFeatureDisabledError,
  liveLocationService,
} from "../services/live-location-service";
import { addressService, type NearPoint } from "../services/address-service";
import { cleanAddressQuery, isSearchable, nearKey } from "../utils/address";
import { toPositionPayload } from "../utils/position";
import { haversineMeters } from "../utils/geo";
import {
  MOVING_SPEED_MPS,
  recordSamples,
  shouldAnnounceMeetup,
  type History,
} from "../utils/members";
import { metersFromPath } from "../utils/route-lines";
import type {
  AddressSuggestion,
  LiveMeetup,
  LiveRoutes,
  LiveSnapshot,
  MeetupPayload,
  PositionPayload,
  ResolvedAddress,
  SharingDuration,
} from "../types";

export const liveLocationKey = (tripId: string) =>
  ["trip-live-location", tripId] as const;

/**
 * The group is asked for fresh positions this often while someone is moving, and every
 * [STILL_POLL_MS] while everyone stands still.
 */
export const POLL_MS = 2_000;
export const STILL_POLL_MS = 5_000;

/**
 * The browser's own position is sent at most this often. The server refuses pings under 2 s apart,
 * so the margin absorbs network jitter.
 */
export const SEND_EVERY_MS = 2_200;
export const STILL_SEND_EVERY_MS = 5_000;

/** True while any member of the snapshot is on the move. */
export function someoneMoving(snapshot: LiveSnapshot | undefined): boolean {
  return !!snapshot?.members.some((m) => (m.speedMps ?? 0) >= MOVING_SPEED_MPS);
}

/** A still device sends its last position again after this long, so it never goes stale. */
const HEARTBEAT_MS = 10_000;

export function useLiveSnapshot(tripId: string, enabled: boolean) {
  return useQuery<LiveSnapshot>({
    queryKey: liveLocationKey(tripId),
    queryFn: () => liveLocationService.getSnapshot(tripId),
    enabled: enabled && !!tripId,
    // Keep polling through short outages; stop when the feature is off or the trip is gone.
    refetchInterval: (query) => {
      const error = query.state.error as { status?: number } | null;
      if (isFeatureDisabledError(error) || error?.status === 404) return false;
      return someoneMoving(query.state.data) ? POLL_MS : STILL_POLL_MS;
    },
    retry: (count, error) => !isFeatureDisabledError(error) && count < 1,
    staleTime: 0,
  });
}

/**
 * Routes are asked for this often (while still, and while someone moves). Asking is cheap: the
 * server only computes a route when one is out of date.
 */
export const ROUTES_POLL_MS = 15_000;
export const MOVING_ROUTES_POLL_MS = 6_000;

export const liveRoutesKey = (tripId: string) =>
  ["trip-live-location", tripId, "routes"] as const;

/**
 * The routes of the sharing members to the flag. Asked only while there is a flag; a failure just
 * means no lines (the map keeps working), so nothing here ever reaches the user as an error.
 */
export function useLiveRoutes(tripId: string, enabled: boolean, moving = false) {
  return useQuery<LiveRoutes>({
    queryKey: liveRoutesKey(tripId),
    queryFn: () => liveLocationService.getRoutes(tripId),
    enabled: enabled && !!tripId,
    refetchInterval: (query) => {
      const error = query.state.error as { status?: number } | null;
      if (isFeatureDisabledError(error) || error?.status === 404) return false;
      return moving ? MOVING_ROUTES_POLL_MS : ROUTES_POLL_MS;
    },
    retry: false,
    staleTime: 0,
  });
}

export function useLiveLocationActions(tripId: string) {
  const queryClient = useQueryClient();
  const refresh = () =>
    queryClient.invalidateQueries({ queryKey: liveLocationKey(tripId) });

  const startSharing = useMutation({
    mutationFn: (minutes: SharingDuration) =>
      liveLocationService.startSharing(tripId, minutes),
    onSuccess: refresh,
  });
  const stopSharing = useMutation({
    mutationFn: () => liveLocationService.stopSharing(tripId),
    onSuccess: refresh,
  });
  const setMeetup = useMutation({
    mutationFn: (payload: MeetupPayload) => liveLocationService.setMeetup(tripId, payload),
    onSuccess: refresh,
  });
  const answerMeetup = useMutation({
    mutationFn: ({ meetupId, going }: { meetupId: string; going: boolean }) =>
      liveLocationService.answerMeetup(tripId, meetupId, going),
    // Also after a refusal: the flag may have moved in the meantime.
    onSettled: refresh,
  });
  const clearMeetup = useMutation({
    mutationFn: () => liveLocationService.clearMeetup(tripId),
    onSuccess: refresh,
  });
  return { startSharing, stopSharing, setMeetup, answerMeetup, clearMeetup };
}

export type SenderStatus = "idle" | "watching" | "denied" | "unavailable" | "unsupported";

/** True when this browser has no geolocation at all. */
function lacksGeolocation(): boolean {
  return typeof navigator === "undefined" || !navigator.geolocation;
}

/**
 * Sends the browser's position while [active]. It stops when the tab is hidden and resumes when
 * it is shown again; nothing is sent when [active] is false.
 */
export function useLocationSender(options: {
  tripId: string;
  active: boolean;
  onSessionLost: () => void;
}) {
  const { tripId, active } = options;
  const [outcome, setOutcome] = React.useState<Exclude<SenderStatus, "idle" | "unsupported"> | null>(null);
  const [position, setPosition] = React.useState<PositionPayload | null>(null);
  const lostRef = React.useRef(options.onSessionLost);
  React.useEffect(() => {
    lostRef.current = options.onSessionLost;
  }, [options.onSessionLost]);

  React.useEffect(() => {
    if (!active || lacksGeolocation()) return;

    let watchId: number | null = null;
    let lastSentAt = 0;
    let lastPayload: PositionPayload | null = null;
    let sentPayload: PositionPayload | null = null;
    let trailing: number | null = null;

    const send = (payload: PositionPayload) => {
      lastSentAt = Date.now();
      sentPayload = payload;
      liveLocationService.sendPosition(tripId, payload).catch((error: unknown) => {
        if (apiErrorCode(error) === "LIVE_LOCATION_NOT_SHARING") lostRef.current();
        // Rate limits and short outages are ignored: the next position follows in seconds.
      });
    };

    const onPosition = (position: GeolocationPosition) => {
      const payload = toPositionPayload(position.coords);
      if (!payload) return;
      lastPayload = payload;
      setOutcome("watching");
      setPosition(payload);
      const moving =
        (payload.speedMps ?? 0) >= MOVING_SPEED_MPS ||
        (sentPayload !== null &&
          haversineMeters(sentPayload.lat, sentPayload.lng, payload.lat, payload.lng) >= 5);
      const wait = (moving ? SEND_EVERY_MS : STILL_SEND_EVERY_MS) - (Date.now() - lastSentAt);
      if (trailing !== null) window.clearTimeout(trailing);
      trailing = null;
      // Sends now, or once the interval is up, so the last fix before stopping is not lost.
      if (wait <= 0) send(payload);
      else {
        trailing = window.setTimeout(() => {
          if (!document.hidden && lastPayload) send(lastPayload);
        }, wait);
      }
    };

    const stopWatching = () => {
      if (watchId !== null) {
        navigator.geolocation.clearWatch(watchId);
        watchId = null;
      }
    };

    const startWatching = () => {
      if (watchId !== null || document.hidden) return;
      watchId = navigator.geolocation.watchPosition(
        onPosition,
        (error) => {
          if (error.code === 1) {
            stopWatching();
            setOutcome("denied");
          } else {
            setOutcome("unavailable");
          }
        },
        { enableHighAccuracy: true, maximumAge: 1_000, timeout: 20_000 },
      );
    };

    const onVisibility = () => (document.hidden ? stopWatching() : startWatching());
    document.addEventListener("visibilitychange", onVisibility);
    startWatching();

    const heartbeat = window.setInterval(() => {
      if (!document.hidden && lastPayload && Date.now() - lastSentAt >= HEARTBEAT_MS) {
        send(lastPayload);
      }
    }, HEARTBEAT_MS / 2);

    return () => {
      document.removeEventListener("visibilitychange", onVisibility);
      window.clearInterval(heartbeat);
      if (trailing !== null) window.clearTimeout(trailing);
      setPosition(null);
      stopWatching();
      setOutcome(null);
    };
  }, [active, tripId]);

  const status: SenderStatus = !active
    ? "idle"
    : lacksGeolocation()
      ? "unsupported"
      : (outcome ?? "idle");
  return { status, position: active ? position : null };
}

/** Leaving your route by more than this, twice in a row, asks for a new one at once. */
export const OFF_ROUTE_METERS = 40;
const OFF_ROUTE_ACCURACY_M = 50;
const REROUTE_EVERY_MS = 6_000;

export function useReroute(
  tripId: string,
  position: PositionPayload | null,
  ownPath: readonly [number, number][] | null,
  onOffRoute: () => void,
) {
  const strikes = React.useRef(0);
  const askedAt = React.useRef(0);
  const ask = React.useRef(onOffRoute);
  React.useEffect(() => {
    ask.current = onOffRoute;
  }, [onOffRoute]);
  const path = React.useRef(ownPath);
  React.useEffect(() => {
    path.current = ownPath;
  }, [ownPath]);

  React.useEffect(() => {
    if (!position || !path.current) return;
    if ((position.accuracyM ?? 0) > OFF_ROUTE_ACCURACY_M) return;
    if (metersFromPath(path.current, position.lat, position.lng) <= OFF_ROUTE_METERS) {
      strikes.current = 0;
      return;
    }
    strikes.current += 1;
    if (strikes.current < 2 || Date.now() - askedAt.current < REROUTE_EVERY_MS) return;
    askedAt.current = Date.now();
    // The server routes from the position it holds, so give it this one first.
    liveLocationService
      .sendPosition(tripId, position)
      .catch(() => {})
      .finally(() => ask.current());
  }, [tripId, position]);
}

const lastSeenKey = (tripId: string) => `tripsense:live-location:meetup:${tripId}`;

/**
 * Tells the viewer when someone plants a new flag. The first look only records the flag already
 * there; a flag is announced once per device, and never to the person who planted it.
 */
export function useMeetupAnnouncer(args: {
  tripId: string;
  ready: boolean;
  meetup: LiveMeetup | null;
  selfId: string | null | undefined;
}) {
  const { tripId, ready, meetup, selfId } = args;
  const [announced, setAnnounced] = React.useState<LiveMeetup | null>(null);
  const firstLook = React.useRef(true);

  React.useEffect(() => {
    if (!ready) return;
    let lastSeen: string | null = null;
    try {
      lastSeen = window.localStorage.getItem(lastSeenKey(tripId));
    } catch {
      // Storage can be blocked; the flag is then announced once per page load.
    }
    const announce = shouldAnnounceMeetup(meetup, lastSeen, selfId, firstLook.current);
    firstLook.current = false;
    if (meetup) {
      try {
        window.localStorage.setItem(lastSeenKey(tripId), meetup.id);
      } catch {
        // ignore
      }
    }
    if (announce && meetup) setAnnounced(meetup);
    // Only a different flag matters here, not every refresh of the same one.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [ready, meetup?.id, tripId, selfId]);

  // A removed or replaced flag is no longer announced.
  const current = announced && meetup && announced.id === meetup.id ? announced : null;
  return { announced: current, dismiss: () => setAnnounced(null) };
}

/** A clock that ticks every [everyMs], for "still sharing for 52 min". */
export function useNow(everyMs = 30_000): number {
  const [now, setNow] = React.useState(() => Date.now());
  React.useEffect(() => {
    const id = window.setInterval(() => setNow(Date.now()), everyMs);
    return () => window.clearInterval(id);
  }, [everyMs]);
  return now;
}

/**
 * Rolling position history per member, used for "moving" and "getting closer". It is updated while
 * rendering, once per new snapshot, and uses the server's clock so it stays pure.
 */
export function useMemberHistory(snapshot: LiveSnapshot | undefined): History {
  const [state, setState] = React.useState<{ source: LiveSnapshot | undefined; history: History }>({
    source: undefined,
    history: new Map(),
  });
  if (snapshot && snapshot !== state.source) {
    const next = recordSamples(state.history, snapshot.members, Date.parse(snapshot.serverTime));
    setState({ source: snapshot, history: next });
    return next;
  }
  return state.history;
}

/** The box waits this long after the last key before it asks. */
export const ADDRESS_DEBOUNCE_MS = 350;

/**
 * Address suggestions for what is being typed. Nothing is asked for fewer than three characters,
 * and only after typing pauses, so each search costs one call rather than one per key.
 */
export function useAddressSuggestions(query: string, near: NearPoint | null) {
  const [settled, setSettled] = React.useState("");
  React.useEffect(() => {
    const timer = setTimeout(() => setSettled(cleanAddressQuery(query)), ADDRESS_DEBOUNCE_MS);
    return () => clearTimeout(timer);
  }, [query]);

  const searchable = isSearchable(settled);
  return {
    // What the list below the box was asked for, so it is cleared the moment typing stops being searchable.
    settled: searchable ? settled : "",
    query: useQuery<AddressSuggestion[]>({
      queryKey: ["address-suggestions", settled, nearKey(near)],
      queryFn: () => addressService.suggest(settled, near),
      enabled: searchable,
      staleTime: 60_000,
      retry: false,
    }),
  };
}

export function useResolveAddress() {
  return useMutation<ResolvedAddress, unknown, string>({
    mutationFn: (placeId) => addressService.resolve(placeId),
  });
}
