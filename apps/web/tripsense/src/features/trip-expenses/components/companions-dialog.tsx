"use client";

import * as React from "react";
import { Plus, Trash2, UserPlus, Users } from "lucide-react";
import { toast } from "sonner";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { useTranslation } from "@/i18n";
import { cn } from "@/lib/utils";
import type {
  CreateParticipantPayload,
  ExpenseParticipantDto,
  ParticipantAgeGroup,
  UpdateParticipantPayload,
} from "../types";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";

export interface CompanionsDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  participants: ExpenseParticipantDto[];
  myParticipantId: string | null;
  isOwner: boolean;
  currentUserId: string | null;
  editable: boolean;
  currency: string;
  currencyScale: number;
  resolveParticipantName: (participant: ExpenseParticipantDto) => string;
  onCreateGuest: (payload: CreateParticipantPayload) => Promise<unknown>;
  onUpdateParticipant: (params: {
    participantId: string;
    payload: UpdateParticipantPayload;
  }) => Promise<unknown>;
  onDeleteGuest: (participantId: string) => Promise<unknown>;
}

export function CompanionsDialog({
  open,
  onOpenChange,
  participants,
  myParticipantId,
  isOwner,
  currentUserId,
  editable,
  currency,
  currencyScale,
  resolveParticipantName,
  onCreateGuest,
  onUpdateParticipant,
  onDeleteGuest,
}: CompanionsDialogProps) {
  const { t, locale } = useTranslation();

  const activeRepresentatives = React.useMemo(
    () =>
      participants.filter(
        (p) =>
          p.kind === "MEMBER" &&
          p.status === "ACTIVE" &&
          p.settleViaParticipantId === null,
      ),
    [participants],
  );

  const [displayName, setDisplayName] = React.useState("");
  const [ageGroup, setAgeGroup] = React.useState<ParticipantAgeGroup>("SENIOR");
  const [defaultWeight, setDefaultWeight] = React.useState("1");
  const [settleViaId, setSettleViaId] = React.useState<string>(() => {
    const myNode = participants.find((p) => p.id === myParticipantId);
    return (
      myNode?.settleViaParticipantId ??
      myParticipantId ??
      activeRepresentatives[0]?.id ??
      ""
    );
  });
  const [submitting, setSubmitting] = React.useState(false);
  const [formError, setFormError] = React.useState<string | null>(null);

  const handleAddCompanion = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!displayName.trim()) return;
    setSubmitting(true);
    setFormError(null);
    try {
      await onCreateGuest({
        displayName: displayName.trim(),
        ageGroup,
        defaultWeight: defaultWeight.trim() || "1",
        settleViaParticipantId: settleViaId || undefined,
      });
      setDisplayName("");
      setDefaultWeight("1");
      toast.success(t("trip.expenses.companions.addedToast"));
    } catch (err) {
      setFormError(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    } finally {
      setSubmitting(false);
    }
  };

  const handleQuickWeightChange = async (
    participant: ExpenseParticipantDto,
    nextWeight: string,
  ) => {
    try {
      await onUpdateParticipant({
        participantId: participant.id,
        payload: { defaultWeight: nextWeight },
      });
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const handleSettleViaChange = async (
    participant: ExpenseParticipantDto,
    nextVia: string,
  ) => {
    try {
      await onUpdateParticipant({
        participantId: participant.id,
        payload:
          nextVia === ""
            ? { clearSettleVia: true }
            : { settleViaParticipantId: nextVia },
      });
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const handleDelete = async (participantId: string) => {
    try {
      await onDeleteGuest(participantId);
      toast.success(t("trip.expenses.companions.deletedToast"));
    } catch (err) {
      toast.error(
        resolveExpenseErrorMessage(err, t, { currency, currencyScale, locale }),
      );
    }
  };

  const activeParticipants = participants.filter((p) => p.status === "ACTIVE");

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-lg max-h-[88vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2">
            <Users className="h-5 w-5 text-primary" />
            {t("trip.expenses.companions.title")}
          </DialogTitle>
          <DialogDescription>
            {t("trip.expenses.companions.subtitle")}
          </DialogDescription>
        </DialogHeader>

        {editable && (
          <form
            onSubmit={handleAddCompanion}
            className="space-y-3 rounded-2xl border border-border bg-muted/30 p-4"
          >
            <div className="flex items-center gap-2 text-sm font-semibold text-foreground">
              <UserPlus className="h-4 w-4 text-primary" />
              {t("trip.expenses.companions.addSection")}
            </div>

            <div className="space-y-1.5">
              <Label htmlFor="companion-name">
                {t("trip.expenses.companions.nameLabel")}
              </Label>
              <Input
                id="companion-name"
                value={displayName}
                onChange={(e) => setDisplayName(e.target.value)}
                placeholder={t("trip.expenses.companions.namePlaceholder")}
                maxLength={80}
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div className="space-y-1.5">
                <Label>{t("trip.expenses.companions.ageGroupLabel")}</Label>
                <div className="flex flex-wrap gap-1.5">
                  {(["SENIOR", "CHILD", "ADULT"] as ParticipantAgeGroup[]).map(
                    (group) => (
                      <button
                        key={group}
                        type="button"
                        onClick={() => setAgeGroup(group)}
                        className={cn(
                          "rounded-full border px-3 py-1 text-xs font-medium transition-colors",
                          ageGroup === group
                            ? "border-primary bg-primary/10 text-primary"
                            : "border-border bg-background text-muted-foreground hover:text-foreground",
                        )}
                      >
                        {t(`trip.expenses.companions.ageGroup.${group}`)}
                      </button>
                    ),
                  )}
                </div>
              </div>

              <div className="space-y-1.5">
                <Label htmlFor="companion-weight">
                  {t("trip.expenses.companions.weightLabel")}
                </Label>
                <div className="flex items-center gap-2">
                  <Input
                    id="companion-weight"
                    type="number"
                    step="0.5"
                    min="0.1"
                    max="10"
                    value={defaultWeight}
                    onChange={(e) => setDefaultWeight(e.target.value)}
                    className="w-24"
                  />
                  {ageGroup === "CHILD" && defaultWeight !== "0.5" && (
                    <button
                      type="button"
                      onClick={() => setDefaultWeight("0.5")}
                      className="rounded-full border border-primary/30 bg-primary/10 px-2.5 py-1 text-xs font-medium text-primary hover:bg-primary/15"
                    >
                      {t("trip.expenses.companions.suggestHalfShare")}
                    </button>
                  )}
                </div>
              </div>
            </div>

            <div className="space-y-1.5">
              <Label htmlFor="companion-via">
                {t("trip.expenses.companions.settleViaLabel")}
              </Label>
              <select
                id="companion-via"
                value={settleViaId}
                onChange={(e) => setSettleViaId(e.target.value)}
                className="flex h-10 w-full rounded-xl border border-input bg-background px-3 py-2 text-sm text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              >
                {activeRepresentatives.map((rep) => (
                  <option key={rep.id} value={rep.id}>
                    {resolveParticipantName(rep)}
                  </option>
                ))}
              </select>
            </div>

            {formError && (
              <p className="text-xs font-medium text-destructive">{formError}</p>
            )}

            <Button
              type="submit"
              size="sm"
              disabled={submitting || !displayName.trim()}
              className="w-full rounded-xl"
            >
              <Plus className="h-4 w-4 mr-1.5" />
              {t("trip.expenses.companions.addButton")}
            </Button>
          </form>
        )}

        <div className="space-y-2.5">
          <div className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
            {t("trip.expenses.companions.currentList")} ({activeParticipants.length})
          </div>

          {activeParticipants.map((p) => {
            const canEdit =
              editable &&
              (isOwner ||
                (p.kind === "GUEST" && p.managedByUserId === currentUserId) ||
                (p.kind === "MEMBER" && p.userId === currentUserId));
            const hasDependents = activeParticipants.some(
              (other) => other.settleViaParticipantId === p.id,
            );

            return (
              <div
                key={p.id}
                className="flex flex-col gap-2 rounded-2xl border border-border bg-card p-3"
              >
                <div className="flex items-center justify-between gap-2">
                  <div className="flex items-center gap-2 min-w-0">
                    <span className="font-semibold text-sm text-foreground truncate">
                      {resolveParticipantName(p)}
                    </span>
                    {p.kind === "GUEST" && (
                      <Badge variant="secondary" className="rounded-full text-xs">
                        {t("trip.expenses.companions.guestBadge")}
                      </Badge>
                    )}
                    {p.ageGroup && p.ageGroup !== "ADULT" && (
                      <Badge variant="outline" className="rounded-full text-xs">
                        {t(`trip.expenses.companions.ageGroup.${p.ageGroup}`)}
                      </Badge>
                    )}
                  </div>

                  {canEdit && p.kind === "GUEST" && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon"
                      onClick={() => handleDelete(p.id)}
                      aria-label={t("common.delete")}
                      className="h-8 w-8 text-muted-foreground hover:text-destructive"
                    >
                      <Trash2 className="h-4 w-4" />
                    </Button>
                  )}
                </div>

                <div className="flex flex-wrap items-center gap-2 text-xs text-muted-foreground">
                  <span>{t("trip.expenses.companions.defaultShares")}:</span>
                  {canEdit ? (
                    <div className="flex items-center gap-1">
                      {["0.5", "1", "1.5", "2"].map((w) => (
                        <button
                          key={w}
                          type="button"
                          onClick={() => handleQuickWeightChange(p, w)}
                          className={cn(
                            "rounded-lg border px-2 py-0.5 text-xs font-medium",
                            p.defaultWeight === w
                              ? "border-primary bg-primary/10 text-primary"
                              : "border-border bg-background text-muted-foreground hover:text-foreground",
                          )}
                        >
                          {w}
                        </button>
                      ))}
                    </div>
                  ) : (
                    <span className="font-semibold text-foreground">
                      {p.defaultWeight}
                    </span>
                  )}

                  {canEdit && (!hasDependents || p.kind === "GUEST") && (
                    <div className="flex items-center gap-1.5 ml-auto">
                      <span>{t("trip.expenses.companions.settlesViaShort")}:</span>
                      <select
                        value={p.settleViaParticipantId ?? ""}
                        onChange={(e) => handleSettleViaChange(p, e.target.value)}
                        className="rounded-lg border border-input bg-background px-2 py-1 text-xs text-foreground"
                      >
                        {p.kind === "MEMBER" && (
                          <option value="">
                            {t("trip.expenses.companions.selfSettle")}
                          </option>
                        )}
                        {activeRepresentatives
                          .filter((rep) => rep.id !== p.id)
                          .map((rep) => (
                            <option key={rep.id} value={rep.id}>
                              {resolveParticipantName(rep)}
                            </option>
                          ))}
                      </select>
                    </div>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      </DialogContent>
    </Dialog>
  );
}
