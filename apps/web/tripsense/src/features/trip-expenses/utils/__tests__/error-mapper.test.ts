import { describe, expect, it } from "vitest";
import { ApiError } from "@/services/api-client";
import { resolveExpenseErrorMessage } from "../error-mapper";

function mockT(key: string, params?: Record<string, string | number>): string {
  if (!params) return key;
  return `${key}:${JSON.stringify(params)}`;
}

describe("resolveExpenseErrorMessage", () => {
  it("formats EXPENSE_SPLIT_MISMATCH shortage and excess safely", () => {
    const shortage = new ApiError("Raw split mismatch", 422, {
      code: "EXPENSE_SPLIT_MISMATCH",
      details: { differenceMinor: 50_000 },
    });
    expect(
      resolveExpenseErrorMessage(shortage, mockT, {
        currency: "VND",
        currencyScale: 0,
        locale: "vi",
      }),
    ).toContain("trip.expenses.errors.splitShortage");

    const excess = new ApiError("Raw split mismatch", 422, {
      code: "EXPENSE_SPLIT_MISMATCH",
      details: { differenceMinor: -25_000 },
    });
    expect(
      resolveExpenseErrorMessage(excess, mockT, {
        currency: "VND",
        currencyScale: 0,
        locale: "vi",
      }),
    ).toContain("trip.expenses.errors.splitExcess");
  });

  it("maps known conflict and permission error codes without leaking server internals", () => {
    const conflict = new ApiError("OptimisticLockingFailureException", 409, {
      code: "EXPENSE_VERSION_CONFLICT",
    });
    expect(resolveExpenseErrorMessage(conflict, mockT)).toBe(
      "trip.expenses.errors.versionConflict",
    );

    const locked = new ApiError("SQLSTATE 23505", 409, {
      code: "LEDGER_READ_ONLY",
    });
    expect(resolveExpenseErrorMessage(locked, mockT)).toBe(
      "trip.expenses.errors.readOnly",
    );

    const unsettled = new ApiError("Member owes money", 409, {
      code: "MEMBER_HAS_UNSETTLED_BALANCE",
    });
    expect(resolveExpenseErrorMessage(unsettled, mockT)).toBe(
      "trip.expenses.errors.unsettledBeforeLeave",
    );
  });

  it("sanitizes unexpected raw SQL/JDBC errors to generic fallback", () => {
    const rawLeak = new Error(
      "JDBC exception executing SQL [select * from trip_expenses]",
    );
    const result = resolveExpenseErrorMessage(rawLeak, mockT);
    expect(result).not.toContain("JDBC");
    expect(result).not.toContain("trip_expenses");
  });
});
