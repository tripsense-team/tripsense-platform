"use client";

import * as React from "react";
import { useInfiniteQuery, useQueryClient } from "@tanstack/react-query";
import { MessageCircle, Pencil, Send, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Textarea } from "@/components/ui/textarea";
import { useTranslation } from "@/i18n";
import { tripExpensesApi } from "../services/trip-expenses-api";
import { resolveExpenseErrorMessage } from "../utils/error-mapper";
import type { ExpenseComment, ExpenseCommentEvent } from "../types";

export function ExpenseCommentThread({ tripId, expenseId = null, count = 0, readOnly = false, defaultOpen = false }: {
  tripId: string; expenseId?: string | null; count?: number; readOnly?: boolean; defaultOpen?: boolean;
}) {
  const { t, locale } = useTranslation();
  const client = useQueryClient();
  const [open, setOpen] = React.useState(defaultOpen);
  const [content, setContent] = React.useState("");
  const [editing, setEditing] = React.useState<ExpenseComment | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [busy, setBusy] = React.useState(false);
  const request = React.useRef<{ content: string; id: string } | null>(null);
  const key = React.useMemo(() => ["trip-expense-comments", tripId, expenseId] as const, [tripId, expenseId]);
  const query = useInfiniteQuery({
    queryKey: key, enabled: open,
    queryFn: ({ pageParam }) => tripExpensesApi.comments(tripId, expenseId, pageParam),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: (page) => page.nextCursor ?? undefined,
  });
  const refresh = React.useCallback(() => {
    void client.invalidateQueries({ queryKey: key });
    void client.invalidateQueries({ queryKey: ["trip-expenses", tripId, expenseId ? "list" : "overview"] });
  }, [client, key, tripId, expenseId]);
  React.useEffect(() => {
    const changed = (raw: Event) => {
      const event = (raw as CustomEvent<ExpenseCommentEvent>).detail;
      if (event?.tripId === tripId && event.expenseId === expenseId) void client.invalidateQueries({ queryKey: key });
    };
    const resync = () => { if (open) void client.invalidateQueries({ queryKey: key }); };
    window.addEventListener("tripsense:expense-comment", changed);
    window.addEventListener("tripsense:trip-engagement-resync", resync);
    return () => {
      window.removeEventListener("tripsense:expense-comment", changed);
      window.removeEventListener("tripsense:trip-engagement-resync", resync);
    };
  }, [tripId, expenseId, client, key, open]);

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    const text = content.trim();
    if (!text || busy) return;
    setBusy(true); setError(null);
    try {
      if (editing) await tripExpensesApi.updateComment(tripId, editing.id, editing.version, text);
      else {
        if (request.current?.content !== text) request.current = { content: text, id: crypto.randomUUID() };
        await tripExpensesApi.createComment(tripId, expenseId, text, request.current.id);
      }
      request.current = null; setContent(""); setEditing(null); refresh();
    } catch (err) { setError(resolveExpenseErrorMessage(err, t, { locale })); }
    finally { setBusy(false); }
  };

  return (
    <section className="mt-3 border-t border-border/60 pt-3">
      <button type="button" onClick={() => setOpen(!open)} aria-expanded={open} className="flex items-center gap-2 text-xs font-semibold text-muted-foreground hover:text-foreground">
        <MessageCircle className="size-3.5" />{t(expenseId ? "trip.expenses.comments.title" : "trip.expenses.comments.general")} <span className="tabular-nums">{count}</span>
      </button>
      {open && <div className="mt-3 space-y-3">
        {query.isLoading && <p className="text-xs text-muted-foreground" role="status">{t("common.loading")}</p>}
        {query.error && <div className="text-xs text-destructive"><p>{resolveExpenseErrorMessage(query.error, t, { locale })}</p><Button type="button" variant="ghost" size="sm" onClick={() => void query.refetch()}>{t("common.retry")}</Button></div>}
        {!query.isLoading && query.data?.pages.every(p => p.items.length === 0) && <p className="text-xs text-muted-foreground">{t("trip.expenses.comments.empty")}</p>}
        {query.data?.pages.flatMap(p => p.items).map(comment => <article key={comment.id} className="rounded-xl bg-muted/35 p-3">
          <div className="flex items-start justify-between gap-2">
            <div className="min-w-0"><Avatar className="mr-2 inline-flex size-6 align-middle"><AvatarImage src={comment.author.avatarUrl ?? undefined} /><AvatarFallback>{(comment.author.displayName || t("trip.expenses.memberFallback")).slice(0, 1)}</AvatarFallback></Avatar><span className="text-xs font-semibold">{comment.author.displayName || t("trip.expenses.memberFallback")}</span>
              <span className="ml-2 text-[11px] text-muted-foreground">{new Intl.DateTimeFormat(locale === "vi" ? "vi-VN" : "en-US", { dateStyle: "short", timeStyle: "short" }).format(new Date(comment.createdAt))}{comment.editedAt ? ` · ${t("trip.expenses.comments.edited")}` : ""}</span>
            </div>
            {!readOnly && !comment.deleted && <div className="flex shrink-0 gap-1">
              {comment.canEdit && <Button type="button" size="icon" variant="ghost" className="size-7" disabled={busy} aria-label={t("common.edit")} onClick={() => {setEditing(comment);setContent(comment.content ?? "");}}><Pencil className="size-3" /></Button>}
              {comment.canDelete && <Button type="button" size="icon" variant="ghost" className="size-7" disabled={busy} aria-label={t("common.delete")} onClick={async () => {
                setBusy(true); setError(null);
                try { await tripExpensesApi.deleteComment(tripId, comment.id, comment.version); refresh(); }
                catch (err) {setError(resolveExpenseErrorMessage(err, t, { locale }));}
                finally {setBusy(false);}
              }}><Trash2 className="size-3" /></Button>}
            </div>}
          </div>
          <p className="mt-1 whitespace-pre-wrap break-words text-sm">{comment.deleted ? t("trip.expenses.comments.deleted") : comment.content}</p>
        </article>)}
        {query.hasNextPage && <Button type="button" variant="ghost" size="sm" disabled={query.isFetchingNextPage} onClick={() => void query.fetchNextPage()}>{t("trip.expenses.comments.more")}</Button>}
        {!readOnly && <form onSubmit={submit} className="space-y-2">
          <Textarea value={content} onChange={e => setContent(e.target.value)} maxLength={1000} rows={2} disabled={busy} placeholder={t("trip.expenses.comments.placeholder")} aria-label={t("trip.expenses.comments.title")} />
          <div className="flex items-center justify-between gap-2"><span className="text-[11px] text-muted-foreground">{content.length}/1000</span><div className="flex gap-2">
            {editing && <Button type="button" variant="ghost" size="sm" disabled={busy} onClick={() => {setEditing(null);setContent("");}}>{t("common.cancel")}</Button>}
            <Button type="submit" size="sm" disabled={busy || !content.trim()} className="rounded-full"><Send className="mr-1.5 size-3" />{t(editing ? "common.save" : "trip.expenses.comments.send")}</Button>
          </div></div>
        </form>}
        {readOnly && <p className="text-xs text-muted-foreground">{t("trip.expenses.comments.readOnly")}</p>}
        {error && <p role="alert" className="text-xs text-destructive">{error}</p>}
      </div>}
    </section>
  );
}
