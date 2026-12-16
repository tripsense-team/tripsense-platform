"use client";

import * as React from "react";
import { AlertTriangle, Lock, Plus, Trash2 } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Textarea } from "@/components/ui/textarea";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import { tripExpensesApi } from "../services/trip-expenses-api";
import type {
  ExpenseCategory,
  ExpenseDto,
  ExpenseItemKind,
  ExpenseParticipantDto,
  ExpenseSplitMethod,
  ExpenseVisibility,
  ItemInputPayload,
  ShareInputPayload,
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

import { ExpenseBudgetCard } from "./expense-budget-card";

const CATEGORIES: ExpenseCategory[] = [
  "FOOD",
  "LODGING",
  "TRANSPORT",
  "TICKET",
  "SHOPPING",
  "OTHER",
];

interface DraftItemLine {
  localId: string;
  kind: ExpenseItemKind;
  label: string;
  amountText: string;
  selectedParticipantIds: string[];
}

export interface ExpenseEditorDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  tripId: string;
  currency: string;
  currencyScale: number;
  participants: ExpenseParticipantDto[];
  myParticipantId: string | null;
  existingExpenses: ExpenseDto[];
  editingExpense?: ExpenseDto | null;
  resolveParticipantName: (participant: ExpenseParticipantDto | undefined) => string;
  onSubmit: (payload: UpsertExpensePayload, editingId?: string) => Promise<ExpenseDto>;
}

export function ExpenseEditorDialog({
  open,
  onOpenChange,
  tripId,
  currency,
  currencyScale,
  participants,
  myParticipantId,
  existingExpenses,
  editingExpense,
  resolveParticipantName,
  onSubmit,
}: ExpenseEditorDialogProps) {
  const { t, locale } = useTranslation();

  const assignableParticipants = React.useMemo(() => {
    const editingParticipantIds = new Set<string>(
      editingExpense
        ? [
            editingExpense.payerParticipantId,
            ...editingExpense.shares.map((s) => s.participantId),
          ]
        : [],
    );
    return participants.filter(
      (p) => p.status === "ACTIVE" || editingParticipantIds.has(p.id),
    );
  }, [participants, editingExpense]);

  const initialValues = React.useMemo(() => {
    const allIds = assignableParticipants.map((p) => p.id);
    const defaultWeights: Record<string, string> = {};
    for (const p of assignableParticipants) {
      defaultWeights[p.id] = p.defaultWeight || "1";
    }

    if (editingExpense) {
      const involvedIds = editingExpense.shares.map((s) => s.participantId);
      const nextWeights = { ...defaultWeights };
      const nextExacts: Record<string, string> = {};
      let anyNonOne = false;
      for (const s of editingExpense.shares) {
        if (s.weight) {
          nextWeights[s.participantId] = s.weight;
          if (s.weight !== "1") anyNonOne = true;
        }
        nextExacts[s.participantId] = formatMinorForInput(
          s.shareMinor,
          currencyScale,
          locale,
        );
      }
      const lines: DraftItemLine[] =
        editingExpense.splitMethod === "ITEMIZED" &&
        editingExpense.items.length > 0
          ? editingExpense.items.map((item, idx) => ({
              localId: item.id ?? `line-${idx}`,
              kind: item.kind,
              label: item.label,
              amountText: formatMinorForInput(
                item.amountMinor,
                currencyScale,
                locale,
              ),
              selectedParticipantIds:
                item.kind === "ITEM"
                  ? item.shares.map((s) => s.participantId)
                  : [],
            }))
          : [
              {
                localId: "line-0",
                kind: "ITEM",
                label: "",
                amountText: "",
                selectedParticipantIds: allIds,
              },
            ];
      return {
        title: editingExpense.title,
        category: editingExpense.category,
        amountText: formatMinorForInput(
          editingExpense.amountMinor,
          currencyScale,
          locale,
        ),
        visibility: editingExpense.visibility,
        payerId: editingExpense.payerParticipantId,
        splitMethod: editingExpense.splitMethod,
        useCustomWeights: anyNonOne,
        selectedIds: involvedIds.length > 0 ? involvedIds : allIds,
        weightsById: nextWeights,
        exactTextsById: nextExacts,
        itemLines: lines,
        note: editingExpense.note ?? "",
      };
    }

    const anyNonUnitDefault = assignableParticipants.some(
      (p) => p.defaultWeight && p.defaultWeight !== "1",
    );
    return {
      title: "",
      category: "FOOD" as ExpenseCategory,
      amountText: "",
      visibility: "GROUP" as ExpenseVisibility,
      payerId: myParticipantId ?? allIds[0] ?? "",
      splitMethod: "SHARES" as ExpenseSplitMethod,
      useCustomWeights: anyNonUnitDefault,
      selectedIds: allIds,
      weightsById: defaultWeights,
      exactTextsById: {} as Record<string, string>,
      itemLines: [
        {
          localId: "line-0",
          kind: "ITEM" as ExpenseItemKind,
          label: "",
          amountText: "",
          selectedParticipantIds: allIds,
        },
      ],
      note: "",
    };
  }, [
    assignableParticipants,
    editingExpense,
    myParticipantId,
    currencyScale,
    locale,
  ]);

  const [openedAtMs] = React.useState(() => Date.now());
  const [title, setTitle] = React.useState(initialValues.title);
  const [category, setCategory] = React.useState<ExpenseCategory>(
    initialValues.category,
  );
  const [amountText, setAmountText] = React.useState(initialValues.amountText);
  const [visibility, setVisibility] = React.useState<ExpenseVisibility>(
    initialValues.visibility,
  );
  const [payerId, setPayerId] = React.useState(initialValues.payerId);
  const [splitMethod, setSplitMethod] = React.useState<ExpenseSplitMethod>(
    initialValues.splitMethod,
  );
  const [useCustomWeights, setUseCustomWeights] = React.useState(
    initialValues.useCustomWeights,
  );
  const [selectedIds, setSelectedIds] = React.useState<string[]>(
    initialValues.selectedIds,
  );
  const [weightsById, setWeightsById] = React.useState<Record<string, string>>(
    initialValues.weightsById,
  );
  const [exactTextsById, setExactTextsById] = React.useState<
    Record<string, string>
  >(initialValues.exactTextsById);
  const [itemLines, setItemLines] = React.useState<DraftItemLine[]>(
    initialValues.itemLines,
  );
  const [note, setNote] = React.useState(initialValues.note);

  const [previewState, setPreviewState] = React.useState<{
    key: string;
    data: ExpenseDto | null;
    error: string | null;
  }>({ key: "", data: null, error: null });
  const [submitError, setSubmitError] = React.useState<string | null>(null);
  const [submitting, setSubmitting] = React.useState(false);
  const operation = React.useRef<{ key: string; id: string } | null>(null);

  const amountMinor = React.useMemo(
    () => parseMajorInputToMinor(amountText, currencyScale),
    [amountText, currencyScale],
  );

  const quickSuggestions = React.useMemo(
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

  // Deterministic anomaly & duplicate warnings (§1.8)
  const anomalyWarning = React.useMemo(() => {
    if (amountMinor <= 0) return null;
    const groupExps = existingExpenses.filter(
      (e) => e.visibility === "GROUP" && e.id !== editingExpense?.id,
    );
    const avg =
      groupExps.length >= 3
        ? groupExps.reduce((acc, e) => acc + e.amountMinor, 0) / groupExps.length
        : 0;
    const vndHighThreshold =
      currency.toUpperCase() === "VND" ? 50_000_000 : Number.POSITIVE_INFINITY;
    if ((avg > 0 && amountMinor > avg * 3) || amountMinor >= vndHighThreshold) {
      return t("trip.expenses.warnings.unusuallyHigh", {
        amount: formatMoneyMinor(amountMinor, currency, currencyScale, locale),
      });
    }
    return null;
  }, [
    amountMinor,
    existingExpenses,
    editingExpense?.id,
    currency,
    currencyScale,
    locale,
    t,
  ]);

  const duplicateWarning = React.useMemo(() => {
    if (editingExpense || amountMinor <= 0 || !payerId) return null;
    const recentMatch = existingExpenses.find((e) => {
      const createdMs = Date.parse(e.createdAt);
      return (
        e.amountMinor === amountMinor &&
        e.payerParticipantId === payerId &&
        Number.isFinite(createdMs) &&
        openedAtMs - createdMs <= 2 * 60 * 1000
      );
    });
    return recentMatch ? t("trip.expenses.warnings.possibleDuplicate") : null;
  }, [editingExpense, amountMinor, payerId, existingExpenses, openedAtMs, t]);

  const buildPayload = React.useCallback((): UpsertExpensePayload | null => {
    if (amountMinor <= 0) return null;
    const cleanTitle = title.trim() || t(`trip.expenses.categories.${category}`);
    const effectivePayer =
      visibility === "PERSONAL" ? (myParticipantId ?? payerId) : payerId;
    if (!effectivePayer) return null;

    if (visibility === "PERSONAL") {
      return {
        title: cleanTitle,
        category,
        amountMinor,
        visibility: "PERSONAL",
        payerParticipantId: effectivePayer,
        splitMethod: "SHARES",
        shares: [{ participantId: effectivePayer, weight: "1" }],
        note: note.trim() || null,
      };
    }

    if (splitMethod === "SHARES") {
      if (selectedIds.length === 0) return null;
      const shares: ShareInputPayload[] = selectedIds.map((pid) => ({
        participantId: pid,
        weight: useCustomWeights ? weightsById[pid] || "1" : "1",
      }));
      return {
        title: cleanTitle,
        category,
        amountMinor,
        visibility: "GROUP",
        payerParticipantId: effectivePayer,
        splitMethod: "SHARES",
        shares,
        note: note.trim() || null,
      };
    }

    if (splitMethod === "EXACT") {
      const shares: ShareInputPayload[] = assignableParticipants
        .map((p) => ({
          participantId: p.id,
          amountMinor: parseMajorInputToMinor(
            exactTextsById[p.id] ?? "",
            currencyScale,
          ),
        }))
        .filter((s) => (s.amountMinor ?? 0) > 0);
      if (shares.length === 0) return null;
      return {
        title: cleanTitle,
        category,
        amountMinor,
        visibility: "GROUP",
        payerParticipantId: effectivePayer,
        splitMethod: "EXACT",
        shares,
        note: note.trim() || null,
      };
    }

    // ITEMIZED
    const items: ItemInputPayload[] = itemLines
      .map((line) => {
        const lineAmt = parseMajorInputToMinor(line.amountText, currencyScale);
        return {
          kind: line.kind,
          label: line.label.trim() || t(`trip.expenses.itemKind.${line.kind}`),
          amountMinor: lineAmt,
          shares:
            line.kind === "ITEM"
              ? line.selectedParticipantIds.map((pid) => ({ participantId: pid }))
              : undefined,
        };
      })
      .filter(
        (item) =>
          item.amountMinor > 0 &&
          (item.kind !== "ITEM" || (item.shares && item.shares.length > 0)),
      );

    if (items.length === 0) return null;
    return {
      title: cleanTitle,
      category,
      amountMinor,
      visibility: "GROUP",
      payerParticipantId: effectivePayer,
      splitMethod: "ITEMIZED",
      items,
      note: note.trim() || null,
    };
  }, [
    amountMinor,
    title,
    t,
    category,
    visibility,
    myParticipantId,
    payerId,
    note,
    splitMethod,
    selectedIds,
    useCustomWeights,
    weightsById,
    assignableParticipants,
    exactTextsById,
    currencyScale,
    itemLines,
  ]);

  const currentPayload = React.useMemo(
    () => (open && visibility !== "PERSONAL" ? buildPayload() : null),
    [open, visibility, buildPayload],
  );
  const currentPayloadKey = React.useMemo(
    () => (currentPayload ? JSON.stringify(currentPayload) : ""),
    [currentPayload],
  );

  // Debounced server preview (400 ms)
  React.useEffect(() => {
    if (!currentPayload || !currentPayloadKey) {
      return;
    }

    const controller = new AbortController();
    const timer = setTimeout(async () => {
      try {
        const res = await tripExpensesApi.previewExpense(
          tripId,
          editingExpense ? { ...currentPayload, version: editingExpense.version } : currentPayload,
          controller.signal,
          editingExpense?.id ?? undefined,
        );
        if (!controller.signal.aborted) {
          setPreviewState({ key: currentPayloadKey, data: res, error: null });
        }
      } catch (err) {
        if (!controller.signal.aborted) {
          setPreviewState({
            key: currentPayloadKey,
            data: null,
            error: resolveExpenseErrorMessage(err, t, {
              currency,
              currencyScale,
              locale,
            }),
          });
        }
      }
    }, 400);

    return () => {
      clearTimeout(timer);
      controller.abort();
    };
  }, [
    currentPayload,
    currentPayloadKey,
    editingExpense,
    tripId,
    t,
    currency,
    currencyScale,
    locale,
  ]);

  const preview =
    currentPayloadKey && previewState.key === currentPayloadKey
      ? previewState.data
      : null;
  const previewError =
    currentPayloadKey && previewState.key === currentPayloadKey
      ? previewState.error
      : null;

  const syncTotalFromItems = () => {
    let sum = 0;
    for (const line of itemLines) {
      const amt = parseMajorInputToMinor(line.amountText, currencyScale);
      if (line.kind === "DISCOUNT") sum -= amt;
      else sum += amt;
    }
    if (sum > 0) {
      setAmountText(formatMinorForInput(sum, currencyScale, locale));
    }
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    const payload = buildPayload();
    if (!payload) {
      setSubmitError(t("trip.expenses.errors.invalidInput"));
      return;
    }

    setSubmitting(true);
    setSubmitError(null);
    try {
      const key = JSON.stringify(payload);
      if (operation.current?.key !== key) operation.current = {key, id: crypto.randomUUID()};
      const finalPayload: UpsertExpensePayload = editingExpense?.id
        ? { ...payload, version: editingExpense.version ?? 0 }
        : { ...payload, clientRequestId: operation.current.id };

      await onSubmit(finalPayload, editingExpense?.id ?? undefined);
      operation.current = null;
      onOpenChange(false);
    } catch (err) {
      setSubmitError(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    } finally {
      setSubmitting(false);
    }
  };

  const fmt = (minor: number) =>
    formatMoneyMinor(minor, currency, currencyScale, locale);
  const participantsById = React.useMemo(
    () => new Map(participants.map((p) => [p.id, p])),
    [participants],
  );

  const toggleSelected = (id: string) => {
    setSelectedIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id],
    );
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-xl max-h-[90vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle>
            {editingExpense
              ? t("trip.expenses.editor.editTitle")
              : t("trip.expenses.editor.addTitle")}
          </DialogTitle>
          <DialogDescription>
            {t("trip.expenses.editor.subtitle")}
          </DialogDescription>
        </DialogHeader>

        <form onSubmit={handleSave} className="space-y-4">
          {/* Personal expense switch */}
          {myParticipantId && (
            <div className="flex items-center justify-between gap-3 rounded-2xl border border-border bg-muted/30 px-3.5 py-2.5">
              <div className="flex items-center gap-2 min-w-0">
                <Lock className="h-4 w-4 text-muted-foreground shrink-0" />
                <div>
                  <div className="text-sm font-medium text-foreground">
                    {t("trip.expenses.personalToggle")}
                  </div>
                  <div className="text-xs text-muted-foreground">
                    {t("trip.expenses.personalHint")}
                  </div>
                </div>
              </div>
              <Switch
                checked={visibility === "PERSONAL"}
                onCheckedChange={(checked) =>
                  setVisibility(checked ? "PERSONAL" : "GROUP")
                }
              />
            </div>
          )}

          {/* Category chips */}
          <div className="space-y-1.5">
            <Label>{t("trip.expenses.editor.categoryLabel")}</Label>
            <div className="flex flex-wrap gap-1.5">
              {CATEGORIES.map((cat) => (
                <button
                  key={cat}
                  type="button"
                  onClick={() => setCategory(cat)}
                  className={cn(
                    "rounded-full border px-3 py-1 text-xs font-medium transition-colors",
                    category === cat
                      ? "border-primary bg-primary text-primary-foreground"
                      : "border-border bg-background text-muted-foreground hover:text-foreground",
                  )}
                >
                  {t(`trip.expenses.categories.${cat}`)}
                </button>
              ))}
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div className="space-y-1.5">
              <Label htmlFor="expense-title">
                {t("trip.expenses.editor.titleLabel")}
              </Label>
              <Input
                id="expense-title"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder={t("trip.expenses.editor.titlePlaceholder")}
                maxLength={120}
              />
            </div>

            <div className="space-y-1.5">
              <Label htmlFor="expense-amount">
                {t("trip.expenses.editor.amountLabel")} ({currency})
              </Label>
              <Input
                id="expense-amount"
                inputMode="numeric"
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
                className="font-semibold"
              />
            </div>
          </div>

          {quickSuggestions.length > 0 && (
            <div className="flex flex-wrap items-center gap-1.5">
              <span className="text-xs text-muted-foreground">
                {t("trip.expenses.quickSelect")}:
              </span>
              {quickSuggestions.map((val) => (
                <button
                  key={val}
                  type="button"
                  onClick={() =>
                    setAmountText(formatMinorForInput(val, currencyScale, locale))
                  }
                  className="rounded-full border border-primary/30 bg-primary/10 px-3 py-1 text-xs font-semibold text-primary hover:bg-primary/15"
                >
                  {fmt(val)}
                </button>
              ))}
            </div>
          )}

          {vndWords && (
            <p
              aria-live="polite"
              className="text-xs font-medium text-muted-foreground italic"
            >
              {vndWords}
            </p>
          )}

          {(anomalyWarning || duplicateWarning) && (
            <div className="flex items-start gap-2 rounded-2xl border border-border bg-accent/50 p-3 text-xs text-foreground">
              <AlertTriangle className="h-4 w-4 text-primary shrink-0 mt-0.5" />
              <div className="space-y-1">
                {anomalyWarning && <p>{anomalyWarning}</p>}
                {duplicateWarning && <p>{duplicateWarning}</p>}
              </div>
            </div>
          )}

          {visibility === "GROUP" && (
            <>
              {/* Payer */}
              <div className="space-y-1.5">
                <Label htmlFor="expense-payer">
                  {t("trip.expenses.paidBy")}
                </Label>
                <select
                  id="expense-payer"
                  value={payerId}
                  onChange={(e) => setPayerId(e.target.value)}
                  className="flex h-10 w-full rounded-xl border border-input bg-background px-3 py-2 text-sm text-foreground"
                >
                  {assignableParticipants.map((p) => (
                    <option key={p.id} value={p.id}>
                      {resolveParticipantName(p)}
                    </option>
                  ))}
                </select>
              </div>

              {/* 3 Split Methods */}
              <div className="space-y-2">
                <Label>{t("trip.expenses.editor.splitMethodLabel")}</Label>
                <div className="grid grid-cols-3 gap-2">
                  {(["SHARES", "EXACT", "ITEMIZED"] as ExpenseSplitMethod[]).map(
                    (method) => (
                      <button
                        key={method}
                        type="button"
                        onClick={() => setSplitMethod(method)}
                        className={cn(
                          "rounded-xl border px-3 py-2 text-xs font-semibold transition-colors",
                          splitMethod === method
                            ? "border-primary bg-primary/10 text-primary"
                            : "border-border bg-card text-muted-foreground hover:text-foreground",
                        )}
                      >
                        {t(`trip.expenses.methods.${method}`)}
                      </button>
                    ),
                  )}
                </div>
              </div>

              {/* SHARES */}
              {splitMethod === "SHARES" && (
                <div className="space-y-2.5 rounded-2xl border border-border bg-card p-3.5">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-xs font-semibold text-foreground">
                      {t("trip.expenses.splitWith")} ({selectedIds.length}/
                      {assignableParticipants.length})
                    </span>
                    <button
                      type="button"
                      onClick={() => setUseCustomWeights((v) => !v)}
                      className="text-xs font-medium text-primary hover:underline"
                    >
                      {useCustomWeights
                        ? t("trip.expenses.editor.useEqualShares")
                        : t("trip.expenses.editor.adjustWeights")}
                    </button>
                  </div>

                  <div className="space-y-2">
                    {assignableParticipants.map((p) => {
                      const checked = selectedIds.includes(p.id);
                      return (
                        <div
                          key={p.id}
                          className="flex items-center justify-between gap-2"
                        >
                          <button
                            type="button"
                            onClick={() => toggleSelected(p.id)}
                            className={cn(
                              "flex items-center gap-2 rounded-xl border px-3 py-1.5 text-sm font-medium transition-colors flex-1 text-left",
                              checked
                                ? "border-primary bg-primary/5 text-foreground"
                                : "border-border bg-background text-muted-foreground",
                            )}
                          >
                            <span
                              className={cn(
                                "h-3.5 w-3.5 rounded-sm border flex items-center justify-center text-xs",
                                checked
                                  ? "border-primary bg-primary text-primary-foreground"
                                  : "border-muted-foreground",
                              )}
                            >
                              {checked ? "✓" : ""}
                            </span>
                            <span className="truncate">
                              {resolveParticipantName(p)}
                            </span>
                          </button>

                          {checked && useCustomWeights && (
                            <div className="flex items-center gap-1">
                              <Input
                                type="number"
                                step="0.5"
                                min="0.1"
                                max="20"
                                value={weightsById[p.id] ?? "1"}
                                onChange={(e) =>
                                  setWeightsById((prev) => ({
                                    ...prev,
                                    [p.id]: e.target.value,
                                  }))
                                }
                                className="h-8 w-20 text-xs"
                              />
                              <span className="text-xs text-muted-foreground">
                                {t("trip.expenses.sharesUnit")}
                              </span>
                            </div>
                          )}
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              {/* EXACT */}
              {splitMethod === "EXACT" && (
                <div className="space-y-2 rounded-2xl border border-border bg-card p-3.5">
                  {assignableParticipants.map((p) => (
                    <div
                      key={p.id}
                      className="flex items-center justify-between gap-3"
                    >
                      <span className="text-sm font-medium text-foreground truncate">
                        {resolveParticipantName(p)}
                      </span>
                      <Input
                        inputMode="numeric"
                        value={exactTextsById[p.id] ?? ""}
                        onChange={(e) => {
                          const minor = parseMajorInputToMinor(
                            e.target.value,
                            currencyScale,
                          );
                          setExactTextsById((prev) => ({
                            ...prev,
                            [p.id]:
                              minor > 0
                                ? formatMinorForInput(minor, currencyScale, locale)
                                : "",
                          }));
                        }}
                        placeholder="0"
                        className="w-36 text-right"
                      />
                    </div>
                  ))}
                </div>
              )}

              {/* ITEMIZED */}
              {splitMethod === "ITEMIZED" && (
                <div className="space-y-3 rounded-2xl border border-border bg-card p-3.5">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-semibold text-foreground">
                      {t("trip.expenses.editor.itemsTitle")}
                    </span>
                    <button
                      type="button"
                      onClick={syncTotalFromItems}
                      className="text-xs font-medium text-primary hover:underline"
                    >
                      {t("trip.expenses.editor.syncTotalFromItems")}
                    </button>
                  </div>

                  {itemLines.map((line, idx) => (
                    <div
                      key={line.localId}
                      className="space-y-2 rounded-xl border border-border bg-muted/20 p-2.5"
                    >
                      <div className="flex items-center gap-2">
                        <select
                          value={line.kind}
                          onChange={(e) => {
                            const nextKind = e.target.value as ExpenseItemKind;
                            setItemLines((prev) =>
                              prev.map((l, i) =>
                                i === idx ? { ...l, kind: nextKind } : l,
                              ),
                            );
                          }}
                          className="h-9 rounded-lg border border-input bg-background px-2 text-xs font-medium"
                        >
                          <option value="ITEM">
                            {t("trip.expenses.itemKind.ITEM")}
                          </option>
                          <option value="FEE">
                            {t("trip.expenses.itemKind.FEE")}
                          </option>
                          <option value="DISCOUNT">
                            {t("trip.expenses.itemKind.DISCOUNT")}
                          </option>
                        </select>

                        <Input
                          value={line.label}
                          onChange={(e) => {
                            const val = e.target.value;
                            setItemLines((prev) =>
                              prev.map((l, i) =>
                                i === idx ? { ...l, label: val } : l,
                              ),
                            );
                          }}
                          placeholder={t("trip.expenses.editor.itemNamePlaceholder")}
                          className="h-9 text-xs flex-1"
                        />

                        <Input
                          inputMode="numeric"
                          value={line.amountText}
                          onChange={(e) => {
                            const minor = parseMajorInputToMinor(
                              e.target.value,
                              currencyScale,
                            );
                            const formatted =
                              minor > 0
                                ? formatMinorForInput(minor, currencyScale, locale)
                                : "";
                            setItemLines((prev) =>
                              prev.map((l, i) =>
                                i === idx ? { ...l, amountText: formatted } : l,
                              ),
                            );
                          }}
                          placeholder="0"
                          className="h-9 w-28 text-right text-xs"
                        />

                        {itemLines.length > 1 && (
                          <Button
                            type="button"
                            variant="ghost"
                            size="icon"
                            onClick={() =>
                              setItemLines((prev) =>
                                prev.filter((_, i) => i !== idx),
                              )
                            }
                            className="h-8 w-8 text-muted-foreground hover:text-destructive"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </Button>
                        )}
                      </div>

                      {line.kind === "ITEM" && (
                        <div className="flex flex-wrap gap-1.5">
                          {assignableParticipants.map((p) => {
                            const active = line.selectedParticipantIds.includes(
                              p.id,
                            );
                            return (
                              <button
                                key={p.id}
                                type="button"
                                onClick={() =>
                                  setItemLines((prev) =>
                                    prev.map((l, i) =>
                                      i === idx
                                        ? {
                                            ...l,
                                            selectedParticipantIds: active
                                              ? l.selectedParticipantIds.filter(
                                                  (id) => id !== p.id,
                                                )
                                              : [
                                                  ...l.selectedParticipantIds,
                                                  p.id,
                                                ],
                                          }
                                        : l,
                                    ),
                                  )
                                }
                                className={cn(
                                  "rounded-full border px-2.5 py-0.5 text-xs font-medium",
                                  active
                                    ? "border-primary bg-primary/10 text-primary"
                                    : "border-border bg-background text-muted-foreground",
                                )}
                              >
                                {resolveParticipantName(p)}
                              </button>
                            );
                          })}
                        </div>
                      )}
                    </div>
                  ))}

                  <Button
                    type="button"
                    variant="outline"
                    size="sm"
                    onClick={() =>
                      setItemLines((prev) => [
                        ...prev,
                        {
                          localId: `line-${Date.now()}`,
                          kind: "ITEM",
                          label: "",
                          amountText: "",
                          selectedParticipantIds: assignableParticipants.map(
                            (p) => p.id,
                          ),
                        },
                      ])
                    }
                    className="w-full rounded-xl text-xs"
                  >
                    <Plus className="h-3.5 w-3.5 mr-1" />
                    {t("trip.expenses.editor.addItemLine")}
                  </Button>
                </div>
              )}

              {/* Server Preview */}
              {(preview || previewError) && (
                <div className="rounded-2xl border border-border bg-muted/30 p-3.5 space-y-2">
                  <div className="text-xs font-semibold text-foreground">
                    {t("trip.expenses.editor.previewTitle")}
                  </div>
                  {previewError ? (
                    <p className="text-xs font-medium text-destructive">
                      {previewError}
                    </p>
                  ) : (
                    preview && (
                      <div className="space-y-1.5">
                        {preview.shares.map((s) => (
                          <div
                            key={s.participantId}
                            className="flex items-center justify-between text-xs"
                          >
                            <span className="text-foreground">
                              {resolveParticipantName(
                                participantsById.get(s.participantId),
                              )}
                            </span>
                            <div className="flex items-center gap-1.5">
                              {s.roundingAdjustmentMinor !== 0 && (
                                <Badge
                                  variant="outline"
                                  className="rounded-full text-xs"
                                >
                                  {s.roundingAdjustmentMinor > 0 ? "+" : ""}
                                  {fmt(s.roundingAdjustmentMinor)}{" "}
                                  {t("trip.expenses.roundingShort")}
                                </Badge>
                              )}
                              <span className="font-semibold text-foreground">
                                {fmt(s.shareMinor)}
                              </span>
                            </div>
                          </div>
                        ))}
                      </div>
                    )
                  )}
                </div>
              )}
            </>
          )}

          <div className="space-y-1.5">
            <Label htmlFor="expense-note">
              {t("trip.expenses.editor.noteLabel")}
            </Label>
            <Textarea
              id="expense-note"
              rows={2}
              value={note}
              onChange={(e) => setNote(e.target.value)}
              maxLength={500}
              placeholder={t("trip.expenses.editor.notePlaceholder")}
            />
          </div>

          {preview?.budgetImpact && <ExpenseBudgetCard budget={preview.budgetImpact.projected} currencyScale={currencyScale} projected />}

          {submitError && (
            <p className="text-xs font-medium text-destructive">{submitError}</p>
          )}

          <DialogFooter>
            <Button
              type="button"
              variant="outline"
              onClick={() => onOpenChange(false)}
              className="rounded-xl"
            >
              {t("common.cancel")}
            </Button>
            <Button
              type="submit"
              loading={submitting}
              loadingText={t("common.loading")}
              disabled={
                submitting ||
                amountMinor <= 0
              }
              className="rounded-xl"
            >
              {t("common.save")}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
