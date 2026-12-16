"use client";

import { ExpenseBudgetCard } from "./expense-budget-card";

import * as React from "react";
import {
  ArrowLeft,
  ArrowRight,
  Check,
  HandCoins,
  Plus,
  RotateCcw,
} from "lucide-react";
import { toast } from "sonner";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { tripExpensesApi } from "../services/trip-expenses-api";
import type {
  CreateSettlementPayload,
  ExpenseCategory,
  ExpenseDto,
  ExpenseLedgerOverviewDto,
  ExpenseParticipantDto,
  UpsertExpensePayload,
} from "../types";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";
import {
  formatMinorForInput,
  formatMoneyMinor,
  formatVndInWords,
  parseMajorInputToMinor,
  suggestVndQuickAmounts,
} from "../utils/vnd-words";

const QUICK_CATEGORIES: ExpenseCategory[] = [
  "FOOD",
  "TRANSPORT",
  "LODGING",
  "TICKET",
  "SHOPPING",
  "OTHER",
];

const VND_ADD_BUTTONS = [10_000, 50_000, 100_000, 500_000];

export interface SeniorExpenseViewProps {
  tripId: string;
  overview: ExpenseLedgerOverviewDto;
  expenses: ExpenseDto[];
  resolveParticipantName: (participant: ExpenseParticipantDto | undefined) => string;
  onCreateExpense: (payload: UpsertExpensePayload) => Promise<ExpenseDto>;
  onUndoExpense: (params: { expenseId: string; version: number }) => Promise<void>;
  onCreateSettlement: (payload: CreateSettlementPayload) => Promise<unknown>;
}

export function SeniorExpenseView({
  tripId,
  overview,
  expenses,
  resolveParticipantName,
  onCreateExpense,
  onUndoExpense,
  onCreateSettlement,
}: SeniorExpenseViewProps) {
  const { t, locale } = useTranslation();
  const { currency, currencyScale, editable } = overview;

  const activeParticipants = React.useMemo(
    () => overview.participants.filter((p) => p.status === "ACTIVE"),
    [overview.participants],
  );
  const participantsById = React.useMemo(
    () => new Map(overview.participants.map((p) => [p.id, p])),
    [overview.participants],
  );

  // 4-Step Wizard State (null = main home view)
  const [wizardStep, setWizardStep] = React.useState<1 | 2 | 3 | 4 | null>(null);
  const [payerId, setPayerId] = React.useState<string>("");
  const [amountText, setAmountText] = React.useState<string>("");
  const [category, setCategory] = React.useState<ExpenseCategory>("FOOD");
  const [customTitle, setCustomTitle] = React.useState<string>("");
  const [selectedIds, setSelectedIds] = React.useState<string[]>([]);
  const [step4Preview, setStep4Preview] = React.useState<ExpenseDto | null>(null);
  const [saving, setSaving] = React.useState(false);
  const saveOperation = React.useRef<{ key: string; id: string } | null>(null);
  const [wizardError, setWizardError] = React.useState<string | null>(null);

  // 10-second Undo banner state
  const [undoTarget, setUndoTarget] = React.useState<{
    id: string;
    version: number;
    title: string;
    amountMinor: number;
  } | null>(null);

  // Quick Cash-Advance modal state
  const [cashMode, setCashMode] = React.useState(false);
  const [cashToId, setCashToId] = React.useState("");
  const [cashAmountText, setCashAmountText] = React.useState("");

  React.useEffect(() => {
    if (!undoTarget) return;
    const timer = setTimeout(() => setUndoTarget(null), 10_000);
    return () => clearTimeout(timer);
  }, [undoTarget]);

  const fmt = (minor: number) =>
    formatMoneyMinor(minor, currency, currencyScale, locale);

  const amountMinor = React.useMemo(
    () => parseMajorInputToMinor(amountText, currencyScale),
    [amountText, currencyScale],
  );
  const quickChips = React.useMemo(
    () => suggestVndQuickAmounts(amountMinor, currency),
    [amountMinor, currency],
  );
  const vndWords = React.useMemo(
    () =>
      locale === "vi" && currency.toUpperCase() === "VND" && amountMinor > 0
        ? formatVndInWords(amountMinor)
        : "",
    [locale, currency, amountMinor],
  );

  const startWizard = () => {
    const allIds = activeParticipants.map((p) => p.id);
    setPayerId(overview.me.participantId || allIds[0] || "");
    setAmountText("");
    setCategory("FOOD");
    setCustomTitle("");
    setSelectedIds(allIds);
    setStep4Preview(null);
    setWizardError(null);
    setWizardStep(1);
  };

  // Single server preview call when entering Step 4 (§1.7.B.4)
  const goToStep4 = async () => {
    const title =
      customTitle.trim() || t(`trip.expenses.categories.${category}`);
    const payload: UpsertExpensePayload = {
      title,
      category,
      amountMinor,
      visibility: "GROUP",
      payerParticipantId: payerId,
      splitMethod: "SHARES",
      shares: selectedIds.map((id) => ({ participantId: id })),
    };
    setWizardError(null);
    try {
      const preview = await tripExpensesApi.previewExpense(tripId, payload);
      setStep4Preview(preview);
      setWizardStep(4);
    } catch (err) {
      setWizardError(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const handleConfirmSave = async () => {
    const title =
      customTitle.trim() || t(`trip.expenses.categories.${category}`);
    setSaving(true);
    setWizardError(null);
    try {
      const key = JSON.stringify({title, category, amountMinor, payerId, selectedIds});
      if (saveOperation.current?.key !== key) saveOperation.current = {key, id: crypto.randomUUID()};
      const created = await onCreateExpense({
        clientRequestId: saveOperation.current.id,
        title,
        category,
        amountMinor,
        visibility: "GROUP",
        payerParticipantId: payerId,
        splitMethod: "SHARES",
        shares: selectedIds.map((id) => ({ participantId: id })),
      });
      saveOperation.current = null;
      setWizardStep(null);
      if (created.id) {
        setUndoTarget({
          id: created.id,
          version: created.version ?? 0,
          title: created.title,
          amountMinor: created.amountMinor,
        });
      }
    } catch (err) {
      setWizardError(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    } finally {
      setSaving(false);
    }
  };

  const handleUndo = async () => {
    if (!undoTarget) return;
    try {
      await onUndoExpense({
        expenseId: undoTarget.id,
        version: undoTarget.version,
      });
      setUndoTarget(null);
      toast.success(t("trip.expenses.senior.undoneToast"));
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const representatives = React.useMemo(
    () =>
      activeParticipants.filter(
        (p) => p.kind === "MEMBER" && p.settleViaParticipantId === null,
      ),
    [activeParticipants],
  );

  const handleSaveCashAdvance = async (e: React.FormEvent) => {
    e.preventDefault();
    const cashMinor = parseMajorInputToMinor(cashAmountText, currencyScale);
    if (cashMinor <= 0 || !cashToId) return;
    try {
      await onCreateSettlement({
        clientRequestId: crypto.randomUUID(),
        fromParticipantId: overview.me.representativeParticipantId,
        toParticipantId: cashToId,
        amountMinor: cashMinor,
        note: t("trip.expenses.senior.cashAdvanceNote"),
      });
      setCashMode(false);
      setCashAmountText("");
      toast.success(t("trip.expenses.senior.cashSavedToast"));
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  // --- Render 4-Step Wizard ---
  if (wizardStep !== null) {
    const payerName = resolveParticipantName(participantsById.get(payerId));
    const myShare = step4Preview?.shares.find(
      (s) => s.participantId === overview.me.participantId,
    )?.shareMinor;

    return (
      <div
        data-testid="senior-expense-wizard"
        className="space-y-5 rounded-3xl border-2 border-primary/30 bg-card p-5 text-lg text-foreground shadow-sm"
      >
        <div className="flex items-center justify-between">
          <span className="text-base font-semibold text-primary">
            {t("trip.expenses.senior.stepProgress", {
              step: wizardStep,
              total: 4,
            })}
          </span>
          <Button
            type="button"
            variant="ghost"
            onClick={() => setWizardStep(null)}
            className="min-h-12 px-4 text-base font-semibold"
          >
            {t("common.cancel")}
          </Button>
        </div>

        {wizardStep === 4 && step4Preview?.budgetImpact && <ExpenseBudgetCard budget={step4Preview.budgetImpact.projected} currencyScale={currencyScale} projected />}

        {wizardStep === 1 && (
          <div className="space-y-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("trip.expenses.senior.step1Title")}
            </h3>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              {activeParticipants.map((p) => {
                const selected = payerId === p.id;
                return (
                  <button
                    key={p.id}
                    type="button"
                    onClick={() => setPayerId(p.id)}
                    className={cn(
                      "flex items-center justify-between min-h-14 rounded-2xl border-2 px-4 py-3 text-left text-lg font-semibold transition-colors",
                      selected
                        ? "border-primary bg-primary/10 text-foreground"
                        : "border-border bg-background text-foreground hover:bg-muted/50",
                    )}
                  >
                    <span className="truncate">{resolveParticipantName(p)}</span>
                    {selected && <Check className="h-6 w-6 text-primary shrink-0" />}
                  </button>
                );
              })}
            </div>
            <Button
              type="button"
              onClick={() => setWizardStep(2)}
              disabled={!payerId}
              className="w-full min-h-14 rounded-2xl text-lg font-bold"
            >
              {t("trip.expenses.senior.nextStep")}
              <ArrowRight className="h-5 w-5 ml-2" />
            </Button>
          </div>
        )}

        {wizardStep === 2 && (
          <div className="space-y-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("trip.expenses.senior.step2Title")}
            </h3>

            <Input
              inputMode="numeric"
              autoFocus
              aria-label={t("trip.expenses.senior.step2Title")}
              value={amountText}
              onChange={(e) => {
                const minor = parseMajorInputToMinor(
                  e.target.value,
                  currencyScale,
                );
                setAmountText(
                  minor > 0
                    ? formatMinorForInput(minor, currencyScale, locale)
                    : "",
                );
              }}
              placeholder="170.000"
              className="h-16 rounded-2xl text-2xl font-bold px-4"
            />

            <div
              aria-live="polite"
              className="min-h-7 rounded-xl bg-muted/50 px-3.5 py-2 text-base font-semibold text-foreground"
            >
              {vndWords ||
                (amountMinor > 0
                  ? fmt(amountMinor)
                  : t("trip.expenses.senior.amountWordsHint"))}
            </div>

            {quickChips.length > 0 && (
              <div className="space-y-1.5">
                <div className="text-base font-medium text-muted-foreground">
                  {t("trip.expenses.quickSelect")}:
                </div>
                <div className="flex flex-wrap gap-2">
                  {quickChips.map((val) => (
                    <button
                      key={val}
                      type="button"
                      onClick={() =>
                        setAmountText(
                          formatMinorForInput(val, currencyScale, locale),
                        )
                      }
                      className="min-h-12 rounded-2xl border-2 border-primary bg-primary/10 px-4 py-2 text-lg font-bold text-primary"
                    >
                      {fmt(val)}
                    </button>
                  ))}
                </div>
              </div>
            )}

            {currency.toUpperCase() === "VND" && (
              <div className="grid grid-cols-2 gap-2.5">
                {VND_ADD_BUTTONS.map((inc) => (
                  <button
                    key={inc}
                    type="button"
                    onClick={() =>
                      setAmountText(
                        formatMinorForInput(
                          amountMinor + inc,
                          currencyScale,
                          locale,
                        ),
                      )
                    }
                    className="min-h-12 rounded-2xl border border-border bg-secondary px-3 py-2 text-base font-semibold text-secondary-foreground hover:bg-secondary/80"
                  >
                    +{inc.toLocaleString(locale === "vi" ? "vi-VN" : "en-US")} đ
                  </button>
                ))}
              </div>
            )}

            <div className="space-y-2">
              <div className="text-base font-semibold text-foreground">
                {t("trip.expenses.senior.whatForLabel")}
              </div>
              <div className="flex flex-wrap gap-2">
                {QUICK_CATEGORIES.map((cat) => (
                  <button
                    key={cat}
                    type="button"
                    onClick={() => setCategory(cat)}
                    className={cn(
                      "min-h-12 rounded-2xl border-2 px-4 py-2 text-base font-semibold",
                      category === cat
                        ? "border-primary bg-primary text-primary-foreground"
                        : "border-border bg-background text-foreground",
                    )}
                  >
                    {t(`trip.expenses.categories.${cat}`)}
                  </button>
                ))}
              </div>
              <Input
                value={customTitle}
                onChange={(e) => setCustomTitle(e.target.value)}
                placeholder={t("trip.expenses.senior.optionalNamePlaceholder")}
                className="h-12 rounded-xl text-base"
              />
            </div>

            <div className="flex gap-3 pt-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setWizardStep(1)}
                className="min-h-14 px-5 rounded-2xl text-base font-semibold"
              >
                <ArrowLeft className="h-5 w-5 mr-1.5" />
                {t("trip.expenses.senior.backStep")}
              </Button>
              <Button
                type="button"
                onClick={() => setWizardStep(3)}
                disabled={amountMinor <= 0}
                className="flex-1 min-h-14 rounded-2xl text-lg font-bold"
              >
                {t("trip.expenses.senior.nextStep")}
                <ArrowRight className="h-5 w-5 ml-2" />
              </Button>
            </div>
          </div>
        )}

        {wizardStep === 3 && (
          <div className="space-y-4">
            <h3 className="text-xl font-bold text-foreground">
              {t("trip.expenses.senior.step3Title")}
            </h3>
            <p className="text-base text-muted-foreground">
              {t("trip.expenses.senior.step3Hint")}
            </p>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              {activeParticipants.map((p) => {
                const checked = selectedIds.includes(p.id);
                return (
                  <button
                    key={p.id}
                    type="button"
                    onClick={() =>
                      setSelectedIds((prev) =>
                        prev.includes(p.id)
                          ? prev.filter((id) => id !== p.id)
                          : [...prev, p.id],
                      )
                    }
                    className={cn(
                      "flex items-center justify-between min-h-14 rounded-2xl border-2 px-4 py-3 text-left text-lg font-semibold transition-colors",
                      checked
                        ? "border-primary bg-primary/10 text-foreground"
                        : "border-border bg-background text-muted-foreground",
                    )}
                  >
                    <span className="truncate">{resolveParticipantName(p)}</span>
                    {checked && <Check className="h-6 w-6 text-primary shrink-0" />}
                  </button>
                );
              })}
            </div>

            {wizardError && (
              <p className="text-base font-semibold text-destructive">
                {wizardError}
              </p>
            )}

            <div className="flex gap-3 pt-2">
              <Button
                type="button"
                variant="outline"
                onClick={() => setWizardStep(2)}
                className="min-h-14 px-5 rounded-2xl text-base font-semibold"
              >
                <ArrowLeft className="h-5 w-5 mr-1.5" />
                {t("trip.expenses.senior.backStep")}
              </Button>
              <Button
                type="button"
                onClick={() => void goToStep4()}
                disabled={selectedIds.length === 0}
                className="flex-1 min-h-14 rounded-2xl text-lg font-bold"
              >
                {t("trip.expenses.senior.nextStep")}
                <ArrowRight className="h-5 w-5 ml-2" />
              </Button>
            </div>
          </div>
        )}

        {wizardStep === 4 && (
          <div className="space-y-5">
            <h3 className="text-xl font-bold text-foreground">
              {t("trip.expenses.senior.step4Title")}
            </h3>

            <div
              aria-live="polite"
              className="rounded-2xl border-2 border-border bg-muted/40 p-4 space-y-2 text-lg"
            >
              <p className="font-semibold text-foreground leading-relaxed">
                {t("trip.expenses.senior.confirmSentence", {
                  payer: payerName,
                  amount: fmt(amountMinor),
                  count: selectedIds.length,
                })}
              </p>
              {vndWords && (
                <p className="text-base text-muted-foreground">({vndWords})</p>
              )}
              {typeof myShare === "number" && (
                <p className="text-base font-semibold text-primary pt-1">
                  {t("trip.expenses.senior.yourShareSentence", {
                    amount: fmt(myShare),
                  })}
                </p>
              )}
            </div>

            {wizardError && (
              <p className="text-base font-semibold text-destructive">
                {wizardError}
              </p>
            )}

            <div className="flex gap-3">
              <Button
                type="button"
                variant="outline"
                onClick={() => setWizardStep(3)}
                className="min-h-14 px-5 rounded-2xl text-base font-semibold"
              >
                <ArrowLeft className="h-5 w-5 mr-1.5" />
                {t("trip.expenses.senior.backStep")}
              </Button>
              <Button
                type="button"
                onClick={() => void handleConfirmSave()}
                disabled={saving}
                className="flex-1 min-h-14 rounded-2xl text-xl font-bold"
              >
                <Check className="h-6 w-6 mr-2" />
                {t("common.save")}
              </Button>
            </div>
          </div>
        )}
      </div>
    );
  }

  // --- Main Senior Home View (No accidental Edit/Delete buttons exposed!) ---
  const myParticipant = participantsById.get(overview.me.participantId);
  const settlesViaSomeone =
    myParticipant?.settleViaParticipantId &&
    myParticipant.settleViaParticipantId !== myParticipant.id;
  const repName = settlesViaSomeone
    ? resolveParticipantName(
        participantsById.get(myParticipant.settleViaParticipantId!),
      )
    : "";

  const myTransfer = overview.plan.transfers.find(
    (tr) => tr.fromParticipantId === overview.me.representativeParticipantId,
  );

  return (
    <div data-testid="senior-expense-home" className="space-y-4 text-lg">
      {undoTarget && (
        <div
          role="status"
          aria-live="polite"
          className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border-2 border-primary bg-primary/10 p-4"
        >
          <span className="text-base font-semibold text-foreground">
            {t("trip.expenses.senior.savedWithAmount", {
              title: undoTarget.title,
              amount: fmt(undoTarget.amountMinor),
            })}
          </span>
          <Button
            type="button"
            variant="default"
            onClick={() => void handleUndo()}
            className="min-h-12 rounded-xl px-4 text-base font-bold"
          >
            <RotateCcw className="h-5 w-5 mr-1.5" />
            {t("trip.expenses.senior.undoButton")}
          </Button>
        </div>
      )}

      {/* Large Plain-Language Status Card */}
      <div className="rounded-3xl border-2 border-border bg-card p-5 space-y-2 shadow-xs">
        <div className="text-base font-medium text-muted-foreground">
          {t("trip.expenses.totalGroupSpent")}:{" "}
          <span className="font-bold text-foreground">
            {fmt(overview.totalGroupSpentMinor)}
          </span>
        </div>

        <p className="text-xl font-bold text-foreground leading-snug">
          {settlesViaSomeone
            ? t("trip.expenses.senior.statusGroupedVia", { name: repName })
            : overview.me.householdNetRoundedMinor > 0
              ? t("trip.expenses.senior.statusGetBack", {
                  amount: fmt(overview.me.householdNetRoundedMinor),
                })
              : overview.me.householdNetRoundedMinor < 0
                ? myTransfer
                  ? t("trip.expenses.senior.statusPayPerson", {
                      name: resolveParticipantName(
                        participantsById.get(myTransfer.toParticipantId),
                      ),
                      amount: fmt(myTransfer.amountMinor),
                    })
                  : t("trip.expenses.senior.statusOwe", {
                      amount: fmt(Math.abs(overview.me.householdNetRoundedMinor)),
                    })
                : t("trip.expenses.senior.statusSettled")}
        </p>
      </div>

      {/* Primary Big Action Buttons */}
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        {editable && (
          <Button
            type="button"
            onClick={startWizard}
            className="min-h-14 rounded-2xl text-lg font-bold sm:col-span-2"
          >
            <Plus className="h-6 w-6 mr-2" />
            {t("trip.expenses.senior.addBigButton")}
          </Button>
        )}

        {!settlesViaSomeone && representatives.length > 1 && (
          <Button
            type="button"
            variant="outline"
            onClick={() => {
              const firstOther = representatives.find(
                (r) => r.id !== overview.me.representativeParticipantId,
              );
              setCashToId(firstOther?.id ?? "");
              setCashMode((v) => !v);
            }}
            className="min-h-12 rounded-2xl text-base font-semibold"
          >
            <HandCoins className="h-5 w-5 mr-2" />
            {t("trip.expenses.senior.recordCashButton")}
          </Button>
        )}

      </div>

      {/* Optional Quick Cash Advance Form */}
      {cashMode && (
        <form
          onSubmit={handleSaveCashAdvance}
          className="space-y-3 rounded-2xl border-2 border-border bg-muted/30 p-4"
        >
          <div className="text-base font-bold text-foreground">
            {t("trip.expenses.senior.cashFormTitle")}
          </div>
          <select
            value={cashToId}
            onChange={(e) => setCashToId(e.target.value)}
            className="flex min-h-12 w-full rounded-xl border border-input bg-background px-3 text-base text-foreground"
          >
            {representatives
              .filter((r) => r.id !== overview.me.representativeParticipantId)
              .map((rep) => (
                <option key={rep.id} value={rep.id}>
                  {resolveParticipantName(rep)}
                </option>
              ))}
          </select>
          <Input
            inputMode="numeric"
            value={cashAmountText}
            onChange={(e) => {
              const minor = parseMajorInputToMinor(
                e.target.value,
                currencyScale,
              );
              setCashAmountText(
                minor > 0
                  ? formatMinorForInput(minor, currencyScale, locale)
                  : "",
              );
            }}
            placeholder="2.000.000"
            className="min-h-12 text-lg font-bold"
          />
          <div className="flex gap-2">
            <Button
              type="button"
              variant="outline"
              onClick={() => setCashMode(false)}
              className="min-h-12 rounded-xl text-base"
            >
              {t("common.cancel")}
            </Button>
            <Button
              type="submit"
              className="flex-1 min-h-12 rounded-xl text-base font-bold"
            >
              {t("common.save")}
            </Button>
          </div>
        </form>
      )}

      {/* Safe Read-Only Plain-Sentence Expense List (no accidental Delete buttons!) */}
      <div className="space-y-2.5">
        <div className="text-base font-bold text-foreground">
          {t("trip.expenses.senior.recentListTitle")} (
          {expenses.filter((e) => e.visibility === "GROUP").length})
        </div>

        {expenses.filter((e) => e.visibility === "GROUP").length === 0 ? (
          <p className="rounded-2xl border border-border bg-card p-5 text-base text-muted-foreground">
            {t("trip.expenses.emptyDescription")}
          </p>
        ) : (
          expenses
            .filter((e) => e.visibility === "GROUP")
            .map((exp) => {
              const payerName = resolveParticipantName(
                participantsById.get(exp.payerParticipantId),
              );
              return (
                <div
                  key={exp.id ?? exp.title}
                  className="rounded-2xl border border-border bg-card p-4 text-base leading-relaxed"
                >
                  <div className="font-semibold text-foreground">
                    {t("trip.expenses.senior.itemSentence", {
                      payer: payerName,
                      amount: fmt(exp.amountMinor),
                      title: exp.title,
                    })}
                  </div>
                </div>
              );
            })
        )}
      </div>
    </div>
  );
}
