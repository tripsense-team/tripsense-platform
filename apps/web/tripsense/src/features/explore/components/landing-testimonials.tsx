"use client";

import { Heart, MessageCircle } from "lucide-react";
import { Card } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { useTranslation } from "@/i18n";
import type { SocialPost } from "@/features/social-post/types";

interface LandingTestimonialsProps {
  posts?: SocialPost[];
}

/** Shows real public community posts. Renders nothing when there are none. */
export function LandingTestimonials({ posts = [] }: LandingTestimonialsProps) {
  const { t } = useTranslation();
  const items = posts.filter((post) => post.content?.trim()).slice(0, 3);

  if (items.length === 0) return null;

  return (
    <section className="py-16 md:py-24 bg-accent/30 border-t border-border/50">
      <div className="container max-w-7xl mx-auto px-4 sm:px-6 space-y-12">
        <div className="text-center max-w-2xl mx-auto space-y-4">
          <Badge
            variant="outline"
            className="px-3.5 py-1 text-xs font-semibold rounded-full border-border"
          >
            {t("landing.testimonials.badge")}
          </Badge>
          <h2 className="text-balance text-3xl sm:text-5xl font-bold tracking-tight text-foreground">
            {t("landing.testimonials.title")}
          </h2>
          <p className="text-pretty text-base text-muted-foreground">
            {t("landing.testimonials.subtitle")}
          </p>
        </div>

        <div className="flex flex-wrap justify-center gap-6">
          {items.map((post) => (
            <Card
              key={post.id}
              className="w-full md:w-[calc((100%-3rem)/3)] p-6 rounded-2xl border border-border bg-card shadow-2xs space-y-4 flex flex-col justify-between"
            >
              <p className="text-pretty text-sm text-foreground/90 leading-relaxed line-clamp-6 whitespace-pre-line">
                {post.content}
              </p>

              <div className="flex items-center gap-3 pt-3 border-t border-border/60">
                <Avatar className="h-10 w-10 shrink-0">
                  <AvatarImage src={post.author.avatar} alt={post.author.name} />
                  <AvatarFallback>{post.author.name?.charAt(0)}</AvatarFallback>
                </Avatar>
                <h3 className="min-w-0 flex-1 truncate font-bold text-sm text-foreground">
                  {post.author.name}
                </h3>
                <span className="flex items-center gap-1 text-xs text-muted-foreground">
                  <Heart className="h-3.5 w-3.5" aria-hidden />
                  {post.likeCount}
                </span>
                <span className="flex items-center gap-1 text-xs text-muted-foreground">
                  <MessageCircle className="h-3.5 w-3.5" aria-hidden />
                  {post.commentCount}
                </span>
              </div>
            </Card>
          ))}
        </div>
      </div>
    </section>
  );
}
