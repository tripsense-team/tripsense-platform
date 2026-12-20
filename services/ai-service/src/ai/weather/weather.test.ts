import assert from "node:assert/strict";
import { beforeEach, describe, it } from "node:test";
import { classifyDay, type DailyForecast } from "./classify.js";
import { clampToForecastWindow, clearWeatherCaches, fetchDailyForecast } from "./forecast.js";
import {
  findOutdoorOnPoorDays,
  forecastTargetFromBrief,
  formatWeatherSummary,
  isOutdoorActivity,
  loadPlanningWeather,
  type PlanningWeather,
} from "./itinerary-weather.js";

const day = (over: Partial<DailyForecast> = {}): DailyForecast => ({
  date: "2026-12-21",
  weatherCode: 1,
  precipProbMax: 10,
  precipSum: 0,
  tempMax: 28,
  tempMin: 22,
  ...over,
});

describe("classifyDay", () => {
  it("marks a dry day as good", () => assert.equal(classifyDay(day()).suitability, "GOOD"));

  it("marks heavy rain chance, rainfall or storm codes as poor at their exact thresholds", () => {
    assert.equal(classifyDay(day({ precipProbMax: 60 })).suitability, "POOR");
    assert.equal(classifyDay(day({ precipProbMax: 59 })).suitability, "FAIR");
    assert.equal(classifyDay(day({ precipSum: 10 })).suitability, "POOR");
    assert.equal(classifyDay(day({ precipSum: 9.9 })).suitability, "FAIR");
    for (const code of [61, 65, 67, 80, 82, 95, 99]) {
      assert.equal(classifyDay(day({ weatherCode: code })).suitability, "POOR", `code ${code}`);
    }
  });

  it("marks light rain chances, drizzle and fog as fair", () => {
    assert.equal(classifyDay(day({ precipProbMax: 30 })).suitability, "FAIR");
    assert.equal(classifyDay(day({ precipSum: 2 })).suitability, "FAIR");
    assert.equal(classifyDay(day({ weatherCode: 53 })).suitability, "FAIR");
    assert.equal(classifyDay(day({ weatherCode: 45 })).suitability, "FAIR");
    assert.equal(classifyDay(day({ precipProbMax: 29, precipSum: 1.9 })).suitability, "GOOD");
  });

  it("flags very hot days separately and reports no data as unknown", () => {
    assert.equal(classifyDay(day({ tempMax: 35 })).hot, true);
    assert.equal(classifyDay(day({ tempMax: 34.9 })).hot, false);
    const unknown = classifyDay(day({ weatherCode: null, precipProbMax: null, precipSum: null }));
    assert.equal(unknown.suitability, "UNKNOWN");
  });
});

describe("forecast window", () => {
  const now = new Date("2026-12-20T05:00:00Z");

  it("keeps ranges inside the 16 day horizon and clamps the rest", () => {
    assert.deepEqual(clampToForecastWindow("2026-12-21", "2026-12-22", now), {
      start: "2026-12-21",
      end: "2026-12-22",
    });
    assert.deepEqual(clampToForecastWindow("2026-12-30", "2027-01-20", now), {
      start: "2026-12-30",
      end: "2027-01-04",
    });
  });

  it("returns null for the past, the far future and reversed or malformed dates", () => {
    assert.equal(clampToForecastWindow("2026-12-01", "2026-12-10", now), null);
    assert.equal(clampToForecastWindow("2027-02-01", "2027-02-03", now), null);
    assert.equal(clampToForecastWindow("2026-12-22", "2026-12-21", now), null);
    assert.equal(clampToForecastWindow("21/12/2026", "22/12/2026", now), null);
  });
});

function fakeFetch(calls: string[], daily: Record<string, unknown> | null, geocodeOk = true): typeof fetch {
  return (async (input: RequestInfo | URL) => {
    const url = String(input);
    calls.push(url);
    if (url.includes("geocoding-api")) {
      return new Response(
        JSON.stringify(geocodeOk ? { results: [{ latitude: 16.05, longitude: 108.2 }] } : {}),
        { status: 200 },
      );
    }
    if (daily === null) return new Response("nope", { status: 503 });
    return new Response(JSON.stringify({ daily }), { status: 200 });
  }) as typeof fetch;
}

const rainyDaily = {
  time: ["2026-12-21", "2026-12-22"],
  weather_code: [63, 1],
  precipitation_probability_max: [85, 10],
  precipitation_sum: [14.2, 0],
  temperature_2m_max: [24, 29],
  temperature_2m_min: [21, 22],
};

describe("fetchDailyForecast", () => {
  beforeEach(() => clearWeatherCaches());
  const now = new Date("2026-12-20T05:00:00Z");

  it("returns classified days and serves a repeat request from cache", async () => {
    const calls: string[] = [];
    const fetchImpl = fakeFetch(calls, rainyDaily);
    const request = { destination: "Da Nang", startDate: "2026-12-21", endDate: "2026-12-22", fetchImpl, now };

    const first = await fetchDailyForecast(request);
    assert.ok(first.ok);
    assert.deepEqual(first.days.map((d) => d.suitability), ["POOR", "GOOD"]);
    const callsAfterFirst = calls.length;

    const second = await fetchDailyForecast(request);
    assert.ok(second.ok);
    assert.equal(calls.length, callsAfterFirst, "no new network calls");
  });

  it("fails soft on upstream errors, geocoding misses and unusable ranges", async () => {
    const base = { destination: "Da Nang", startDate: "2026-12-21", endDate: "2026-12-22", now };
    assert.deepEqual(await fetchDailyForecast({ ...base, fetchImpl: fakeFetch([], null) }), {
      ok: false,
      reason: "UPSTREAM_ERROR",
    });
    assert.deepEqual(await fetchDailyForecast({ ...base, destination: "Nowhereville", fetchImpl: fakeFetch([], rainyDaily, false) }), {
      ok: false,
      reason: "GEOCODE_FAILED",
    });
    assert.deepEqual(await fetchDailyForecast({ ...base, startDate: "2027-03-01", endDate: "2027-03-02", fetchImpl: fakeFetch([], rainyDaily) }), {
      ok: false,
      reason: "OUT_OF_RANGE",
    });
    const throwing = (async () => {
      throw new Error("network down");
    }) as typeof fetch;
    assert.equal((await fetchDailyForecast({ ...base, fetchImpl: throwing })).ok, false);
  });
});

describe("forecastTargetFromBrief", () => {
  it("uses only dates the traveler chose", () => {
    const where = { destinationText: "Đà Nẵng" };
    assert.deepEqual(
      forecastTargetFromBrief({ where, when: { type: "dates", startDate: "2026-12-21", endDate: "2026-12-22" } }),
      { destination: "Đà Nẵng", startDate: "2026-12-21", endDate: "2026-12-22" },
    );
    // Placeholder dates written for a trip with only a number of days: never forecast them.
    assert.equal(
      forecastTargetFromBrief({ where, when: { type: "flexible", startDate: "2026-12-27", endDate: "2026-12-29" } }),
      null,
    );
    assert.equal(forecastTargetFromBrief({ where, when: { startDate: "2026-12-21" } }), null);
    assert.equal(forecastTargetFromBrief({ when: { startDate: "2026-12-21", endDate: "2026-12-22" } }), null);
    assert.equal(forecastTargetFromBrief(undefined), null);
  });

  it("does not call the network when there are no chosen dates", async () => {
    const calls: string[] = [];
    const result = await loadPlanningWeather(
      { where: { destinationText: "Đà Nẵng" }, when: { type: "flexible", startDate: "2026-12-27", endDate: "2026-12-29" } },
      { fetchImpl: fakeFetch(calls, rainyDaily) },
    );
    assert.equal(result, null);
    assert.equal(calls.length, 0);
  });
});

const weather: PlanningWeather = {
  startDate: "2026-12-21",
  days: [
    classifyDay(day({ date: "2026-12-21", weatherCode: 63, precipProbMax: 85, precipSum: 14.2, tempMax: 24, tempMin: 21 })),
    classifyDay(day({ date: "2026-12-22", tempMax: 36 })),
  ],
};

describe("weather summary and guard", () => {
  it("summarises each day with its trip day number", () => {
    const summary = formatWeatherSummary(weather);
    assert.match(summary, /Ngày 1 \(2026-12-21\): KHÔNG THUẬN LỢI/);
    assert.match(summary, /Ngày 2 \(2026-12-22\): THUẬN LỢI · NÓNG GẮT/);
  });

  it("recognises outdoor activities and leaves indoor and neutral ones alone", () => {
    assert.equal(isOutdoorActivity({ category: "BEACH", title: "Mỹ Khê" }), true);
    assert.equal(isOutdoorActivity({ category: "ATTRACTION", title: "Bán đảo Sơn Trà" }), true);
    assert.equal(isOutdoorActivity({ category: "ATTRACTION", title: "Chợ đêm Sơn Trà" }), true);
    assert.equal(isOutdoorActivity({ category: "ATTRACTION", title: "Bảo tàng Chăm" }), false);
    assert.equal(isOutdoorActivity({ category: "ATTRACTION", title: "Bảo tàng Hồ Chí Minh" }), false);
    assert.equal(isOutdoorActivity({ category: "ACTIVITY", title: "Check-out khách sạn & gửi hành lý" }), false);
    assert.equal(isOutdoorActivity({ category: "FOOD", title: "Bún chả cá trên bãi biển" }), false);
    assert.equal(isOutdoorActivity({ category: "STAY", title: "Resort Bãi Biển" }), false);
  });

  it("reports outdoor plans on poor days only", () => {
    const violations = findOutdoorOnPoorDays(
      [
        {
          dayNumber: 1,
          activities: [
            { category: "BEACH", title: "Mỹ Khê" },
            { category: "FOOD", title: "Mì Quảng" },
            { category: "ATTRACTION", title: "Bảo tàng Chăm" },
          ],
        },
        { dayNumber: 2, activities: [{ category: "BEACH", title: "Non Nước" }] },
      ],
      weather,
    );
    assert.deepEqual(violations, [{ dayNumber: 1, date: "2026-12-21", titles: ["Mỹ Khê"] }]);
  });

  it("reports nothing for a plan with no forecast for its days", () => {
    const violations = findOutdoorOnPoorDays(
      [{ dayNumber: 5, activities: [{ category: "BEACH", title: "Mỹ Khê" }] }],
      weather,
    );
    assert.deepEqual(violations, []);
  });
});
