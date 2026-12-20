import { classifyDay, type ClassifiedDay, type DailyForecast } from "./classify.js";

/** Open-Meteo forecasts about 16 days ahead (today + 15). */
export const FORECAST_HORIZON_DAYS = 15;
const DEFAULT_TIMEOUT_MS = 6000;
const FORECAST_TTL_MS = 30 * 60 * 1000;
const GEOCODE_TTL_MS = 24 * 60 * 60 * 1000;
const MAX_CACHE_ENTRIES = 500;

export type ForecastResult =
  | { ok: true; days: ClassifiedDay[] }
  | { ok: false; reason: "INVALID_RANGE" | "OUT_OF_RANGE" | "GEOCODE_FAILED" | "UPSTREAM_ERROR" };

export interface ForecastRequest {
  /** Place name; resolved to coordinates when `latitude`/`longitude` are absent. */
  destination?: string;
  latitude?: number;
  longitude?: number;
  /** ISO `YYYY-MM-DD`. */
  startDate: string;
  endDate: string;
  timeoutMs?: number;
  /** Injected for tests. */
  fetchImpl?: typeof fetch;
  now?: Date;
}

type CacheEntry<T> = { value: T; expiresAt: number };

const forecastCache = new Map<string, CacheEntry<ClassifiedDay[]>>();
const geocodeCache = new Map<string, CacheEntry<{ latitude: number; longitude: number } | null>>();

export function clearWeatherCaches(): void {
  forecastCache.clear();
  geocodeCache.clear();
}

function cacheGet<T>(cache: Map<string, CacheEntry<T>>, key: string, now: number): T | undefined {
  const hit = cache.get(key);
  if (!hit) return undefined;
  if (hit.expiresAt <= now) {
    cache.delete(key);
    return undefined;
  }
  return hit.value;
}

function cacheSet<T>(cache: Map<string, CacheEntry<T>>, key: string, value: T, ttl: number, now: number): void {
  if (cache.size >= MAX_CACHE_ENTRIES) {
    const oldest = cache.keys().next().value;
    if (oldest !== undefined) cache.delete(oldest);
  }
  cache.set(key, { value, expiresAt: now + ttl });
}

const ISO_DATE = /^\d{4}-\d{2}-\d{2}$/;

function parseIsoDate(value: string): number | null {
  if (!ISO_DATE.test(value)) return null;
  const ms = Date.parse(`${value}T00:00:00Z`);
  return Number.isNaN(ms) ? null : ms;
}

function toIsoDate(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}

const DAY_MS = 86_400_000;

/**
 * Clamps the requested range to what the forecast covers. Returns null when nothing overlaps.
 * Dates are the destination's own calendar dates; "today" is taken in UTC, which for Vietnam is
 * never later than the local date, so a trip starting today is always accepted.
 */
export function clampToForecastWindow(
  startDate: string,
  endDate: string,
  now: Date,
): { start: string; end: string } | null {
  const start = parseIsoDate(startDate);
  const end = parseIsoDate(endDate);
  if (start === null || end === null || start > end) return null;
  const today = parseIsoDate(now.toISOString().slice(0, 10)) as number;
  const last = today + FORECAST_HORIZON_DAYS * DAY_MS;
  const from = Math.max(start, today);
  const to = Math.min(end, last);
  if (from > to) return null;
  return { start: toIsoDate(from), end: toIsoDate(to) };
}

async function geocode(
  destination: string,
  fetchImpl: typeof fetch,
  timeoutMs: number,
  now: number,
): Promise<{ latitude: number; longitude: number } | null> {
  const key = destination.trim().toLowerCase();
  const cached = cacheGet(geocodeCache, key, now);
  if (cached !== undefined) return cached;

  // Vietnam first (most trips), then anywhere, so a foreign destination still resolves.
  for (const country of ["VN", ""]) {
    const url =
      `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(destination.trim())}` +
      `&count=1&language=en&format=json${country ? `&countryCode=${country}` : ""}`;
    try {
      const response = await fetchImpl(url, { signal: AbortSignal.timeout(timeoutMs) });
      if (!response.ok) continue;
      const data = (await response.json()) as { results?: Array<{ latitude: number; longitude: number }> };
      const first = data.results?.[0];
      if (first && Number.isFinite(first.latitude) && Number.isFinite(first.longitude)) {
        const coords = { latitude: first.latitude, longitude: first.longitude };
        cacheSet(geocodeCache, key, coords, GEOCODE_TTL_MS, now);
        return coords;
      }
    } catch {
      return null;
    }
  }
  cacheSet(geocodeCache, key, null, 10 * 60 * 1000, now);
  return null;
}

function numberOrNull(value: unknown): number | null {
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

/** Daily forecast for a destination and date range, classified for itinerary planning. Never throws. */
export async function fetchDailyForecast(request: ForecastRequest): Promise<ForecastResult> {
  const now = request.now ?? new Date();
  const nowMs = now.getTime();
  const fetchImpl = request.fetchImpl ?? fetch;
  const timeoutMs = request.timeoutMs ?? DEFAULT_TIMEOUT_MS;

  if (parseIsoDate(request.startDate) === null || parseIsoDate(request.endDate) === null) {
    return { ok: false, reason: "INVALID_RANGE" };
  }
  const window = clampToForecastWindow(request.startDate, request.endDate, now);
  if (!window) return { ok: false, reason: "OUT_OF_RANGE" };

  let latitude = request.latitude;
  let longitude = request.longitude;
  if (latitude === undefined || longitude === undefined) {
    if (!request.destination?.trim()) return { ok: false, reason: "GEOCODE_FAILED" };
    const coords = await geocode(request.destination, fetchImpl, timeoutMs, nowMs);
    if (!coords) return { ok: false, reason: "GEOCODE_FAILED" };
    ({ latitude, longitude } = coords);
  }

  const cacheKey = `${latitude.toFixed(2)},${longitude.toFixed(2)},${window.start},${window.end}`;
  const cached = cacheGet(forecastCache, cacheKey, nowMs);
  if (cached) return { ok: true, days: cached };

  const url =
    `https://api.open-meteo.com/v1/forecast?latitude=${latitude}&longitude=${longitude}` +
    `&daily=weather_code,precipitation_probability_max,precipitation_sum,temperature_2m_max,temperature_2m_min` +
    `&timezone=auto&start_date=${window.start}&end_date=${window.end}`;
  try {
    const response = await fetchImpl(url, { signal: AbortSignal.timeout(timeoutMs) });
    if (!response.ok) {
      console.warn(`[weather] forecast HTTP ${response.status}`);
      return { ok: false, reason: "UPSTREAM_ERROR" };
    }
    const data = (await response.json()) as {
      daily?: {
        time?: string[];
        weather_code?: Array<number | null>;
        precipitation_probability_max?: Array<number | null>;
        precipitation_sum?: Array<number | null>;
        temperature_2m_max?: Array<number | null>;
        temperature_2m_min?: Array<number | null>;
      };
    };
    const daily = data.daily;
    if (!daily?.time || daily.time.length === 0) return { ok: false, reason: "UPSTREAM_ERROR" };

    const days = daily.time.map((date, i) => {
      const raw: DailyForecast = {
        date,
        weatherCode: numberOrNull(daily.weather_code?.[i]),
        precipProbMax: numberOrNull(daily.precipitation_probability_max?.[i]),
        precipSum: numberOrNull(daily.precipitation_sum?.[i]),
        tempMax: numberOrNull(daily.temperature_2m_max?.[i]),
        tempMin: numberOrNull(daily.temperature_2m_min?.[i]),
      };
      return classifyDay(raw);
    });
    cacheSet(forecastCache, cacheKey, days, FORECAST_TTL_MS, nowMs);
    return { ok: true, days };
  } catch (error) {
    console.warn(`[weather] forecast failed: ${error instanceof Error ? error.message : String(error)}`);
    return { ok: false, reason: "UPSTREAM_ERROR" };
  }
}
