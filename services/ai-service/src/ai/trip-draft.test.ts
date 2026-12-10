import assert from "node:assert/strict";
import { describe, it } from "node:test";
import { applyDraftChanges, DraftChangeError, draftFromTrip } from "./trip-draft.js";

const saved = () =>
  draftFromTrip({
    trip: { name: "Trip to Da Nang", destinationName: "Da Nang" },
    itinerary: {
      revision: 7,
      days: [
        {
          dayNumber: 1,
          items: [
            { id: "a", title: "Mi Quang Ba Mua", type: "MEAL", startTime: "09:00:00", endTime: "10:15:00" },
            { id: "b", title: "My Khe", type: "PLACE", startTime: "15:30:00", endTime: null },
          ],
        },
        { dayNumber: 2, items: [{ id: "c", title: "Flight home", type: "FLIGHT" }] },
      ],
    },
  });

let next = 0;
const key = () => `new-${++next}`;

describe("trip draft", () => {
  it("copies the saved trip with nothing marked as changed", () => {
    const draft = saved();
    assert.deepEqual(draft.changedDays, []);
    assert.equal(draft.baseTripRevision, 7);
    assert.equal(draft.days[0].activities[0].timeSlot, "09:00 - 10:15");
    assert.equal(draft.days[0].activities[0].category, "FOOD");
    assert.equal(draft.days[1].activities[0].itemType, "FLIGHT");
  });

  it("replaces one stop, keeps its time and leaves the rest alone", () => {
    const before = saved();
    const after = applyDraftChanges(
      before,
      [{ op: "replace", itemKey: "a", activity: { title: "Mi Quang Ba Bich", category: "FOOD" } }],
      key,
    );
    assert.equal(after.days[0].activities[0].title, "Mi Quang Ba Bich");
    assert.equal(after.days[0].activities[0].timeSlot, "09:00 - 10:15");
    assert.deepEqual(after.days[0].activities[1], before.days[0].activities[1]);
    assert.deepEqual(after.days[1], before.days[1]);
    assert.deepEqual(after.changedDays, [1]);
    assert.equal(before.days[0].activities[0].title, "Mi Quang Ba Mua");
  });

  it("marks both days when a stop moves, and keeps earlier changes", () => {
    const once = applyDraftChanges(saved(), [{ op: "remove", itemKey: "b" }], key);
    const twice = applyDraftChanges(once, [{ op: "update", itemKey: "a", targetDayNumber: 2 }], key);
    assert.deepEqual(twice.changedDays, [1, 2]);
    assert.equal(twice.days[0].activities.length, 0);
    assert.deepEqual(twice.days[1].activities.map((a) => a.itemKey), ["a", "c"]);
  });

  it("does not start tracking days for a plan that was never saved", () => {
    const { changedDays: _, ...unsaved } = saved();
    const after = applyDraftChanges(unsaved, [{ op: "clearDay", dayNumber: 2 }], key);
    assert.equal(after.changedDays, undefined);
    assert.equal(after.days[1].activities.length, 0);
  });

  it("refuses a stop or day that is not there", () => {
    assert.throws(() => applyDraftChanges(saved(), [{ op: "remove", itemKey: "zz" }], key), DraftChangeError);
    assert.throws(() => applyDraftChanges(saved(), [{ op: "clearDay", dayNumber: 9 }], key), DraftChangeError);
  });
});
