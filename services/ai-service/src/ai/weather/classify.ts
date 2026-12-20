/**
 * Day-by-day weather rules. Pure functions only: the thresholds are business rules, so they live
 * here in plain sight and are unit-tested, and the model only ever receives the result.
 */

export type Suitability = "GOOD" | "FAIR" | "POOR" | "UNKNOWN";

export interface DailyForecast {
  /** ISO date `YYYY-MM-DD` in the destination's own time zone. */
  date: string;
  /** WMO weather interpretation code. */
  weatherCode: number | null;
  /** Highest hourly chance of precipitation that day, 0-100. */
  precipProbMax: number | null;
  /** Total precipitation that day, millimetres. */
  precipSum: number | null;
  tempMax: number | null;
  tempMin: number | null;
}

export interface ClassifiedDay extends DailyForecast {
  suitability: Suitability;
  /** Hot enough to avoid outdoor plans around midday. */
  hot: boolean;
}

export const WEATHER_THRESHOLDS = {
  poorPrecipProb: 60,
  poorPrecipSumMm: 10,
  fairPrecipProb: 30,
  fairPrecipSumMm: 2,
  hotTempC: 35,
} as const;

/** WMO codes: 61-67 rain, 80-82 rain showers, 95-99 thunderstorm. */
function isPoorCode(code: number): boolean {
  return (code >= 61 && code <= 67) || (code >= 80 && code <= 82) || (code >= 95 && code <= 99);
}

/** WMO codes: 51-57 drizzle, 45-48 fog. */
function isFairCode(code: number): boolean {
  return (code >= 51 && code <= 57) || (code >= 45 && code <= 48);
}

export function classifyDay(day: DailyForecast): ClassifiedDay {
  const { weatherCode, precipProbMax, precipSum, tempMax } = day;
  const hot = tempMax !== null && tempMax >= WEATHER_THRESHOLDS.hotTempC;

  const hasSignal = weatherCode !== null || precipProbMax !== null || precipSum !== null;
  if (!hasSignal) return { ...day, suitability: "UNKNOWN", hot };

  const poor =
    (precipProbMax !== null && precipProbMax >= WEATHER_THRESHOLDS.poorPrecipProb) ||
    (precipSum !== null && precipSum >= WEATHER_THRESHOLDS.poorPrecipSumMm) ||
    (weatherCode !== null && isPoorCode(weatherCode));
  if (poor) return { ...day, suitability: "POOR", hot };

  const fair =
    (precipProbMax !== null && precipProbMax >= WEATHER_THRESHOLDS.fairPrecipProb) ||
    (precipSum !== null && precipSum >= WEATHER_THRESHOLDS.fairPrecipSumMm) ||
    (weatherCode !== null && isFairCode(weatherCode));
  return { ...day, suitability: fair ? "FAIR" : "GOOD", hot };
}

const WMO_LABELS_VI: Array<[number, number, string]> = [
  [0, 0, "trời quang"],
  [1, 3, "ít mây đến nhiều mây"],
  [45, 48, "sương mù"],
  [51, 57, "mưa phùn"],
  [61, 67, "mưa"],
  [71, 77, "tuyết"],
  [80, 82, "mưa rào"],
  [85, 86, "mưa tuyết"],
  [95, 99, "dông"],
];

export function describeWeatherCode(code: number | null): string {
  if (code === null) return "không rõ";
  const hit = WMO_LABELS_VI.find(([from, to]) => code >= from && code <= to);
  return hit ? hit[2] : "không rõ";
}
