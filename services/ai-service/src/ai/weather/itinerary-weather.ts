import { describeWeatherCode, type ClassifiedDay } from "./classify.js";
import { fetchDailyForecast } from "./forecast.js";

/** Forecast attached to one planning run, shared by the prompt and the proposal guard. */
export interface PlanningWeather {
  /** Trip day 1 date, `YYYY-MM-DD`. */
  startDate: string;
  days: ClassifiedDay[];
  /** The guard rejects a proposal once per run, so the model can correct itself without looping. */
  guardTripped?: boolean;
}

interface BriefLike {
  where?: { destinationText?: string };
  when?: { startDate?: string; endDate?: string; type?: string };
}

/**
 * Returns what to look up, or null when the traveler has not chosen dates. Flexible trips get
 * placeholder dates from `resolveFlexibleDates`; those are not real plans and must never be
 * forecast.
 */
export function forecastTargetFromBrief(
  brief: BriefLike | undefined,
): { destination: string; startDate: string; endDate: string } | null {
  const destination = brief?.where?.destinationText?.trim();
  const when = brief?.when;
  if (!destination || !when?.startDate || !when.endDate) return null;
  if (when.type === "flexible") return null;
  return { destination, startDate: when.startDate, endDate: when.endDate };
}

export async function loadPlanningWeather(
  brief: BriefLike | undefined,
  options?: { fetchImpl?: typeof fetch; now?: Date },
): Promise<PlanningWeather | null> {
  const target = forecastTargetFromBrief(brief);
  if (!target) return null;
  const result = await fetchDailyForecast({ ...target, ...options });
  if (!result.ok) return null;
  return { startDate: target.startDate, days: result.days };
}

const DAY_MS = 86_400_000;

function dayNumberOf(date: string, startDate: string): number {
  return Math.round((Date.parse(`${date}T00:00:00Z`) - Date.parse(`${startDate}T00:00:00Z`)) / DAY_MS) + 1;
}

const SUITABILITY_LABEL: Record<ClassifiedDay["suitability"], string> = {
  GOOD: "THUẬN LỢI",
  FAIR: "TẠM ỔN",
  POOR: "KHÔNG THUẬN LỢI",
  UNKNOWN: "KHÔNG RÕ",
};

/** One line per day for the system prompt: numbers and fixed labels only, no free text. */
export function formatWeatherSummary(weather: PlanningWeather): string {
  return weather.days
    .map((d) => {
      const parts = [
        describeWeatherCode(d.weatherCode),
        d.precipProbMax !== null ? `khả năng mưa ${Math.round(d.precipProbMax)}%` : null,
        d.precipSum !== null ? `${d.precipSum.toFixed(1)} mm` : null,
        d.tempMin !== null && d.tempMax !== null
          ? `${Math.round(d.tempMin)}–${Math.round(d.tempMax)}°C`
          : null,
      ].filter(Boolean);
      const hot = d.hot ? " · NÓNG GẮT" : "";
      return `- Ngày ${dayNumberOf(d.date, weather.startDate)} (${d.date}): ${SUITABILITY_LABEL[d.suitability]}${hot} — ${parts.join(", ")}`;
    })
    .join("\n");
}

function normalize(text: string): string {
  return text
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/đ/gi, "d")
    .toLowerCase();
}

const OUTDOOR_KEYWORDS = [
  "bai bien", "bien", "beach", "nui", "deo", "ban dao", "cong vien", "park", "vuon", "garden",
  "thac", "waterfall", "ho tay", "ho guom", "ho xuan huong", "lake", "cau", "bridge", "doi", "hill", "cho dem", "night market",
  "trekking", "leo nui", "di bo", "kayak", "lan bien", "cano", "ca no", "cap treo", "cable car",
  "dao", "island", "ngu hanh son", "son tra", "ba na", "marble mountains",
];

/** Outdoor if it is a beach, or an attraction/activity whose name or address says so. */
export function isOutdoorActivity(activity: {
  category?: string;
  title?: string;
  address?: string;
}): boolean {
  if (activity.category === "BEACH") return true;
  if (activity.category !== "ATTRACTION" && activity.category !== "ACTIVITY") return false;
  const haystack = ` ${normalize(`${activity.title ?? ""} ${activity.address ?? ""}`)} `;
  return OUTDOOR_KEYWORDS.some((keyword) => haystack.includes(` ${keyword} `));
}

export interface WeatherViolation {
  dayNumber: number;
  date: string;
  titles: string[];
}

/** Outdoor activities planned on days the forecast marks as poor. */
export function findOutdoorOnPoorDays(
  proposalDays: Array<{
    dayNumber: number;
    activities: Array<{ category?: string; title?: string; address?: string }>;
  }>,
  weather: PlanningWeather,
): WeatherViolation[] {
  const byDay = new Map<number, ClassifiedDay>();
  for (const d of weather.days) byDay.set(dayNumberOf(d.date, weather.startDate), d);

  const violations: WeatherViolation[] = [];
  for (const day of proposalDays) {
    const forecast = byDay.get(day.dayNumber);
    if (!forecast || forecast.suitability !== "POOR") continue;
    const titles = day.activities.filter(isOutdoorActivity).map((a) => a.title ?? "");
    if (titles.length > 0) violations.push({ dayNumber: day.dayNumber, date: forecast.date, titles });
  }
  return violations;
}
