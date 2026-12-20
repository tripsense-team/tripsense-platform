import { tool } from "ai";
import { z } from "zod";
import { fetchDailyForecast } from "../weather/forecast.js";

async function geocodeCity(
  city: string
): Promise<{ latitude: number; longitude: number } | null> {
  try {
    const response = await fetch(
      `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(city)}&count=1&language=en&format=json`
    );

    if (!response.ok) {
      return null;
    }

    const data = await response.json();

    if (!data.results || data.results.length === 0) {
      return null;
    }

    const [result] = data.results;
    return {
      latitude: result.latitude,
      longitude: result.longitude,
    };
  } catch {
    return null;
  }
}

export const getWeather = tool({
  description:
    "Get the current weather and forecast at a location. You can provide either coordinates or a city name. " +
    "To check specific travel days (for example 'will it rain on the 21st?'), also pass startDate and endDate (YYYY-MM-DD, within the next 16 days): the result then lists each day's weather, chance of rain, rainfall, temperatures and whether the day suits outdoor plans (GOOD / FAIR / POOR).",
  inputSchema: z.object({
    city: z
      .string()
      .describe("City name (e.g., 'San Francisco', 'New York', 'London', 'Hanoi', 'Da Nang')")
      .optional(),
    latitude: z.number().optional(),
    longitude: z.number().optional(),
    startDate: z.string().optional().describe("First travel day, YYYY-MM-DD"),
    endDate: z.string().optional().describe("Last travel day, YYYY-MM-DD"),
  }),
  execute: async (input) => {
    let latitude: number;
    let longitude: number;

    if (input.city) {
      const coords = await geocodeCity(input.city);
      if (!coords) {
        return {
          error: `Could not find coordinates for "${input.city}". Please check the city name.`,
        };
      }
      ({ latitude, longitude } = coords);
    } else if (input.latitude !== undefined && input.longitude !== undefined) {
      const { latitude: inputLatitude, longitude: inputLongitude } = input;
      latitude = inputLatitude;
      longitude = inputLongitude;
    } else {
      return {
        error:
          "Please provide either a city name or both latitude and longitude coordinates.",
      };
    }

    if (input.startDate && input.endDate) {
      const forecast = await fetchDailyForecast({
        latitude,
        longitude,
        startDate: input.startDate,
        endDate: input.endDate,
      });
      if (!forecast.ok) {
        return {
          error:
            forecast.reason === "OUT_OF_RANGE"
              ? "Forecast is only available for the next 16 days; these dates are outside that range."
              : "Could not get the forecast right now.",
          reason: forecast.reason,
        };
      }
      return {
        cityName: input.city,
        days: forecast.days.map((d) => ({
          date: d.date,
          weatherCode: d.weatherCode,
          chanceOfRainPercent: d.precipProbMax,
          rainMm: d.precipSum,
          tempMaxC: d.tempMax,
          tempMinC: d.tempMin,
          outdoorSuitability: d.suitability,
          veryHot: d.hot,
        })),
      };
    }

    const response = await fetch(
      `https://api.open-meteo.com/v1/forecast?latitude=${latitude}&longitude=${longitude}&current=temperature_2m&hourly=temperature_2m&daily=sunrise,sunset,weather_code,precipitation_probability_max,precipitation_sum&timezone=auto`
    );

    const weatherData = await response.json();

    if ("city" in input) {
      weatherData.cityName = input.city;
    }

    return weatherData;
  },
});
