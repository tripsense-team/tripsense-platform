/** Tools of a chat that saves only when the user says so: read the draft, revise the draft. */
import { tool } from "ai";
import { z } from "zod";
import crypto from "node:crypto";
import { and, desc, eq } from "drizzle-orm";
import { db } from "../../db/index.js";
import { proposals } from "../../db/schema.js";
import { config } from "../../config.js";
import { resolveCanonicalActivityPlaces } from "../place-grounding.js";
import {
  applyDraftChanges,
  DraftChangeError,
  draftFromTrip,
  type DraftChange,
  type TripDraftItinerary,
} from "../trip-draft.js";
import type { PlanningRuntimeState } from "./update-trip-planning-brief.js";

const activity = z.object({
  title: z.string().trim().min(1).max(200),
  category: z.enum(["ATTRACTION", "FOOD", "CAFE", "STAY", "BEACH", "ACTIVITY"]),
  timeSlot: z.string().max(80).optional().describe("Ví dụ '09:00 - 10:30'"),
  description: z.string().max(5000).optional(),
  placeId: z.string().optional().describe("ID canonical từ searchPlaces"),
  estimatedCost: z.string().max(120).optional(),
});

const dayNumber = z.number().int().min(1).max(365);
const itemKey = z.string().uuid().describe("itemKey lấy từ getTripDraft");

export const reviseTripDraftSchema = z.object({
  changes: z
    .array(
      z.discriminatedUnion("op", [
        z.object({ op: z.literal("add"), dayNumber, activity }),
        z.object({ op: z.literal("replace"), itemKey, activity }),
        z.object({ op: z.literal("remove"), itemKey }),
        z.object({
          op: z.literal("update"),
          itemKey,
          timeSlot: z.string().max(80).optional(),
          title: z.string().trim().min(1).max(200).optional(),
          description: z.string().max(5000).optional(),
          targetDayNumber: dayNumber.optional(),
        }),
        z.object({ op: z.literal("clearDay"), dayNumber }),
        z.object({ op: z.literal("swapDays"), firstDayNumber: dayNumber, secondDayNumber: dayNumber }),
      ]),
    )
    .min(1)
    .max(60),
});

interface DraftContext {
  chatId: string;
  userId: string;
  authorization?: string;
  runtime: PlanningRuntimeState;
}

async function tripData(path: string, authorization: string): Promise<any> {
  const response = await fetch(`${config.tripServiceUrl}${path}`, {
    headers: { Authorization: authorization },
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok) throw new Error("TRIP_UNAVAILABLE");
  return ((await response.json()) as { data?: unknown }).data;
}

/**
 * The newest unsaved proposal of the chat; once saved, the trip as it is now (so edits made by
 * hand are not lost).
 */
async function currentDraft(context: DraftContext): Promise<TripDraftItinerary | null> {
  const [latest] = await db
    .select()
    .from(proposals)
    .where(and(eq(proposals.chatId, context.chatId), eq(proposals.userId, context.userId)))
    .orderBy(desc(proposals.createdAt))
    .limit(1);
  const previous = latest?.itineraryJson as TripDraftItinerary | undefined;
  if (latest?.status === "PENDING" && previous) return previous;

  const tripId = context.runtime.tripId;
  if (tripId && context.authorization) {
    const [trip, itinerary] = await Promise.all([
      tripData(`/api/trips/${tripId}`, context.authorization),
      tripData(`/api/trips/${tripId}/itinerary`, context.authorization),
    ]);
    const draft = draftFromTrip({ trip, itinerary, previous });
    if (draft.days.some((day) => day.activities.length > 0)) return draft;
  }
  return previous ?? null;
}

const NO_DRAFT = { success: false, error: "Chưa có lịch trình nào để sửa." };

export function getTripDraftTools(context: DraftContext) {
  const getTripDraft = tool({
    description:
      "Đọc lịch trình đang soạn trong cuộc trò chuyện (kèm itemKey). Gọi trước reviseTripDraft.",
    inputSchema: z.object({}),
    execute: async () => {
      try {
        const draft = await currentDraft(context);
        if (!draft) return NO_DRAFT;
        return {
          success: true,
          days: draft.days.map((day) => ({
            dayNumber: day.dayNumber,
            activities: day.activities.map((a) => ({
              itemKey: a.itemKey,
              title: a.title,
              category: a.category,
              timeSlot: a.timeSlot,
              placeId: a.placeId,
            })),
          })),
        };
      } catch (err) {
        console.error("Failed to read trip draft:", err);
        return { success: false, error: "Không đọc được lịch trình lúc này." };
      }
    },
  });

  const reviseTripDraft = tool({
    description:
      "Sửa lịch trình đang soạn: thêm, thay, xóa, đổi giờ, chuyển ngày, xóa trắng hoặc hoán đổi ngày. KHÔNG ghi vào chuyến đi; người dùng tự bấm lưu. Điểm không nhắc tới giữ nguyên.",
    inputSchema: reviseTripDraftSchema,
    execute: async ({ changes }) => {
      try {
        const draft = await currentDraft(context);
        if (!draft) return NO_DRAFT;

        // New places get their real id, name and address, as in createTripProposal.
        const incoming = changes.flatMap((c) =>
          c.op === "add" || c.op === "replace" ? [c.activity] : [],
        );
        const resolved = await resolveCanonicalActivityPlaces({
          items: incoming.map((a) => ({ placeId: a.placeId, title: a.title, category: a.category })),
          destinationHint: context.runtime.destinationHint || draft.destination,
          authorization: context.authorization,
          tripId: context.runtime.tripId,
          store: context.runtime.placeStore,
        });
        let index = 0;
        const grounded = changes.map((change): DraftChange => {
          if (change.op !== "add" && change.op !== "replace") return change;
          const place = resolved.get(index++);
          return {
            ...change,
            activity: {
              ...change.activity,
              placeId: place?.id,
              title: place?.name || change.activity.title,
              address: place?.address || undefined,
              photoUrl: place?.photoUrl || undefined,
              location: place?.location || undefined,
            },
          };
        });

        const revised = applyDraftChanges(draft, grounded);
        const proposalId = crypto.randomUUID();
        const itinerary = { ...revised, id: proposalId, createdAt: new Date().toISOString() };
        const proposalHash = crypto
          .createHash("sha256")
          .update(JSON.stringify(itinerary))
          .digest("hex");
        await db.insert(proposals).values({
          id: proposalId,
          chatId: context.chatId,
          userId: context.userId,
          itineraryJson: itinerary,
          status: "PENDING",
          proposalHash,
        });
        return { success: true, proposalId, proposalHash, status: "PENDING", ...itinerary };
      } catch (err) {
        if (err instanceof DraftChangeError) {
          return { success: false, errorCode: err.code, error: "Hãy gọi lại getTripDraft." };
        }
        console.error("Failed to revise trip draft:", err);
        return { success: false, error: "Không sửa được lịch trình lúc này." };
      }
    },
  });

  return { getTripDraft, reviseTripDraft };
}
