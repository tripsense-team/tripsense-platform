"use client";

import { ExternalLink } from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";
import { useTranslation } from "@/i18n";
import type { SocialPost } from "../types";
import { canShareOnFacebook, facebookShareUrl } from "../utils/facebook-share";

interface Props {
  post?: SocialPost;
  pending: boolean;
  ready: boolean;
  onPublish: () => Promise<SocialPost | undefined>;
}

export function FacebookComposerAction({ post, pending, ready, onPublish }: Props) {
  const { t } = useTranslation();
  const available = canShareOnFacebook();
  const href = post && facebookShareUrl(post);
  const label = (
    <>
      <ExternalLink className="size-4" aria-hidden="true" />
      {t("social.shareOnFacebook")}
    </>
  );
  const style = "w-full rounded-full border-chart-2/50 bg-chart-2/10 text-foreground hover:bg-chart-2/20 sm:w-auto [&_svg]:text-chart-2";

  if (href) {
    return (
      <Button asChild variant="outline" className={style}>
        <a href={href} target="_blank" rel="noopener noreferrer">{label}</a>
      </Button>
    );
  }

  async function publishAndOpen() {
    const created = await onPublish();
    const url = created && facebookShareUrl(created);
    if (!url) return;

    // A same-tab navigation after the request avoids asynchronous popup blocking.
    const link = document.createElement("a");
    link.href = url;
    link.rel = "noreferrer";
    link.click();
  }

  return (
    <Dialog>
      <DialogTrigger asChild>
        <Button
          type="button"
          variant="outline"
          disabled={pending || (available && (!ready || !!post))}
          className={style}
        >
          {label}
        </Button>
      </DialogTrigger>
      <DialogContent className="max-w-[min(28rem,calc(100vw-2rem))] rounded-2xl">
        <DialogHeader>
          <DialogTitle className="pr-8">{t("social.shareOnFacebook")}</DialogTitle>
          <DialogDescription>
            {available ? t("social.facebookConfirmDescription") : t("social.facebookLocalNotice")}
          </DialogDescription>
        </DialogHeader>
        <DialogFooter className="flex-wrap gap-2">
          <DialogClose asChild>
            <Button type="button" variant="outline">
              {available ? t("common.cancel") : t("common.close")}
            </Button>
          </DialogClose>
          {available && (
            <DialogClose asChild>
              <Button
                type="button"
                disabled={pending || !ready}
                className="h-auto whitespace-normal py-2"
                onClick={publishAndOpen}
              >
                {t("social.facebookConfirm")}
              </Button>
            </DialogClose>
          )}
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
