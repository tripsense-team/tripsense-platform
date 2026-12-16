"use client";

import * as React from "react";
import { FileSpreadsheet, HelpCircle } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { ErrorState, LoadingState } from "@/components/shared";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { useHouseholdStatement } from "../hooks/use-trip-expenses";
import type { ExpenseParticipantDto } from "../types";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";
import { formatMoneyMinor } from "../utils/vnd-words";

export interface HouseholdStatementDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  tripId: string;
  participantId: string | null;
  currencyScale: number;
  participantsById: Map<string, ExpenseParticipantDto>;
  resolveParticipantName: (participant: ExpenseParticipantDto | undefined) => string;
}

export function HouseholdStatementDialog({
  open,
  onOpenChange,
  tripId,
  participantId,
  currencyScale,
  participantsById,
  resolveParticipantName,
}: HouseholdStatementDialogProps) {
  const { t, locale } = useTranslation();
  const statementQuery = useHouseholdStatement(
    open ? tripId : null,
    open ? participantId : null,
  );

  const statement = statementQuery.data;
  const currency = statement?.currency ?? "VND";
  const fmt = (minor: number) =>
    formatMoneyMinor(minor, currency, currencyScale, locale);

  const householdTitle = React.useMemo(() => {
    if (!statement) return "";
    return statement.householdMembers
      .map((m) => resolveParticipantName(m))
      .join(" + ");
  }, [statement, resolveParticipantName]);

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-xl max-h-[88vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2">
            <HelpCircle className="h-5 w-5 text-primary" />
            {t("trip.expenses.statement.title")}
          </DialogTitle>
          <DialogDescription>
            {householdTitle
              ? t("trip.expenses.statement.subtitleFor", { name: householdTitle })
              : t("trip.expenses.statement.subtitle")}
          </DialogDescription>
        </DialogHeader>

        {statementQuery.isLoading && <LoadingState />}

        {statementQuery.isError && (
          <ErrorState
            message={resolveExpenseErrorMessage(statementQuery.error, t, {
              currency,
              currencyScale,
              locale,
            })}
            onRetry={() => void statementQuery.refetch()}
          />
        )}

        {statement && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-2.5 rounded-2xl border border-border bg-muted/30 p-3.5 text-sm">
              <div>
                <div className="text-xs text-muted-foreground">
                  {t("trip.expenses.statement.totalPaid")}
                </div>
                <div className="font-semibold text-foreground">
                  {fmt(statement.paidMinor)}
                </div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {t("trip.expenses.statement.totalOwed")}
                </div>
                <div className="font-semibold text-foreground">
                  {fmt(statement.owedMinor)}
                </div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {t("trip.expenses.statement.transfersNet")}
                </div>
                <div className="font-semibold text-foreground">
                  {fmt(
                    statement.sentConfirmedMinor - statement.receivedConfirmedMinor,
                  )}
                </div>
              </div>
              <div>
                <div className="text-xs text-muted-foreground">
                  {t("trip.expenses.statement.finalBalance")}
                </div>
                <div
                  className={cn(
                    "font-bold",
                    statement.netRoundedMinor > 0
                      ? "text-primary"
                      : statement.netRoundedMinor < 0
                        ? "text-destructive"
                        : "text-foreground",
                  )}
                >
                  {statement.netRoundedMinor > 0 ? "+" : ""}
                  {fmt(statement.netRoundedMinor)}
                </div>
              </div>

              {statement.roundingDeltaMinor !== 0 && (
                <div className="col-span-2 border-t border-border pt-2 text-xs text-muted-foreground">
                  {t("trip.expenses.statement.roundingExplain", {
                    exact: fmt(statement.netExactMinor),
                    delta: `${statement.roundingDeltaMinor > 0 ? "+" : ""}${fmt(statement.roundingDeltaMinor)}`,
                  })}
                </div>
              )}
            </div>

            <div className="space-y-2.5">
              <div className="flex items-center gap-1.5 text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                <FileSpreadsheet className="h-3.5 w-3.5" />
                {t("trip.expenses.statement.expensesBreakdown")} (
                {statement.expenses.length})
              </div>

              {statement.expenses.length === 0 ? (
                <p className="text-sm text-muted-foreground py-3">
                  {t("trip.expenses.statement.noExpenses")}
                </p>
              ) : (
                statement.expenses.map((line) => {
                  const payerName = resolveParticipantName(
                    participantsById.get(line.payerParticipantId),
                  );
                  return (
                    <div
                      key={line.expenseId}
                      className="rounded-2xl border border-border bg-card p-3.5 space-y-2"
                    >
                      <div className="flex items-start justify-between gap-2">
                        <div>
                          <div className="font-semibold text-sm text-foreground">
                            {line.title}
                          </div>
                          <div className="text-xs text-muted-foreground">
                            {t("trip.expenses.paidByName", {
                              name: payerName,
                              amount: fmt(line.totalExpenseMinor),
                            })}
                          </div>
                        </div>
                        <Badge
                          variant={
                            line.householdDeltaMinor >= 0 ? "secondary" : "outline"
                          }
                          className="rounded-full text-xs shrink-0"
                        >
                          {line.householdDeltaMinor > 0 ? "+" : ""}
                          {fmt(line.householdDeltaMinor)}
                        </Badge>
                      </div>

                      {line.memberExplanations.length > 0 && (
                        <div className="space-y-1 border-t border-border pt-2 text-xs text-muted-foreground">
                          {line.memberExplanations.map((exp, idx) => (
                            <div
                              key={`${line.expenseId}-${idx}`}
                              className="flex items-center justify-between gap-2"
                            >
                              <span className="truncate">
                                {exp.label}
                                {exp.weight && exp.totalWeight
                                  ? ` (${exp.weight}/${exp.totalWeight} ${t("trip.expenses.sharesUnit")})`
                                  : ""}
                              </span>
                              <span className="font-medium text-foreground shrink-0">
                                {fmt(exp.amountMinor)}
                              </span>
                            </div>
                          ))}
                        </div>
                      )}
                    </div>
                  );
                })
              )}
            </div>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
