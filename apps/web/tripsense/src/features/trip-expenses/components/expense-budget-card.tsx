"use client";

import { AlertTriangle, Wallet } from "lucide-react";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import type { BudgetSummary } from "../types";
import { formatMoneyMinor } from "../utils/vnd-words";

export function ExpenseBudgetCard({ budget, currencyScale, projected = false }: {
  budget: BudgetSummary; currencyScale: number; projected?: boolean;
}) {
  const { t, locale } = useTranslation();
  const money = (value: number) => formatMoneyMinor(value, budget.currency, currencyScale, locale);
  const warning = ["NEAR_LIMIT", "AT_LIMIT", "OVER_BUDGET"].includes(budget.status);
  const basisPoints = BigInt(budget.usedBasisPoints ?? "0");
  const hundred = BigInt(100), maximum = BigInt(10_000);
  const percent = `${basisPoints / hundred}${basisPoints % hundred ? `${locale === "vi" ? "," : "."}${(basisPoints % hundred).toString().padStart(2, "0")}` : ""}%`;
  const progress = Number(basisPoints > maximum ? maximum : basisPoints) / 100;
  return (
    <section className={cn("rounded-2xl border bg-card p-4 shadow-2xs", warning ? "border-destructive/35" : "border-border")}
      aria-label={t(projected ? "trip.expenses.budget.projected" : "trip.expenses.budget.title")}>
      <div className="flex items-center justify-between gap-3">
        <h3 className="flex items-center gap-2 text-sm font-semibold"><Wallet className="size-4 text-primary" />
          {t(projected ? "trip.expenses.budget.projected" : "trip.expenses.budget.title")}
        </h3>
        {budget.budgetMinor !== null && <span className="text-xs font-semibold tabular-nums">{percent}</span>}
      </div>
      {budget.status === "UNSET" || budget.status === "CURRENCY_MISMATCH" ? (
        <p className="mt-2 text-sm text-muted-foreground">{t(budget.status === "UNSET" ? "trip.expenses.budget.unset" : "trip.expenses.budget.currencyMismatch")}</p>
      ) : (
        <>
          <div className="mt-3 grid grid-cols-3 gap-2 text-xs">
            <div><p className="text-muted-foreground">{t("trip.expenses.budget.limit")}</p><p className="mt-1 font-semibold tabular-nums">{money(budget.budgetMinor ?? 0)}</p></div>
            <div><p className="text-muted-foreground">{t("trip.expenses.totalGroupSpent")}</p><p className="mt-1 font-semibold tabular-nums">{money(budget.spentMinor)}</p></div>
            <div><p className="text-muted-foreground">{t((budget.overrunMinor ?? 0) > 0 ? "trip.expenses.budget.overrun" : "trip.expenses.budget.remaining")}</p>
              <p className={cn("mt-1 font-semibold tabular-nums", (budget.overrunMinor ?? 0) > 0 && "text-destructive")}>{money((budget.overrunMinor ?? 0) > 0 ? budget.overrunMinor! : budget.remainingMinor ?? 0)}</p></div>
          </div>
          <div className="mt-3 h-2 overflow-hidden rounded-full bg-muted" role="progressbar" aria-valuenow={progress} aria-valuemin={0} aria-valuemax={100} aria-label={t("trip.expenses.budget.title")}>
            <div className={cn("h-full rounded-full transition-all", warning ? "bg-destructive" : "bg-primary")} style={{ width: `${progress}%` }} />
          </div>
          <p className={cn("mt-2 flex items-start gap-1.5 text-xs", warning ? "text-destructive" : "text-muted-foreground")} aria-live="polite">
            {warning && <AlertTriangle className="mt-0.5 size-3 shrink-0" />}
            {t(`trip.expenses.budget.status.${budget.status}`, { amount: money(budget.overrunMinor ?? 0) })}
          </p>
        </>
      )}
    </section>
  );
}
