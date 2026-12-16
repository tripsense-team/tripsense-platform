import { ApiError } from "@/services/api-client";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { formatMoneyMinor } from "./vnd-words";

type TranslateFn = (key: string, params?: Record<string, string | number>) => string;

interface BackendErrorShape {
  code?: string;
  details?: {
    differenceMinor?: number;
  };
}

/**
 * Maps stable backend error codes to localized, zero-leak user-facing strings.
 * Never surfaces raw server messages or stack traces.
 */
export function resolveExpenseErrorMessage(
  error: unknown,
  t: TranslateFn,
  options?: { currency?: string; currencyScale?: number; locale?: string },
): string {
  if (error instanceof ApiError && error.data && typeof error.data === "object") {
    const payload = error.data as BackendErrorShape;
    const code = payload.code;

    switch (code) {
      case "EXPENSE_REQUEST_TIMEOUT": return t("trip.expenses.errors.requestTimeout");
      case "LEDGER_VERSION_CONFLICT": return t("trip.expenses.errors.ledgerVersion");
      case "LEDGER_ALREADY_FINALIZED": return t("trip.expenses.errors.alreadyFinalized");
      case "LEDGER_PENDING_SETTLEMENTS": return t("trip.expenses.errors.pendingSettlements");
      case "LEDGER_BUDGET_LOCKED": return t("trip.expenses.errors.budgetLocked");
      case "LEDGER_CURRENCY_LOCKED": return t("trip.expenses.errors.currencyLocked");
      case "COMMENT_VERSION_CONFLICT": return t("trip.expenses.errors.commentVersion");
      case "COMMENT_INVALID_INPUT": return t("trip.expenses.errors.commentInvalid");
      case "COMMENT_RATE_LIMITED": return t("trip.expenses.errors.commentRateLimited");
      case "COMMENT_TEMPORARILY_UNAVAILABLE": return t("trip.expenses.errors.commentUnavailable");
      case "EXPENSE_HAS_SHARED_COMMENTS": return t("trip.expenses.errors.sharedComments");
      case "IDEMPOTENCY_KEY_REUSED": return t("trip.expenses.errors.idempotencyReused");
      case "BUDGET_INVALID_PRECISION": return t("trip.expenses.errors.budgetPrecision");
      case "EXPENSE_SPLIT_MISMATCH": {
        const diff = payload.details?.differenceMinor;
        if (typeof diff === "number" && diff !== 0) {
          const formatted = formatMoneyMinor(
            Math.abs(diff),
            options?.currency ?? "VND",
            options?.currencyScale ?? 0,
            options?.locale ?? "vi",
          );
          return diff > 0
            ? t("trip.expenses.errors.splitShortage", { amount: formatted })
            : t("trip.expenses.errors.splitExcess", { amount: formatted });
        }
        return t("trip.expenses.errors.splitMismatch");
      }
      case "EXPENSE_VERSION_CONFLICT":
        return t("trip.expenses.errors.versionConflict");
      case "LEDGER_READ_ONLY":
        return t("trip.expenses.errors.readOnly");
      case "PARTICIPANT_IN_USE":
        return t("trip.expenses.errors.participantInUse");
      case "MEMBER_HAS_UNSETTLED_BALANCE":
        return t("trip.expenses.errors.unsettledBeforeLeave");
      case "EXPENSE_FORBIDDEN":
        return t("trip.expenses.errors.forbidden");
      case "EXPENSE_INVALID_INPUT":
        return t("trip.expenses.errors.invalidInput");
      case "EXPENSE_NOT_FOUND":
      case "PARTICIPANT_NOT_FOUND":
      case "SETTLEMENT_NOT_FOUND":
      case "COMMENT_NOT_FOUND":
      case "FINALIZATION_NOT_FOUND":
        return t("trip.expenses.errors.notFound");
    }
  }

  return getSafeErrorMessage(error, t("trip.expenses.errors.generic"));
}
