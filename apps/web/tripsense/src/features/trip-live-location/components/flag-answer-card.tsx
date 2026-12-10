"use client";

import { Check } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useTranslation } from "@/i18n";
import type { FlagAnswer } from "../types";

interface FlagAnswerCardProps {
  answer: FlagAnswer;
  question: string;
  busy: boolean;
  onAnswer: (going: boolean) => void;
}

/** Asks once whether you are coming to the flag; afterwards lets you change your mind. */
export function FlagAnswerCard({ answer, question, busy, onAnswer }: FlagAnswerCardProps) {
  const { t } = useTranslation();

  if (answer !== "pending") {
    const going = answer === "going";
    return (
      <Button
        size="sm"
        variant="ghost"
        className="w-full gap-1.5"
        disabled={busy}
        onClick={() => onAnswer(!going)}
      >
        {going && <Check aria-hidden className="size-3.5 text-primary" />}
        {t(going ? "trip.liveLocation.answer.stop" : "trip.liveLocation.answer.join")}
      </Button>
    );
  }

  return (
    <div role="group" aria-label={question} className="space-y-2 rounded-xl border border-primary p-3">
      <p className="text-sm font-semibold">{question}</p>
      <div className="grid grid-cols-2 gap-2">
        <Button size="sm" variant="outline" disabled={busy} onClick={() => onAnswer(false)}>
          {t("trip.liveLocation.answer.no")}
        </Button>
        <Button size="sm" disabled={busy} onClick={() => onAnswer(true)}>
          {t("trip.liveLocation.answer.yes")}
        </Button>
      </div>
    </div>
  );
}
