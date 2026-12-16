"use client";

import { useTranslation } from "@/i18n";
import type { ExpenseParticipantDto, HouseholdBalanceDto } from "../types";
import { formatMoneyMinor } from "../utils/vnd-words";

export function ExpenseSplitSummary({ households, participants, currency, currencyScale, resolveName }: {
  households: HouseholdBalanceDto[];
  participants: ExpenseParticipantDto[];
  currency: string;
  currencyScale: number;
  resolveName: (participant: ExpenseParticipantDto | undefined) => string;
}) {
  const { t, locale } = useTranslation();
  const peopleCount = new Set(households.flatMap(h => h.memberParticipantIds)).size;
  const fmt = (amount: number) => formatMoneyMinor(amount, currency, currencyScale, locale);
  return <section className="space-y-3" aria-label={t("trip.expenses.lifecycle.splitSummary")}>
    <h4 className="text-sm font-semibold">{t("trip.expenses.lifecycle.splitSummary")}</h4>
    {peopleCount === 1 && <p role="note" className="rounded-xl border border-border bg-muted/40 p-3 text-sm text-muted-foreground">{t("trip.expenses.lifecycle.singleParticipant")}</p>}
    {peopleCount > households.length && <p className="text-xs text-muted-foreground">{t("trip.expenses.lifecycle.groupedShares")}</p>}
    {peopleCount > 1 && households.length === 1 && <p className="text-sm text-muted-foreground">{t("trip.expenses.lifecycle.singleHousehold")}</p>}
    <div className="space-y-2">
      {households.map(household => <article key={household.representativeParticipantId} className="rounded-xl border border-border bg-card p-3">
        <p className="text-sm font-semibold">{resolveName(participants.find(p => p.id === household.representativeParticipantId))}</p>
        {household.memberParticipantIds.length > 1 && <p className="mt-1 text-xs text-muted-foreground">{household.memberParticipantIds.filter(id => id !== household.representativeParticipantId).map(id => resolveName(participants.find(p => p.id === id))).join(", ")}</p>}
        <dl className="mt-2 grid grid-cols-2 gap-2 text-sm">
          <div><dt className="text-xs text-muted-foreground">{t("trip.expenses.statement.totalPaid")}</dt><dd className="font-medium tabular-nums">{fmt(household.paidMinor)}</dd></div>
          <div><dt className="text-xs text-muted-foreground">{t("trip.expenses.statement.totalOwed")}</dt><dd className="font-medium tabular-nums">{fmt(household.owedMinor)}</dd></div>
          <div className="col-span-2 flex flex-wrap justify-between gap-2 border-t border-border pt-2">
            <dt>{t(household.netRoundedMinor < 0 ? "trip.expenses.lifecycle.amountToPay" : household.netRoundedMinor > 0 ? "trip.expenses.lifecycle.amountToReceive" : "trip.expenses.lifecycle.amountBalanced")}</dt>
            <dd className="font-semibold tabular-nums">{fmt(Math.abs(household.netRoundedMinor))}</dd>
          </div>
        </dl>
      </article>)}
    </div>
  </section>;
}
