"use client";

import * as React from "react";
import {
  ArrowRight,
  Check,
  Edit3,
  Eye,
  HandCoins,
  HelpCircle,
  Lock,
  Plus,
  Receipt,
  Sparkles,
  Trash2,
  Users,
  X,
} from "lucide-react";
import { toast } from "sonner";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Switch } from "@/components/ui/switch";
import {
  ConfirmationDialog,
  EmptyState,
  ErrorState,
  LoadingState,
} from "@/components/shared";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { resolveUserDisplayName } from "@/features/auth/utils/user-display";
import type { TripMember } from "@/features/trip-management/types/collaboration";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { useTripExpenses } from "../hooks/use-trip-expenses";
import type {
  ExpenseDto,
  ExpenseParticipantDto,
  SuggestedTransferDto,
} from "../types";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";
import {
  formatMinorForInput,
  formatMoneyMinor,
  parseMajorInputToMinor,
} from "../utils/vnd-words";
import { CompanionsDialog } from "./companions-dialog";
import { ExpenseEditorDialog } from "./expense-editor-dialog";
import { HouseholdStatementDialog } from "./household-statement-dialog";
import { SeniorExpenseView } from "./senior-expense-view";

import { ExpenseBudgetCard } from "./expense-budget-card";
import { ExpenseCommentThread } from "./expense-comment-thread";
import { ExpenseLedgerLifecycle } from "./expense-ledger-lifecycle";

const EASY_MODE_STORAGE_KEY = "tripsense:expenses-easy-mode";
const EASY_MODE_EVENT = "tripsense:expenses-easy-mode-change";

function subscribeEasyMode(callback: () => void) {
  if (typeof window === "undefined") return () => {};
  const handler = () => callback();
  window.addEventListener("storage", handler);
  window.addEventListener(EASY_MODE_EVENT, handler);
  return () => {
    window.removeEventListener("storage", handler);
    window.removeEventListener(EASY_MODE_EVENT, handler);
  };
}

function getEasyModeSnapshot(): boolean {
  if (typeof window === "undefined") return false;
  return window.localStorage.getItem(EASY_MODE_STORAGE_KEY) === "1";
}

type PanelTab = "expenses" | "balances" | "settle";

export interface TripExpensesPanelProps {
  tripId: string;
  tripTitle?: string;
  archived?: boolean;
  members?: TripMember[];
  className?: string;
}

export function TripExpensesPanel({
  tripId,
  archived = false,
  members = [],
  className,
}: TripExpensesPanelProps) {
  const { t, locale } = useTranslation();
  const currentUser = useAuthStore((s) => s.user);
  const currentUserId = currentUser?.id ?? null;

  const {
    overview,
    expenses,
    hasMoreExpenses,
    loadMoreExpenses,
    isLoadingMoreExpenses,
    loadMoreExpensesError,
    isLoading,
    error,
    refetch,
    createParticipant,
    updateParticipant,
    deleteParticipant,
    createExpense,
    updateExpense,
    deleteExpense,
    createSettlement,
    confirmSettlement,
    rejectSettlement,
    cancelSettlement,
  } = useTripExpenses(tripId);

  const easyMode = React.useSyncExternalStore(
    subscribeEasyMode,
    getEasyModeSnapshot,
    () => false,
  );
  const [activeTab, setActiveTab] = React.useState<PanelTab>("expenses");
  const [editorOpen, setEditorOpen] = React.useState(false);
  const [editingExpense, setEditingExpense] = React.useState<ExpenseDto | null>(
    null,
  );
  const [companionsOpen, setCompanionsOpen] = React.useState(false);
  const [statementParticipantId, setStatementParticipantId] = React.useState<
    string | null
  >(null);
  const [deletingExpense, setDeletingExpense] =
    React.useState<ExpenseDto | null>(null);

  // Quick custom cash-advance / transfer form
  const [customTransferOpen, setCustomTransferOpen] = React.useState(false);
  const [customFromId, setCustomFromId] = React.useState("");
  const [customToId, setCustomToId] = React.useState("");
  const [customAmountText, setCustomAmountText] = React.useState("");
  const [customNote, setCustomNote] = React.useState("");

  const toggleEasyMode = (checked: boolean) => {
    if (typeof window !== "undefined") {
      window.localStorage.setItem(EASY_MODE_STORAGE_KEY, checked ? "1" : "0");
      window.dispatchEvent(new Event(EASY_MODE_EVENT));
    }
  };

  const memberByUserId = React.useMemo(() => {
    const map = new Map<string, TripMember>();
    for (const m of members) {
      map.set(m.userId, m);
    }
    return map;
  }, [members]);

  const resolveParticipantName = React.useCallback(
    (participant: ExpenseParticipantDto | undefined): string => {
      if (!participant) return t("trip.expenses.unknownMember");
      if (participant.displayName && participant.displayName.trim()) {
        return participant.displayName.trim();
      }
      if (participant.userId) {
        if (currentUser && participant.userId === currentUser.id) {
          const myName = resolveUserDisplayName(currentUser);
          return myName || t("trip.expenses.you");
        }
        const member = memberByUserId.get(participant.userId);
        if (member) {
          if (member.displayName && member.displayName.trim()) {
            return member.displayName.trim();
          }
          if (member.email) {
            return member.email.split("@")[0];
          }
        }
      }
      return `${t("trip.expenses.memberFallback")} #${participant.sortOrder}`;
    },
    [currentUser, memberByUserId, t],
  );

  const participantsById = React.useMemo(
    () => new Map((overview?.participants ?? []).map((p) => [p.id, p])),
    [overview?.participants],
  );

  if (isLoading) {
    return (
      <div className={cn("p-4", className)}>
        <LoadingState />
      </div>
    );
  }

  if (error || !overview) {
    return (
      <div className={cn("p-4", className)}>
        <ErrorState
          message={resolveExpenseErrorMessage(error, t, { locale })}
          onRetry={refetch}
        />
      </div>
    );
  }

  const { currency, currencyScale, editable, me } = overview;
  const fmt = (minor: number) =>
    formatMoneyMinor(minor, currency, currencyScale, locale);

  const activeRepresentatives = overview.participants.filter(
    (p) => p.status === "ACTIVE" && p.settleViaParticipantId === null,
  );
  const companionsCount = overview.participants.filter(
    (p) => p.kind === "GUEST" && p.status === "ACTIVE",
  ).length;

  const handleRecordTransfer = async (transfer: SuggestedTransferDto) => {
    try {
      const res = await createSettlement({
        clientRequestId: crypto.randomUUID(),
        fromParticipantId: transfer.fromParticipantId,
        toParticipantId: transfer.toParticipantId,
        amountMinor: transfer.amountMinor,
      });
      toast.success(
        res.status === "CONFIRMED"
          ? t("trip.expenses.settle.confirmedToast")
          : t("trip.expenses.settle.pendingToast"),
      );
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const handleSubmitCustomSettlement = async (e: React.FormEvent) => {
    e.preventDefault();
    const minor = parseMajorInputToMinor(customAmountText, currencyScale);
    if (minor <= 0 || !customFromId || !customToId || customFromId === customToId) {
      return;
    }
    try {
      await createSettlement({
        clientRequestId: crypto.randomUUID(),
        fromParticipantId: customFromId,
        toParticipantId: customToId,
        amountMinor: minor,
        note: customNote.trim() || null,
      });
      setCustomTransferOpen(false);
      setCustomAmountText("");
      setCustomNote("");
      toast.success(t("trip.expenses.senior.cashSavedToast"));
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  return (
    <div className={cn("flex flex-col gap-4", className)}>
      {/* Top Easy-Mode Toggle Bar (always prominent for senior accessibility) */}
      <div className="flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-border bg-muted/40 px-3.5 py-2.5">
        <div className="flex items-center gap-2">
          <Eye className="h-4 w-4 text-primary shrink-0" />
          <span className="text-sm font-semibold text-foreground">
            {t("trip.expenses.easyModeToggle")}
          </span>
        </div>
        <div className="flex items-center gap-2">
          <Button
            type="button"
            variant="ghost"
            size="sm"
            onClick={() => setCompanionsOpen(true)}
            className="h-8 rounded-full text-xs font-semibold"
          >
            <Users className="h-3.5 w-3.5 mr-1.5" />
            {t("trip.expenses.companionsButton")}
            {companionsCount > 0 && (
              <Badge variant="secondary" className="ml-1.5 rounded-full text-xs">
                +{companionsCount}
              </Badge>
            )}
          </Button>
          <Switch
            aria-label={t("trip.expenses.easyModeToggle")}
            checked={easyMode}
            onCheckedChange={toggleEasyMode}
          />
        </div>
      </div>

      {overview.budget && <ExpenseBudgetCard budget={overview.budget} currencyScale={overview.currencyScale} />}
      <ExpenseLedgerLifecycle tripId={tripId} overview={overview} archived={archived}
        resolveName={resolveParticipantName} onFinalized={() => setActiveTab("settle")} />
      <ExpenseCommentThread tripId={tripId} count={overview.generalCommentCount ?? 0} readOnly={archived} />

      {easyMode ? (
        <SeniorExpenseView
          tripId={tripId}
          overview={overview}
          expenses={expenses}
          resolveParticipantName={resolveParticipantName}
          onCreateExpense={(payload) => createExpense(payload)}
          onUndoExpense={deleteExpense}
          onCreateSettlement={createSettlement}
        />
      ) : (
        <>
          {/* Summary Header Card */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div className="rounded-2xl border border-border bg-card p-3.5 shadow-2xs">
              <div className="text-xs text-muted-foreground">
                {t("trip.expenses.totalGroupSpent")}
              </div>
              <div className="mt-1 text-lg font-bold text-foreground">
                {fmt(overview.totalGroupSpentMinor)}
              </div>
              <div className="mt-1 text-xs text-muted-foreground">
                {t("trip.expenses.householdsCount", {
                  households: overview.households.length,
                  people: overview.participants.filter(
                    (p) => p.status === "ACTIVE",
                  ).length,
                })}
              </div>
            </div>

            <div className="rounded-2xl border border-border bg-card p-3.5 shadow-2xs">
              <div className="flex items-center justify-between">
                <span className="text-xs text-muted-foreground">
                  {t("trip.expenses.myHouseholdStatus")}
                </span>
                <button
                  type="button"
                  onClick={() =>
                    setStatementParticipantId(me.representativeParticipantId)
                  }
                  className="inline-flex items-center gap-1 text-xs font-medium text-primary hover:underline"
                >
                  <HelpCircle className="h-3.5 w-3.5" />
                  {t("trip.expenses.whyThisAmount")}
                </button>
              </div>
              <div
                className={cn(
                  "mt-1 text-lg font-bold",
                  me.householdNetRoundedMinor > 0
                    ? "text-primary"
                    : me.householdNetRoundedMinor < 0
                      ? "text-destructive"
                      : "text-foreground",
                )}
              >
                {me.householdNetRoundedMinor > 0
                  ? `${t("trip.expenses.youGetBack")} ${fmt(me.householdNetRoundedMinor)}`
                  : me.householdNetRoundedMinor < 0
                    ? `${t("trip.expenses.youOwe")} ${fmt(Math.abs(me.householdNetRoundedMinor))}`
                    : t(overview.ledgerState === "SETTLED" ? "trip.expenses.settledUp" : "trip.expenses.lifecycle.temporaryBalance")}
              </div>
            </div>
          </div>

          {/* Action Row & Sub-Tabs */}
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="inline-flex rounded-full border border-border bg-muted/40 p-1">
              {(["expenses", "balances", "settle"] as PanelTab[]).map((tab) => (
                <button
                  key={tab}
                  type="button"
                  onClick={() => setActiveTab(tab)}
                  className={cn(
                    "rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors",
                    activeTab === tab
                      ? "bg-background text-foreground shadow-2xs"
                      : "text-muted-foreground hover:text-foreground",
                  )}
                >
                  {t(`trip.expenses.tabs.${tab}`)}
                  {tab === "settle" && overview.plan.transfers.length > 0 && (
                    <span className="ml-1.5 rounded-full bg-primary/15 px-1.5 py-0.5 text-xs text-primary">
                      {overview.plan.transfers.length}
                    </span>
                  )}
                </button>
              ))}
            </div>

            <div className="flex items-center gap-2">
              {editable && (
                <Button
                  type="button"
                  size="sm"
                  onClick={() => {
                    setEditingExpense(null);
                    setEditorOpen(true);
                  }}
                  className="rounded-full text-xs font-semibold"
                >
                  <Plus className="h-3.5 w-3.5 mr-1" />
                  {t("trip.expenses.addExpenseButton")}
                </Button>
              )}
            </div>
          </div>

          {/* TAB 1: EXPENSES LIST */}
          {activeTab === "expenses" && (
            <div className="space-y-2.5">
              {expenses.length === 0 ? (
                <EmptyState
                  icon={Receipt}
                  title={t("trip.expenses.emptyTitle")}
                  description={t("trip.expenses.emptyDescription")}
                  action={
                    editable ? (
                      <Button
                        size="sm"
                        onClick={() => {
                          setEditingExpense(null);
                          setEditorOpen(true);
                        }}
                        className="rounded-full"
                      >
                        <Plus className="h-4 w-4 mr-1.5" />
                        {t("trip.expenses.addExpenseButton")}
                      </Button>
                    ) : undefined
                  }
                />
              ) : (
                expenses.map((exp) => {
                  const payerName = resolveParticipantName(
                    participantsById.get(exp.payerParticipantId),
                  );
                  const myShare = exp.shares.find(
                    (s) => s.participantId === me.participantId,
                  );
                  const canModify =
                    editable &&
                    (exp.createdByUserId === currentUserId ||
                      (exp.visibility === "GROUP" && me.isOwner));

                  return (
                    <div
                      key={exp.id ?? exp.title}
                      className="rounded-2xl border border-border bg-card p-3.5 shadow-2xs space-y-2"
                    >
                      <div className="flex items-start justify-between gap-3">
                        <div className="min-w-0 space-y-0.5">
                          <div className="flex items-center gap-2 flex-wrap">
                            <span className="font-semibold text-sm text-foreground">
                              {exp.title}
                            </span>
                            <Badge
                              variant="secondary"
                              className="rounded-full text-xs"
                            >
                              {t(`trip.expenses.categories.${exp.category}`)}
                            </Badge>
                            {exp.visibility === "PERSONAL" && (
                              <Badge
                                variant="outline"
                                className="rounded-full text-xs gap-1"
                              >
                                <Lock className="h-3 w-3" />
                                {t("trip.expenses.personalBadge")}
                              </Badge>
                            )}
                          </div>
                          <div className="text-xs text-muted-foreground">
                            {exp.visibility === "PERSONAL"
                              ? t("trip.expenses.personalOnlyNote")
                              : t("trip.expenses.paidByName", {
                                  name: payerName,
                                  amount: fmt(exp.amountMinor),
                                })}
                          </div>
                        </div>

                        <div className="text-right shrink-0">
                          <div className="font-bold text-sm text-foreground">
                            {fmt(exp.amountMinor)}
                          </div>
                          {exp.visibility === "GROUP" && myShare && (
                            <div className="text-xs text-muted-foreground">
                              {t("trip.expenses.yourPart", {
                                amount: fmt(myShare.shareMinor),
                              })}
                            </div>
                          )}
                        </div>
                      </div>

                      <div className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-2">
                        <div className="flex flex-wrap gap-1.5">
                          {exp.visibility === "GROUP" &&
                            exp.shares.map((s) => (
                              <span
                                key={s.participantId}
                                className="rounded-full bg-muted px-2.5 py-0.5 text-xs text-muted-foreground"
                              >
                                {resolveParticipantName(
                                  participantsById.get(s.participantId),
                                )}
                                :{" "}
                                <strong className="text-foreground font-medium">
                                  {fmt(s.shareMinor)}
                                </strong>
                              </span>
                            ))}
                        </div>

                        {canModify && exp.id && (
                          <div className="flex items-center gap-1 ml-auto">
                            <Button
                              type="button"
                              variant="ghost"
                              size="icon"
                              onClick={() => {
                                setEditingExpense(exp);
                                setEditorOpen(true);
                              }}
                              aria-label={t("common.edit")}
                              className="h-7 w-7 text-muted-foreground hover:text-foreground"
                            >
                              <Edit3 className="h-3.5 w-3.5" />
                            </Button>
                            <Button
                              type="button"
                              variant="ghost"
                              size="icon"
                              onClick={() => setDeletingExpense(exp)}
                              aria-label={t("common.delete")}
                              className="h-7 w-7 text-muted-foreground hover:text-destructive"
                            >
                              <Trash2 className="h-3.5 w-3.5" />
                            </Button>
                          </div>
                        )}
                      </div>
                      {exp.visibility === "GROUP" && exp.id && <ExpenseCommentThread tripId={tripId} expenseId={exp.id} count={exp.commentCount ?? 0} readOnly={archived} />}
                    </div>
                  );
                })
              )}
            </div>
          )}

          {/* TAB 2: HOUSEHOLD BALANCES & STATEMENTS */}
          {activeTab === "balances" && (
            <div className="space-y-2.5">
              {overview.households.map((h) => {
                const rep = participantsById.get(h.representativeParticipantId);
                const dependents = h.memberParticipantIds
                  .filter((id) => id !== h.representativeParticipantId)
                  .map((id) => resolveParticipantName(participantsById.get(id)));

                return (
                  <div
                    key={h.representativeParticipantId}
                    className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-border bg-card p-3.5"
                  >
                    <div className="space-y-0.5 min-w-0">
                      <div className="flex items-center gap-2 flex-wrap">
                        <span className="font-semibold text-sm text-foreground">
                          {resolveParticipantName(rep)}
                        </span>
                        {dependents.length > 0 && (
                          <Badge
                            variant="secondary"
                            className="rounded-full text-xs"
                          >
                            + {dependents.join(", ")}
                          </Badge>
                        )}
                        {rep?.status === "LEFT" && (
                          <Badge variant="outline" className="rounded-full text-xs">
                            {t("trip.expenses.leftBadge")}
                          </Badge>
                        )}
                      </div>
                      <div className="text-xs text-muted-foreground">
                        {t("trip.expenses.paidVsOwedLine", {
                          paid: fmt(h.paidMinor),
                          owed: fmt(h.owedMinor),
                        })}
                      </div>
                    </div>

                    <div className="flex items-center gap-3 ml-auto">
                      <div
                        className={cn(
                          "text-sm font-bold",
                          h.netRoundedMinor > 0
                            ? "text-primary"
                            : h.netRoundedMinor < 0
                              ? "text-destructive"
                              : "text-muted-foreground",
                        )}
                      >
                        {h.netRoundedMinor > 0 ? "+" : ""}
                        {fmt(h.netRoundedMinor)}
                      </div>
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        onClick={() =>
                          setStatementParticipantId(
                            h.representativeParticipantId,
                          )
                        }
                        className="rounded-full text-xs"
                      >
                        {t("trip.expenses.whyThisAmount")}
                      </Button>
                    </div>
                  </div>
                );
              })}
            </div>
          )}

          {/* TAB 3: OPTIMAL SETTLE UP & CASH ADVANCES */}
          {activeTab === "settle" && (
            <div className="space-y-4">
              <div className="rounded-2xl border border-border bg-muted/30 p-3.5 space-y-1">
                <div className="flex items-center justify-between gap-2">
                  <span className="flex items-center gap-1.5 text-xs font-semibold text-foreground">
                    <Sparkles className="h-3.5 w-3.5 text-primary" />
                    {t("trip.expenses.settle.optimalPlanTitle")}
                  </span>
                  {activeRepresentatives.length > 1 && (
                    <button
                      type="button"
                      onClick={() => {
                        setCustomFromId(me.representativeParticipantId);
                        const firstOther = activeRepresentatives.find(
                          (r) => r.id !== me.representativeParticipantId,
                        );
                        setCustomToId(firstOther?.id ?? "");
                        setCustomTransferOpen((v) => !v);
                      }}
                      className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:underline"
                    >
                      <HandCoins className="h-3.5 w-3.5" />
                      {t("trip.expenses.settle.recordCashAdvance")}
                    </button>
                  )}
                </div>
                <p className="text-xs text-muted-foreground">
                  {t("trip.expenses.settle.simplifiedExplain")}
                </p>
              </div>

              {customTransferOpen && (
                <form
                  onSubmit={handleSubmitCustomSettlement}
                  className="space-y-3 rounded-2xl border border-border bg-card p-3.5"
                >
                  <div className="text-xs font-semibold text-foreground">
                    {t("trip.expenses.settle.recordCashAdvance")}
                  </div>
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <select
                      value={customFromId}
                      onChange={(e) => setCustomFromId(e.target.value)}
                      className="h-9 rounded-xl border border-input bg-background px-2.5 text-xs"
                    >
                      {activeRepresentatives.map((r) => (
                        <option key={r.id} value={r.id}>
                          {t("trip.expenses.settle.fromLabel")}:{" "}
                          {resolveParticipantName(r)}
                        </option>
                      ))}
                    </select>
                    <select
                      value={customToId}
                      onChange={(e) => setCustomToId(e.target.value)}
                      className="h-9 rounded-xl border border-input bg-background px-2.5 text-xs"
                    >
                      {activeRepresentatives.map((r) => (
                        <option key={r.id} value={r.id}>
                          {t("trip.expenses.settle.toLabel")}:{" "}
                          {resolveParticipantName(r)}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <Input
                      inputMode="numeric"
                      value={customAmountText}
                      onChange={(e) => {
                        const minor = parseMajorInputToMinor(
                          e.target.value,
                          currencyScale,
                        );
                        setCustomAmountText(
                          minor > 0
                            ? formatMinorForInput(minor, currencyScale, locale)
                            : "",
                        );
                      }}
                      placeholder="1.000.000"
                      className="h-9 text-xs font-semibold"
                    />
                    <Input
                      value={customNote}
                      onChange={(e) => setCustomNote(e.target.value)}
                      placeholder={t("trip.expenses.editor.notePlaceholder")}
                      className="h-9 text-xs"
                    />
                  </div>
                  <div className="flex justify-end gap-2">
                    <Button
                      type="button"
                      variant="outline"
                      size="sm"
                      onClick={() => setCustomTransferOpen(false)}
                      className="rounded-xl text-xs"
                    >
                      {t("common.cancel")}
                    </Button>
                    <Button
                      type="submit"
                      size="sm"
                      className="rounded-xl text-xs"
                    >
                      {t("common.save")}
                    </Button>
                  </div>
                </form>
              )}

              {overview.plan.transfers.length === 0 ? (
                <div className="rounded-2xl border border-border bg-card p-5 text-center text-sm text-muted-foreground">
                  {t(overview.ledgerState === "SETTLED" ? "trip.expenses.settle.allSettledMessage" : "trip.expenses.lifecycle.noTransfers")}
                </div>
              ) : (
                <div className="space-y-2.5">
                  {overview.plan.transfers.map((tr) => {
                    const fromP = participantsById.get(tr.fromParticipantId);
                    const toP = participantsById.get(tr.toParticipantId);
                    const isSender =
                      me.representativeParticipantId === tr.fromParticipantId;
                    const isRecipient =
                      me.representativeParticipantId === tr.toParticipantId;
                    const ownerCanActOnLeft =
                      me.isOwner &&
                      (fromP?.status === "LEFT" || toP?.status === "LEFT");

                    return (
                      <div
                        key={`${tr.fromParticipantId}-${tr.toParticipantId}`}
                        className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-border bg-card p-3.5"
                      >
                        <div className="flex items-center gap-2 text-sm">
                          <span className="font-semibold text-foreground">
                            {resolveParticipantName(fromP)}
                          </span>
                          <ArrowRight className="h-4 w-4 text-muted-foreground" />
                          <span className="font-semibold text-foreground">
                            {resolveParticipantName(toP)}
                          </span>
                        </div>

                        <div className="flex items-center gap-2.5 ml-auto">
                          <span className="font-bold text-sm text-primary">
                            {fmt(tr.amountMinor)}
                          </span>
                          {(isSender || isRecipient || ownerCanActOnLeft) && (
                            <Button
                              type="button"
                              size="sm"
                              variant={isRecipient ? "default" : "outline"}
                              onClick={() => void handleRecordTransfer(tr)}
                              className="rounded-full text-xs font-semibold"
                            >
                              <Check className="h-3.5 w-3.5 mr-1" />
                              {isRecipient
                                ? t("trip.expenses.settle.markReceived")
                                : t("trip.expenses.settle.markSent")}
                            </Button>
                          )}
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}

              {/* Recorded Settlements History */}
              {overview.settlements.length > 0 && (
                <div className="space-y-2 pt-2">
                  <div className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                    {t("trip.expenses.settle.historyTitle")}
                  </div>
                  {overview.settlements.map((s) => {
                    const fromP = participantsById.get(s.fromParticipantId);
                    const toP = participantsById.get(s.toParticipantId);
                    const canConfirm =
                      s.status === "PENDING_CONFIRMATION" &&
                      (me.representativeParticipantId === s.toParticipantId ||
                        (me.isOwner && toP?.status === "LEFT"));
                    const canCancel =
                      s.status === "PENDING_CONFIRMATION" &&
                      s.recordedByUserId === currentUserId;

                    return (
                      <div
                        key={s.id}
                        className="flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-border bg-card p-3 text-xs"
                      >
                        <div className="space-y-0.5">
                          <div className="font-medium text-foreground">
                            {resolveParticipantName(fromP)} ➔{" "}
                            {resolveParticipantName(toP)}:{" "}
                            <strong>{fmt(s.amountMinor)}</strong>
                          </div>
                          {s.note && (
                            <div className="text-muted-foreground">{s.note}</div>
                          )}
                        </div>

                        <div className="flex items-center gap-1.5 ml-auto">
                          <Badge
                            variant={
                              s.status === "CONFIRMED" ? "secondary" : "outline"
                            }
                            className="rounded-full text-xs"
                          >
                            {t(`trip.expenses.settle.status.${s.status}`)}
                          </Badge>

                          {canConfirm && (
                            <>
                              <Button
                                type="button"
                                size="sm"
                                onClick={async () => {
                                  try {
                                    await confirmSettlement(s.id);
                                    toast.success(
                                      t("trip.expenses.settle.confirmedToast"),
                                    );
                                  } catch (err) {
                                    toast.error(
                                      resolveExpenseErrorMessage(err, t, {
                                        currency,
                                        currencyScale,
                                        locale,
                                      }),
                                    );
                                  }
                                }}
                                className="h-7 rounded-full px-2.5 text-xs"
                              >
                                <Check className="h-3 w-3 mr-1" />
                                {t("trip.expenses.settle.markReceived")}
                              </Button>
                              <Button
                                type="button"
                                variant="ghost"
                                size="icon"
                                onClick={async () => {
                                  try {
                                    await rejectSettlement({
                                      settlementId: s.id,
                                    });
                                  } catch (err) {
                                    toast.error(
                                      resolveExpenseErrorMessage(err, t, {
                                        currency,
                                        currencyScale,
                                        locale,
                                      }),
                                    );
                                  }
                                }}
                                aria-label={t("trip.expenses.settle.rejectButton")}
                                className="h-7 w-7 text-muted-foreground hover:text-destructive"
                              >
                                <X className="h-3.5 w-3.5" />
                              </Button>
                            </>
                          )}

                          {canCancel && !canConfirm && (
                            <Button
                              type="button"
                              variant="ghost"
                              size="sm"
                              onClick={async () => {
                                try {
                                  await cancelSettlement(s.id);
                                } catch (err) {
                                  toast.error(
                                    resolveExpenseErrorMessage(err, t, {
                                      currency,
                                      currencyScale,
                                      locale,
                                    }),
                                  );
                                }
                              }}
                              className="h-7 rounded-full px-2 text-xs text-muted-foreground"
                            >
                              {t("common.cancel")}
                            </Button>
                          )}
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}
            </div>
          )}
        </>
      )}

      {/* Dialogs */}
      {!easyMode && activeTab === "expenses" && hasMoreExpenses && <div className="space-y-2 text-center">
        {loadMoreExpensesError && <p role="alert" className="text-sm text-destructive">{resolveExpenseErrorMessage(loadMoreExpensesError, t, {locale})}</p>}
        <Button type="button" variant="outline" loading={isLoadingMoreExpenses} loadingText={t("common.loading")} onClick={() => void loadMoreExpenses()}>
          {t(loadMoreExpensesError ? "common.retry" : "trip.expenses.loadMore")}
        </Button>
      </div>}
      {editorOpen && (
        <ExpenseEditorDialog
          key={editingExpense?.id ?? "new"}
          open={editorOpen}
          onOpenChange={setEditorOpen}
          tripId={tripId}
          currency={currency}
          currencyScale={currencyScale}
          participants={overview.participants}
          myParticipantId={me.participantId}
          existingExpenses={expenses}
          editingExpense={editingExpense}
          resolveParticipantName={resolveParticipantName}
          onSubmit={(payload, editingId) =>
            editingId
              ? updateExpense({ expenseId: editingId, payload })
              : createExpense(payload)
          }
        />
      )}

      {companionsOpen && (
        <CompanionsDialog
          open={companionsOpen}
          onOpenChange={setCompanionsOpen}
          participants={overview.participants}
          myParticipantId={me.participantId}
          isOwner={me.isOwner}
          currentUserId={currentUserId}
          editable={editable}
          currency={currency}
          currencyScale={currencyScale}
          resolveParticipantName={(p) => resolveParticipantName(p)}
          onCreateGuest={createParticipant}
          onUpdateParticipant={updateParticipant}
          onDeleteGuest={deleteParticipant}
        />
      )}

      <HouseholdStatementDialog
        open={Boolean(statementParticipantId)}
        onOpenChange={(open) => {
          if (!open) setStatementParticipantId(null);
        }}
        tripId={tripId}
        participantId={statementParticipantId}
        currencyScale={currencyScale}
        participantsById={participantsById}
        resolveParticipantName={resolveParticipantName}
      />

      <ConfirmationDialog
        open={Boolean(deletingExpense)}
        onOpenChange={(open) => {
          if (!open) setDeletingExpense(null);
        }}
        title={t("trip.expenses.deleteDialog.title")}
        description={t("trip.expenses.deleteDialog.description", {
          title: deletingExpense?.title ?? "",
        })}
        variant="destructive"
        confirmText={t("common.delete")}
        onConfirm={async () => {
          if (!deletingExpense?.id) return;
          try {
            await deleteExpense({
              expenseId: deletingExpense.id,
              version: deletingExpense.version ?? 0,
            });
            setDeletingExpense(null);
            toast.success(t("trip.expenses.deleteDialog.deletedToast"));
          } catch (err) {
            toast.error(
              resolveExpenseErrorMessage(err, t, {
                currency,
                currencyScale,
                locale,
              }),
            );
          }
        }}
      />
    </div>
  );
}
