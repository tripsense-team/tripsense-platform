"use client";

import Link from "next/link";
import { siteConfig } from "@/config/site";
import { cn } from "@/lib/utils";
import { useAuth } from "@/features/auth";

export interface TripSenseLogoMarkProps {
  className?: string;
}

export function TripSenseLogoMark({ className }: TripSenseLogoMarkProps) {
  return (
    <>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src="/images/tripsense-logo.png"
        alt={siteConfig.name}
        className={cn(
          "h-8 w-8 object-contain shrink-0",
          className,
          "shadow-none dark:hidden",
        )}
      />
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src="/images/tripsense-logo-dark.png"
        alt={siteConfig.name}
        className={cn(
          "h-8 w-8 object-contain shrink-0",
          className,
          "hidden shadow-none dark:block",
        )}
      />
    </>
  );
}

interface LogoProps {
  className?: string;
  iconOnly?: boolean;
  href?: string;
}

export function Logo({ className, iconOnly = false, href }: LogoProps) {
  const { isAuthenticated } = useAuth();

  const targetHref =
    // Signed-in users are redirected away from "/" unless they ask for the home page.
    href ?? (isAuthenticated ? "/?home=1" : "/");

  return (
    <Link
      href={targetHref}
      className={cn(
        "inline-flex items-center gap-2.5 text-section-title text-foreground hover:opacity-95 transition-opacity",
        className,
      )}
    >
      <TripSenseLogoMark className="h-8 w-8" />
      {!iconOnly && <span>{siteConfig.name}</span>}
    </Link>
  );
}
