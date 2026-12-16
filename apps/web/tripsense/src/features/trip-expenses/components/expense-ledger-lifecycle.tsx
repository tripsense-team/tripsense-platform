"use client";

import * as React from "react";
import { useInfiniteQuery, useQuery, useQueryClient } from "@tanstack/react-query";
import { CheckCheck, FileText, LockKeyhole, LockKeyholeOpen } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Textarea } from "@/components/ui/textarea";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { useTranslation } from "@/i18n";
import { tripExpensesApi } from "../services/trip-expenses-api";
import type { ExpenseLedgerOverviewDto, ExpenseParticipantDto, SettlementPlanDto } from "../types";
import { formatMoneyMinor } from "../utils/vnd-words";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";
import { ExpenseBudgetCard } from "./expense-budget-card";
import { ExpenseSplitSummary } from "./expense-split-summary";

export function ExpenseLedgerLifecycle({ tripId, overview, archived, resolveName, onFinalized }: {
  tripId: string; overview: ExpenseLedgerOverviewDto; archived: boolean;
  resolveName: (participant: ExpenseParticipantDto | undefined) => string; onFinalized: () => void;
}) {
  const { t, locale } = useTranslation();
  const client = useQueryClient();
  const [mode, setMode] = React.useState<"finalize" | "reopen" | null>(null);
  const [reportOpen, setReportOpen] = React.useState(false);
  const [selectedId, setSelectedId] = React.useState<string | null>(null);
  const [reason, setReason] = React.useState("");
  const [busy, setBusy] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const request = React.useRef<{ revision: number; id: string } | null>(null);
  const state = overview.ledgerState ?? "OPEN";
  const pending = overview.settlements.some(s => s.status === "PENDING_CONFIRMATION");
  const history = useInfiniteQuery({
    queryKey: ["expense-finalizations", tripId], enabled: reportOpen,
    queryFn: ({ pageParam }) => tripExpensesApi.finalizations(tripId, pageParam),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: page => page.nextCursor ?? undefined,
  });
  const versions = history.data?.pages.flatMap(p => p.items) ?? [];
  const reportId = selectedId ?? overview.currentFinalization?.id ?? versions[0]?.id;
  const report = useQuery({
    queryKey: ["expense-finalization", tripId, reportId], enabled: reportOpen && Boolean(reportId),
    queryFn: () => tripExpensesApi.finalization(tripId, reportId!),
  });
  const fmt = (value: number) => formatMoneyMinor(value, overview.currency, overview.currencyScale, locale);
  const date = (value: string) => new Intl.DateTimeFormat(locale === "vi" ? "vi-VN" : "en-US", {dateStyle:"short",timeStyle:"short"}).format(new Date(value));
  const transfers = (plan: SettlementPlanDto, currency = overview.currency, scale = overview.currencyScale) => <div className="space-y-2">
    {plan.transfers.length === 0 ? <p className="text-sm text-muted-foreground">{t("trip.expenses.lifecycle.noTransfers")}</p>
      : plan.transfers.map((tr, index) => <div key={index} className="flex justify-between gap-3 rounded-xl bg-muted/40 p-3 text-sm">
        <span>{resolveName(overview.participants.find(p => p.id === tr.fromParticipantId))} → {resolveName(overview.participants.find(p => p.id === tr.toParticipantId))}</span>
        <strong className="shrink-0 tabular-nums">{formatMoneyMinor(tr.amountMinor, currency, scale, locale)}</strong>
      </div>)}
  </div>;
  const perform = async () => {
    if (busy) return;
    setBusy(true); setError(null);
    try {
      if (mode === "finalize") {
        if (request.current?.revision !== overview.revision) request.current = { revision: overview.revision, id: crypto.randomUUID() };
        const result = await tripExpensesApi.finalize(tripId, overview.revision, request.current.id);
        setSelectedId(result.id); setReportOpen(true); request.current = null; onFinalized();
      } else if (mode === "reopen") {
        await tripExpensesApi.reopen(tripId, overview.revision, reason.trim());
        setReason("");
      }
      setMode(null);
      await client.invalidateQueries({queryKey:["trip-expenses",tripId]});
      await client.invalidateQueries({queryKey:["expense-finalizations",tripId]});
      await client.invalidateQueries({queryKey:["expense-finalization",tripId]});
    } catch (err) {
      setError(resolveExpenseErrorMessage(err, t, {locale}));
      // A version conflict must refresh the preview while keeping the user's reason and dialog open.
      void client.invalidateQueries({queryKey:["trip-expenses",tripId]});
    } finally {setBusy(false);}
  };
  return <>
    <section className="rounded-2xl border border-border bg-muted/25 p-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><h3 className="flex items-center gap-2 text-sm font-semibold">
          {state === "SETTLED" ? <CheckCheck className="size-4 text-primary" /> : state === "FINALIZED" ? <LockKeyhole className="size-4" /> : <LockKeyholeOpen className="size-4 text-muted-foreground" />}
          {t(`trip.expenses.lifecycle.state.${state}`)}</h3>
          <p className="mt-1 max-w-lg text-xs text-muted-foreground">{t(state === "OPEN" ? "trip.expenses.lifecycle.openHint" : "trip.expenses.lifecycle.closedHint")}</p>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button type="button" variant="ghost" size="sm" className="rounded-full" onClick={() => {setSelectedId(null);setReportOpen(true);}}><FileText className="mr-1.5 size-3.5" />{t("trip.expenses.lifecycle.history")}</Button>
          {overview.me.isOwner && !archived && <Button type="button" size="sm" variant={state === "OPEN" ? "default" : "outline"} className="rounded-full" onClick={() => {setError(null);setMode(state === "OPEN" ? "finalize" : "reopen");}}>
            {t(state === "OPEN" ? "trip.expenses.lifecycle.finalize" : "trip.expenses.lifecycle.reopen")}
          </Button>}
        </div>
      </div>
      {state !== "OPEN" && <div className="mt-4 border-t border-border pt-4">
        <ExpenseSplitSummary households={overview.households} participants={overview.participants} currency={overview.currency} currencyScale={overview.currencyScale} resolveName={resolveName} />
      </div>}
    </section>
    <Dialog open={mode !== null} onOpenChange={open => {if(!open && !busy)setMode(null);}}>
      <DialogContent className="max-h-[85vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader><DialogTitle>{t(mode === "reopen" ? "trip.expenses.lifecycle.reopen" : "trip.expenses.lifecycle.finalize")}</DialogTitle>
          <DialogDescription>{t(mode === "reopen" ? "trip.expenses.lifecycle.reopenHint" : "trip.expenses.lifecycle.confirmHint")}</DialogDescription></DialogHeader>
        {mode === "finalize" ? <div className="space-y-4">
          {overview.budget && <ExpenseBudgetCard budget={overview.budget} currencyScale={overview.currencyScale} />}
          <p className="text-sm">{t("trip.expenses.totalGroupSpent")}: <strong>{fmt(overview.totalGroupSpentMinor)}</strong></p>
          <ExpenseSplitSummary households={overview.households} participants={overview.participants} currency={overview.currency} currencyScale={overview.currencyScale} resolveName={resolveName} />
          {transfers(overview.plan)}
          <p className="text-xs text-muted-foreground">{t("trip.expenses.lifecycle.rounding", { amount: fmt(overview.transferRoundingMinor) })}</p>
          {pending && <p role="alert" className="text-sm text-destructive">{t("trip.expenses.lifecycle.pending")}</p>}
        </div> : <Textarea value={reason} onChange={e => setReason(e.target.value)} maxLength={300} rows={3} disabled={busy} aria-label={t("trip.expenses.lifecycle.reason")} placeholder={t("trip.expenses.lifecycle.reason")} />}
        {error && <p role="alert" className="text-sm text-destructive">{error}</p>}
        <DialogFooter><Button type="button" variant="outline" disabled={busy} onClick={() => setMode(null)}>{t("common.cancel")}</Button>
          <Button type="button" disabled={busy || (mode === "finalize" ? pending : !reason.trim())} onClick={() => void perform()}>{t(busy ? "common.loading" : "common.confirm")}</Button></DialogFooter>
      </DialogContent>
    </Dialog>
    <Dialog open={reportOpen} onOpenChange={setReportOpen}>
      <DialogContent className="max-h-[85vh] overflow-y-auto sm:max-w-xl">
        <DialogHeader><DialogTitle>{t("trip.expenses.lifecycle.history")}</DialogTitle><DialogDescription>{t("trip.expenses.lifecycle.reportHint")}</DialogDescription></DialogHeader>
        {history.isLoading && <p role="status">{t("common.loading")}</p>}
        {(history.error || report.error) && <div role="alert"><p className="text-sm text-destructive">{resolveExpenseErrorMessage(history.error || report.error,t,{locale})}</p><Button variant="ghost" onClick={() => {void history.refetch();void report.refetch();}}>{t("common.retry")}</Button></div>}
        {versions.length === 0 && !history.isLoading && <p className="text-sm text-muted-foreground">{t("trip.expenses.lifecycle.noReports")}</p>}
        {versions.length > 0 && <select value={reportId ?? ""} onChange={e => setSelectedId(e.target.value)} className="h-10 w-full rounded-xl border border-input bg-background px-3 text-sm" aria-label={t("trip.expenses.lifecycle.version")}>
          {versions.map(v => <option key={v.id} value={v.id}>{date(v.createdAt)} · {t(v.isCurrent ? "trip.expenses.lifecycle.current" : "trip.expenses.lifecycle.superseded")}</option>)}
        </select>}
        {history.hasNextPage && <Button type="button" variant="ghost" disabled={history.isFetchingNextPage} onClick={() => void history.fetchNextPage()}>{t("trip.expenses.comments.more")}</Button>}
        {report.isLoading && <p role="status">{t("common.loading")}</p>}
        {report.data && <div className="space-y-4">
          <p className="text-xs font-medium text-muted-foreground">{t(report.data.isCurrent ? "trip.expenses.lifecycle.current" : "trip.expenses.lifecycle.superseded")} · {date(report.data.createdAt)}</p>
          <ExpenseBudgetCard budget={report.data.budget} currencyScale={report.data.currencyScale} />
          <ExpenseSplitSummary households={report.data.households} participants={overview.participants} currency={report.data.currency} currencyScale={report.data.currencyScale} resolveName={resolveName} />
          <h4 className="text-sm font-semibold">{t("trip.expenses.lifecycle.originalPlan")}</h4>
          {transfers(report.data.plan, report.data.currency, report.data.currencyScale)}
          <p className="text-xs text-muted-foreground">{t("trip.expenses.lifecycle.livePlanHint")}</p>
        </div>}
      </DialogContent>
    </Dialog>
  </>;
}
