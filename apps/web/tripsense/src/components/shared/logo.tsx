"use client";

import Link from "next/link";
import { siteConfig } from "@/config/site";
import { cn } from "@/lib/utils";
import { useAuth, isUserAdmin } from "@/features/auth";

export interface TripSenseLogoMarkProps {
  className?: string;
}

export function TripSenseLogoMark({ className }: TripSenseLogoMarkProps) {
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img
      src="/images/tripsense-logo.svg"
      alt={siteConfig.name}
      className={cn(
        "h-8 w-8 rounded-xl object-contain shrink-0 shadow-xs",
        className,
      )}
    />
  );
}

interface LogoProps {
  className?: string;
  iconOnly?: boolean;
  href?: string;
}

export function Logo({ className, iconOnly = false, href }: LogoProps) {
  const { isAuthenticated, user } = useAuth();

  const targetHref =
    href ??
    (isAuthenticated
      ? isUserAdmin(user)
        ? "/admin"
        : "/explore"
      : "/");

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
