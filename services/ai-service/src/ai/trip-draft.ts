/**
 * The itinerary draft of a chat that saves only when the user says so. Pure rules: how a saved
 * trip becomes a draft, and how a list of changes turns one draft into the next.
 */
import crypto from "node:crypto";

export interface DraftActivity {
  itemKey: string;
  title: string;
  category?: string;
  timeSlot?: string;
  description?: string;
  placeId?: string;
  address?: string;
  estimatedCost?: string;
  /** The trip's own item type, kept so flights, transfers and notes survive a save. */
  itemType?: string;
  [extra: string]: unknown;
}

export interface DraftDay {
  dayNumber: number;
  theme?: string;
  activities: DraftActivity[];
}

export interface TripDraftItinerary {
  title: string;
  destination: string;
  durationDays: number;
  summary?: string;
  estimatedBudget?: string;
  days: DraftDay[];
  /** Days that differ from the saved trip; absent while nothing has been saved yet. */
  changedDays?: number[];
  /** Trip revision the changes were made against. */
  baseTripRevision?: number;
  [extra: string]: unknown;
}

export type DraftChange =
  | { op: "add"; dayNumber: number; activity: Omit<DraftActivity, "itemKey"> }
  | { op: "replace"; itemKey: string; activity: Omit<DraftActivity, "itemKey"> }
  | { op: "remove"; itemKey: string }
  | {
      op: "update";
      itemKey: string;
      timeSlot?: string;
      title?: string;
      description?: string;
      targetDayNumber?: number;
    }
  | { op: "clearDay"; dayNumber: number }
  | { op: "swapDays"; firstDayNumber: number; secondDayNumber: number };

export class DraftChangeError extends Error {
  constructor(public readonly code: "UNKNOWN_ITEM" | "UNKNOWN_DAY") {
    super(code);
  }
}

const CATEGORY_BY_TYPE: Record<string, string> = {
  MEAL: "FOOD",
  HOTEL: "STAY",
  PLACE: "ATTRACTION",
};

const clock = (time: unknown) => (typeof time === "string" ? time.slice(0, 5) : undefined);

/** Turns the saved itinerary into a draft, borrowing what only the earlier proposal knows. */
export function draftFromTrip(input: {
  trip: { name?: string; destinationName?: string };
  itinerary: { revision?: number; days?: any[] };
  previous?: TripDraftItinerary;
}): TripDraftItinerary {
  const known = new Map<string, DraftActivity>();
  for (const day of input.previous?.days ?? []) {
    for (const activity of day.activities ?? []) {
      if (activity.placeId) known.set(activity.placeId, activity);
      known.set(activity.title, activity);
    }
  }
  const themes = new Map((input.previous?.days ?? []).map((d) => [d.dayNumber, d.theme]));

  const days: DraftDay[] = (input.itinerary.days ?? []).map((day) => ({
    dayNumber: day.dayNumber,
    theme: themes.get(day.dayNumber) ?? "",
    activities: (day.items ?? []).map((item: any): DraftActivity => {
      const before = known.get(item.placeRef) ?? known.get(item.title);
      const start = clock(item.startTime);
      const end = clock(item.endTime);
      return {
        itemKey: item.id,
        title: item.title,
        category: before?.category ?? CATEGORY_BY_TYPE[item.type] ?? "ACTIVITY",
        timeSlot: start ? (end ? `${start} - ${end}` : start) : undefined,
        description: item.notes ?? undefined,
        placeId: item.placeRef ?? undefined,
        address: before?.address,
        estimatedCost: before?.estimatedCost,
        itemType: item.type,
      };
    }),
  }));

  return {
    title: input.previous?.title ?? input.trip.name ?? "",
    destination: input.previous?.destination ?? input.trip.destinationName ?? "",
    summary: input.previous?.summary,
    estimatedBudget: input.previous?.estimatedBudget,
    durationDays: days.length,
    days,
    changedDays: [],
    baseTripRevision: input.itinerary.revision,
  };
}

const startOf = (activity: DraftActivity) => {
  const match = activity.timeSlot?.match(/(\d{1,2}):(\d{2})/);
  return match ? Number(match[1]) * 60 + Number(match[2]) : Number.MAX_SAFE_INTEGER;
};

/**
 * Applies the changes in order to a copy of the draft. Anything not named stays as it was.
 * Throws {@link DraftChangeError} for an item or day that is not in the draft.
 */
export function applyDraftChanges(
  draft: TripDraftItinerary,
  changes: DraftChange[],
  newKey: () => string = () => crypto.randomUUID(),
): TripDraftItinerary {
  const days: DraftDay[] = draft.days.map((d) => ({ ...d, activities: [...d.activities] }));
  const touched = new Set<number>();
  const retimed = new Set<number>();

  const dayNumbered = (dayNumber: number) => {
    const day = days.find((d) => d.dayNumber === dayNumber);
    if (!day) throw new DraftChangeError("UNKNOWN_DAY");
    touched.add(dayNumber);
    return day;
  };
  const locate = (itemKey: string) => {
    for (const day of days) {
      const index = day.activities.findIndex((a) => a.itemKey === itemKey);
      if (index >= 0) {
        touched.add(day.dayNumber);
        return { day, index };
      }
    }
    throw new DraftChangeError("UNKNOWN_ITEM");
  };

  for (const change of changes) {
    switch (change.op) {
      case "add": {
        const day = dayNumbered(change.dayNumber);
        day.activities.push({ ...change.activity, itemKey: newKey() } as DraftActivity);
        retimed.add(day.dayNumber);
        break;
      }
      case "replace": {
        const { day, index } = locate(change.itemKey);
        const old = day.activities[index];
        // The new place takes over the old one's time unless it brings its own.
        day.activities[index] = {
          ...change.activity,
          timeSlot: change.activity.timeSlot ?? old.timeSlot,
          itemKey: newKey(),
        } as DraftActivity;
        break;
      }
      case "remove": {
        const { day, index } = locate(change.itemKey);
        day.activities.splice(index, 1);
        break;
      }
      case "update": {
        const { day, index } = locate(change.itemKey);
        const next = {
          ...day.activities[index],
          ...(change.title !== undefined ? { title: change.title } : {}),
          ...(change.timeSlot !== undefined ? { timeSlot: change.timeSlot } : {}),
          ...(change.description !== undefined ? { description: change.description } : {}),
        };
        const target =
          change.targetDayNumber === undefined ? day : dayNumbered(change.targetDayNumber);
        if (target === day) {
          day.activities[index] = next;
        } else {
          day.activities.splice(index, 1);
          target.activities.push(next);
        }
        if (change.timeSlot !== undefined || target !== day) retimed.add(target.dayNumber);
        break;
      }
      case "clearDay": {
        dayNumbered(change.dayNumber).activities = [];
        break;
      }
      case "swapDays": {
        const first = dayNumbered(change.firstDayNumber);
        const second = dayNumbered(change.secondDayNumber);
        [first.activities, second.activities] = [second.activities, first.activities];
        [first.theme, second.theme] = [second.theme, first.theme];
        break;
      }
    }
  }

  for (const day of days) {
    if (retimed.has(day.dayNumber)) day.activities.sort((a, b) => startOf(a) - startOf(b));
  }

  return {
    ...draft,
    days,
    ...(draft.changedDays
      ? { changedDays: [...new Set([...draft.changedDays, ...touched])].sort((a, b) => a - b) }
      : {}),
  };
}
