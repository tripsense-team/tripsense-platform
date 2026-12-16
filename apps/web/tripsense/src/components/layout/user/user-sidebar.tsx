"use client";

import * as React from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Search,
  Heart,
  FolderBookmark,
  Sparkles,
  Settings,
  Database,
  LucideIcon,
  MessageSquareQuote,
  MessageSquare,
  MoreHorizontal,
  User,
  LogOut,
  Store,
  CalendarCheck,
  CalendarDays,
  Utensils,
  BarChart3,
  Compass,
} from "lucide-react";
import { cn } from "@/lib/utils";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";

import { SidebarCollapseButton } from "@/components/layout/shared/sidebar-collapse-button";
import {
  Tooltip,
  TooltipContent,
  TooltipTrigger,
} from "@/components/ui/tooltip";
import { UserRole, LogoutModal, useAuthStore, isUserPartner } from "@/features/auth";
import { resolveUserDisplayName, getDisplayInitials } from "@/features/auth/utils/user-display";
import { useUserProfile } from "@/features/profile";
import { useChatUnreadCount } from "@/features/chat";
import { useBookingActivitySummary } from "@/features/reservations";
import { useTranslation } from "@/i18n";
import { toggleAiDrawer, useAiDrawerStore } from "@/stores/use-ai-drawer-store";

export interface NavItemDef {
  key: string;
  fallbackTitle: string;
  href: string;
  icon: LucideIcon;
  badge?: string;
  adminOnly?: boolean;
}

const mainNavDefs: NavItemDef[] = [
  {
    key: "nav.places",
    fallbackTitle: "Places & Map",
    href: "/places",
    icon: Search,
  },
  {
    key: "nav.community",
    fallbackTitle: "Community",
    href: "/community",
    icon: MessageSquareQuote,
  },
  {
    key: "nav.chat",
    fallbackTitle: "Chat & Messages",
    href: "/chat",
    icon: MessageSquare,
  },
  {
    key: "nav.trips",
    fallbackTitle: "My Trips",
    href: "/trips",
    icon: FolderBookmark,
  },
  {
    key: "nav.servicesMarketplace",
    fallbackTitle: "Dịch vụ & Đặt chỗ",
    href: "/services",
    icon: Compass,
  },
  {
    key: "nav.myReservations",
    fallbackTitle: "Reservations",
    href: "/reservations",
    icon: CalendarCheck,
  },
  {
    key: "nav.savedPlaces",
    fallbackTitle: "Saved Places",
    href: "/saved",
    icon: Heart,
  },
  {
    key: "nav.aiPlanner",
    fallbackTitle: "AI Planner",
    href: "/ai-planner",
    icon: Sparkles,
    badge: "AI",
  },
];

const secondaryNavDefs: NavItemDef[] = [
  {
    key: "nav.dataEnrichment",
    fallbackTitle: "Data Enrichment",
    href: "/admin/settings",
    icon: Database,
    adminOnly: true,
  },
];

export interface UserSidebarProps {
  collapsed?: boolean;
  onToggleCollapse?: () => void;
  disableTransition?: boolean;
  className?: string;
}

export function UserSidebar({
  collapsed: externalCollapsed,
  onToggleCollapse: externalToggleCollapse,
  disableTransition = false,
  className,
}: UserSidebarProps) {
  const [internalCollapsed, setInternalCollapsed] = React.useState(false);
  const collapsed =
    externalCollapsed !== undefined ? externalCollapsed : internalCollapsed;
  const onToggleCollapse =
    externalToggleCollapse ?? (() => setInternalCollapsed((prev) => !prev));

  const pathname = usePathname();
  const { t } = useTranslation();
  const isAuthenticated = useAuthStore((state) => state.isAuthenticated);
  const user = useAuthStore((state) => state.user);
  const { data: userProfile } = useUserProfile(
    isAuthenticated && user?.id ? user.id : "",
  );
  const displayAvatar = userProfile?.avatarUrl || user?.avatar;
  const resolvedDisplayName = resolveUserDisplayName(
    { displayName: userProfile?.displayName, name: user?.name },
    t("common.guestUser"),
  );
  const displayInitials = getDisplayInitials(
    { displayName: userProfile?.displayName, name: user?.name },
    "U",
  );
  const [tripCount, setTripCount] = React.useState<number | null>(null);
  const { unreadConversationsCount } = useChatUnreadCount();
  const { userBadgeCount, partnerPendingCount } = useBookingActivitySummary({
    includePartner: isAuthenticated && isUserPartner(user),
    includePendingOffers: isAuthenticated,
  });
  const [logoutModalOpen, setLogoutModalOpen] = React.useState(false);
  const isDrawerOpen = useAiDrawerStore((state) => state.isOpen);
  const showTooltips = collapsed && !isDrawerOpen;

  React.useEffect(() => {
    function handleTripCountChanged(event: Event) {
      const count = (event as CustomEvent<number>).detail;
      if (typeof count === "number") {
        setTripCount(count);
      }
    }

    window.addEventListener(
      "trip-management:count-changed",
      handleTripCountChanged,
    );

    return () => {
      window.removeEventListener(
        "trip-management:count-changed",
        handleTripCountChanged,
      );
    };
  }, []);

  return (
    <>
      <aside
        className={cn(
          "relative z-50 flex flex-col border-r border-border bg-sidebar text-sidebar-foreground shrink-0 hidden md:flex h-full overflow-hidden select-none",
          disableTransition
            ? "transition-none"
            : "transition-[width] duration-300 ease-in-out will-change-[width]",
          collapsed ? "w-16" : "w-64",
          className,
        )}
      >
        {/* Main Navigation Items */}
        <div
          className={cn(
            "flex-1 overflow-y-auto py-5 space-y-6 min-h-0 scrollbar-none",
            collapsed ? "px-0" : "px-3",
          )}
        >
          <div>
            <nav className="w-full space-y-2.5">
              {mainNavDefs.map((item) => {
                const Icon = item.icon;
                const isAi = item.href === "/ai-planner";
                const isServices = item.href === "/services";
                const isAiActive = isAi && isDrawerOpen;
                const isActive =
                  pathname === item.href ||
                  pathname?.startsWith(`${item.href}/`) ||
                  (isServices &&
                    (pathname === "/hotels" || pathname?.startsWith("/hotels/"))) ||
                  isAiActive;
                const isChat = item.href === "/chat";
                const isReservations = item.href === "/reservations";
                const alertCount = isChat
                  ? unreadConversationsCount
                  : isReservations
                    ? userBadgeCount
                    : 0;
                const badge =
                  item.href === "/trips" &&
                    isAuthenticated &&
                    tripCount !== null
                    ? String(tripCount)
                    : item.badge;
                const rawTitle = t(item.key);
                const title =
                  rawTitle && rawTitle !== item.key
                    ? rawTitle
                    : item.fallbackTitle;

                const linkElement = (
                  <Link
                    key={item.href}
                    href={item.href}
                    data-ai-trigger={isAi ? "true" : undefined}
                    data-ai-v2-trigger={isAi ? "true" : undefined}
                    onClick={
                      isAi
                        ? (e) => {
                          e.preventDefault();
                          toggleAiDrawer();
                        }
                        : undefined
                    }
                    className={cn(
                      "flex items-center rounded-full text-[14px] transition-colors duration-150 group relative overflow-hidden",
                      isActive
                        ? "bg-neutral-200/90 text-neutral-950 font-semibold shadow-2xs dark:bg-neutral-800 dark:text-neutral-100"
                        : "text-neutral-900 hover:bg-neutral-200/70 hover:text-black dark:text-neutral-100 dark:hover:bg-neutral-800 dark:hover:text-white font-medium",
                      collapsed
                        ? "h-10 w-10 justify-center p-0 mx-auto"
                        : "h-10 w-full px-0",
                    )}
                  >
                    <div className="relative flex items-center justify-center shrink-0 w-10 h-10">
                      <Icon
                        className={cn(
                          "h-5 w-5 shrink-0 transition-transform group-hover:scale-105",
                          isActive
                            ? "text-neutral-950 dark:text-neutral-100"
                            : "text-neutral-900 group-hover:text-black dark:text-neutral-100 dark:group-hover:text-white",
                        )}
                      />
                      {collapsed && alertCount > 0 && (
                        <span
                          aria-label={`${alertCount} new`}
                          className="absolute -top-1 -right-1 flex h-4 min-w-[16px] px-1 items-center justify-center rounded-full bg-rose-500 text-white text-micro font-bold shadow-xs leading-none"
                        >
                          {alertCount > 9 ? "9+" : alertCount}
                        </span>
                      )}
                    </div>

                    {!collapsed && (
                      <div className="flex-1 flex items-center justify-between min-w-0 overflow-hidden whitespace-nowrap pr-3">
                        <span className="truncate">{title}</span>
                        {alertCount > 0 ? (
                          <span
                            aria-label={`${alertCount} new`}
                            className="ml-auto inline-flex items-center justify-center min-w-[18px] h-4.5 px-1.5 rounded-full bg-rose-500 text-white text-micro font-bold shadow-xs leading-none"
                          >
                            {alertCount > 99 ? "99+" : alertCount}
                          </span>
                        ) : badge ? (
                          <span
                            className={cn(
                              "text-micro px-1.5 py-0.5 rounded-full font-bold shrink-0 ml-auto",
                              badge === "AI"
                                ? "bg-primary/10 text-primary border border-primary/20"
                                : "bg-muted text-muted-foreground",
                            )}
                          >
                            {badge}
                          </span>
                        ) : null}
                      </div>
                    )}
                  </Link>
                );

                return (
                  <Tooltip key={item.href} open={showTooltips ? undefined : false}>
                    <TooltipTrigger asChild>{linkElement}</TooltipTrigger>
                    {showTooltips && (
                      <TooltipContent side="right" sideOffset={12}>
                        <div className="flex items-center gap-1.5">
                          <span>{title}</span>
                          {alertCount > 0 ? (
                            <span className="text-micro px-1.5 py-0.5 rounded-full font-bold bg-rose-500 text-white">
                              {alertCount}
                            </span>
                          ) : (
                            badge && (
                              <span className="text-micro px-1.5 py-0.5 rounded-full font-bold bg-muted/40">
                                {badge}
                              </span>
                            )
                          )}
                        </div>
                      </TooltipContent>
                    )}
                  </Tooltip>
                );
              })}
            </nav>

            {/* Create Trip Action */}
            <div
              className={cn(
                "h-20 pt-6 pb-2 transition-all duration-300 ease-in-out",
                collapsed
                  ? "overflow-hidden opacity-0 pointer-events-none h-0 p-0"
                  : "overflow-visible opacity-100",
              )}
            >
              <Button
                asChild
                variant="secondary"
                className="h-10 w-full rounded-full border border-border/50 bg-secondary text-secondary-foreground shadow-2xs hover:bg-accent font-semibold text-[13px]"
              >
                <Link
                  href="/trips/new"
                  className="flex h-full w-full items-center justify-center text-center"
                >
                  {t("nav.createTrip")}
                </Link>
              </Button>
            </div>
          </div>

          {/* Dedicated Partner Section */}
          {isAuthenticated && (
            <div>
              {!collapsed && (
                <div className="px-3.5 flex items-center justify-between mb-2">
                  <h4 className="text-overline text-muted-foreground uppercase font-bold tracking-wider">
                    {isUserPartner(user) ? t("nav.partnerSection") : t("nav.partnershipSection")}
                  </h4>
                  {isUserPartner(user) && (
                    <span className="text-micro uppercase font-bold px-1.5 py-0.2 rounded bg-amber-500/10 text-amber-600 dark:text-amber-400 border border-amber-500/20">
                      {t("nav.partnerSection")}
                    </span>
                  )}
                </div>
              )}
              <nav className={cn("space-y-0.5 w-full", collapsed && "flex flex-col items-center")}>
                {(() => {
                  const partnerHref = "/partner";
                  const isPartner = isUserPartner(user);
                  const isBookingsActive =
                    pathname === "/partner/bookings" ||
                    pathname?.startsWith("/partner/bookings/");
                  const isServicesActive =
                    pathname === "/partner/services" ||
                    pathname?.startsWith("/partner/services/");
                  const isSubscriptionActive =
                    pathname === "/partner/subscription" ||
                    pathname?.startsWith("/partner/subscription/") ||
                    Boolean(pathname?.includes("/subscription"));
                  const isAnalyticsActive = pathname === "/partner/analytics" || pathname?.startsWith("/partner/analytics/");
                  const isPartnerActive =
                    (pathname === partnerHref || pathname?.startsWith(`${partnerHref}/`)) &&
                    !isBookingsActive &&
                    !isServicesActive &&
                    !isSubscriptionActive &&
                    !isAnalyticsActive;
                  const partnerTitle = isUserPartner(user)
                    ? t("nav.partnerBusinesses", { defaultValue: "Cơ sở kinh doanh" })
                    : t("nav.becomePartner", { defaultValue: "Trở thành đối tác" });
                  const servicesTitle = t("nav.partnerServices", { defaultValue: "Dịch vụ & Thực đơn" });
                  const bookingsTitle = t("nav.partnerBookings", { defaultValue: "Quản lý đơn đặt" });
                  const subscriptionTitle = t("nav.partnerSubscription", { defaultValue: "Gói Hội Viên Pro" });
                  const analyticsTitle = t("nav.partnerAnalytics", { defaultValue: "Thống kê & Tiếp cận" });
                  const partnerLinkClass = cn(
                    "flex min-h-[38px] items-center gap-3 rounded-full px-3 py-2 text-[13px] transition-all duration-150 group",
                    collapsed && "justify-center p-0 w-9 h-9 min-h-9 mx-auto shrink-0",
                  );
                  const partnerIconClass = (active: boolean) => cn(
                    "h-[18px] w-[18px] shrink-0 transition-transform group-hover:scale-105",
                    active
                      ? "text-amber-600 dark:text-amber-400"
                      : "text-sidebar-foreground/75 group-hover:text-foreground",
                  );

                  const partnerElement = (
                    <Link
                      href={partnerHref}
                      aria-current={isPartnerActive ? "page" : undefined}
                      className={cn(
                        partnerLinkClass,
                        isPartnerActive
                          ? "bg-amber-500/15 text-amber-700 dark:text-amber-300 font-semibold shadow-2xs border border-amber-500/30"
                          : "text-sidebar-foreground/80 hover:bg-neutral-200/70 hover:text-foreground dark:hover:bg-neutral-800 font-medium",
                      )}
                    >
                      <Store className={partnerIconClass(isPartnerActive)} />
                      {!collapsed && (
                        <span className="block min-w-0 flex-1 truncate font-medium">
                          {partnerTitle}
                        </span>
                      )}
                    </Link>
                  );

                  const servicesElement = (
                    <Link
                      href="/partner/services"
                      aria-current={isServicesActive ? "page" : undefined}
                      className={cn(
                        partnerLinkClass,
                        isServicesActive
                          ? "bg-amber-500/15 text-amber-700 dark:text-amber-300 font-semibold shadow-2xs border border-amber-500/30"
                          : "text-sidebar-foreground/80 hover:bg-neutral-200/70 hover:text-foreground dark:hover:bg-neutral-800 font-medium",
                      )}
                    >
                      <Utensils className={partnerIconClass(isServicesActive)} />
                      {!collapsed && (
                        <span className="block min-w-0 flex-1 truncate font-medium">
                          {servicesTitle}
                        </span>
                      )}
                    </Link>
                  );

                  const bookingsElement = (
                    <Link
                      href="/partner/bookings"
                      aria-current={isBookingsActive ? "page" : undefined}
                      className={cn(
                        partnerLinkClass,
                        "relative",
                        isBookingsActive
                          ? "bg-amber-500/15 text-amber-700 dark:text-amber-300 font-semibold shadow-2xs border border-amber-500/30"
                          : "text-sidebar-foreground/80 hover:bg-neutral-200/70 hover:text-foreground dark:hover:bg-neutral-800 font-medium",
                      )}
                    >
                      <div className="relative flex items-center justify-center shrink-0">
                        <CalendarDays className={partnerIconClass(isBookingsActive)} />
                        {collapsed && isPartner && partnerPendingCount > 0 && (
                          <span
                            aria-label={`${partnerPendingCount} pending`}
                            className="absolute -top-1.5 -right-1.5 flex h-4 min-w-[16px] px-1 items-center justify-center rounded-full bg-rose-500 text-white text-micro font-bold shadow-xs leading-none"
                          >
                            {partnerPendingCount > 9 ? "9+" : partnerPendingCount}
                          </span>
                        )}
                      </div>
                      {!collapsed && (
                        <div className="flex-1 min-w-0 flex items-center justify-between gap-2">
                          <span className="truncate block font-medium">
                            {bookingsTitle}
                          </span>
                          {isPartner && partnerPendingCount > 0 && (
                            <span
                              aria-label={`${partnerPendingCount} pending`}
                              className="inline-flex items-center justify-center min-w-[18px] h-4.5 px-1.5 rounded-full bg-rose-500 text-white text-micro font-bold shadow-xs leading-none shrink-0"
                            >
                              {partnerPendingCount > 99 ? "99+" : partnerPendingCount}
                            </span>
                          )}
                        </div>
                      )}
                    </Link>
                  );

                  const subscriptionElement = (
                    <Link
                      href="/partner/subscription"
                      aria-current={isSubscriptionActive ? "page" : undefined}
                      className={cn(
                        partnerLinkClass,
                        isSubscriptionActive
                          ? "bg-amber-500/15 text-amber-700 dark:text-amber-300 font-semibold shadow-2xs border border-amber-500/30"
                          : "text-sidebar-foreground/80 hover:bg-neutral-200/70 hover:text-foreground dark:hover:bg-neutral-800 font-medium",
                      )}
                    >
                      <Sparkles className={partnerIconClass(isSubscriptionActive)} />
                      {!collapsed && (
                        <span className="block min-w-0 flex-1 truncate font-medium">
                          {subscriptionTitle}
                        </span>
                      )}
                    </Link>
                  );

                  const analyticsElement = (
                    <Link
                      href="/partner/analytics"
                      aria-current={isAnalyticsActive ? "page" : undefined}
                      className={cn(
                        partnerLinkClass,
                        isAnalyticsActive
                          ? "bg-amber-500/15 text-amber-700 dark:text-amber-300 font-semibold shadow-2xs border border-amber-500/30"
                          : "text-sidebar-foreground/80 hover:bg-neutral-200/70 hover:text-foreground dark:hover:bg-neutral-800 font-medium",
                      )}
                    >
                      <BarChart3 className={partnerIconClass(isAnalyticsActive)} />
                      {!collapsed && <span className="block min-w-0 flex-1 truncate font-medium">{analyticsTitle}</span>}
                    </Link>
                  );

                  if (collapsed) {
                    return (
                      <>
                        <Tooltip>
                          <TooltipTrigger asChild>{partnerElement}</TooltipTrigger>
                          <TooltipContent side="right" sideOffset={12}>
                            <span>{partnerTitle}</span>
                          </TooltipContent>
                        </Tooltip>
                        {isPartner && (
                          <Tooltip>
                            <TooltipTrigger asChild>{servicesElement}</TooltipTrigger>
                            <TooltipContent side="right" sideOffset={12}>
                              <span>{servicesTitle}</span>
                            </TooltipContent>
                          </Tooltip>
                        )}
                        {isPartner && (
                          <Tooltip>
                            <TooltipTrigger asChild>{bookingsElement}</TooltipTrigger>
                            <TooltipContent side="right" sideOffset={12}>
                              <div className="flex items-center gap-1.5">
                                <span>{bookingsTitle}</span>
                                {partnerPendingCount > 0 && (
                                  <span className="text-micro px-1.5 py-0.5 rounded-full font-bold bg-rose-500 text-white">
                                    {partnerPendingCount}
                                  </span>
                                )}
                              </div>
                            </TooltipContent>
                          </Tooltip>
                        )}
                        {isPartner && (
                          <Tooltip>
                            <TooltipTrigger asChild>{subscriptionElement}</TooltipTrigger>
                            <TooltipContent side="right" sideOffset={12}>
                              <span>{subscriptionTitle}</span>
                            </TooltipContent>
                          </Tooltip>
                        )}
                        {isPartner && (
                          <Tooltip>
                            <TooltipTrigger asChild>{analyticsElement}</TooltipTrigger>
                            <TooltipContent side="right" sideOffset={12}><span>{analyticsTitle}</span></TooltipContent>
                          </Tooltip>
                        )}
                      </>
                    );
                  }
                  return (
                    <>
                      {partnerElement}
                      {isPartner && servicesElement}
                      {isPartner && bookingsElement}
                      {isPartner && subscriptionElement}
                      {isPartner && analyticsElement}
                    </>
                  );
                })()}
              </nav>
            </div>
          )}

          <div>
            <nav className="w-full space-y-2.5">
              {secondaryNavDefs
                .filter(
                  (item) => !item.adminOnly || user?.role === UserRole.ADMIN,
                )
                .map((item) => {
                  const Icon = item.icon;
                  const isActive = pathname === item.href;
                  const title = t(item.key) || item.fallbackTitle;

                  const linkElement = (
                    <Link
                      key={item.href}
                      href={item.href}
                      className={cn(
                        "flex items-center rounded-full text-[14px] transition-colors duration-150 group overflow-hidden",
                        isActive
                          ? "bg-neutral-200/90 text-neutral-950 font-semibold shadow-2xs dark:bg-neutral-800 dark:text-neutral-100"
                          : "text-neutral-900 hover:bg-neutral-200/70 hover:text-black dark:text-neutral-100 dark:hover:bg-neutral-800 dark:hover:text-white font-medium",
                        collapsed
                          ? "h-10 w-10 justify-center p-0 mx-auto"
                          : "h-10 w-full px-0",
                      )}
                    >
                      <div className="relative flex items-center justify-center shrink-0 w-10 h-10">
                        <Icon
                          className={cn(
                            "h-5 w-5 shrink-0 transition-transform group-hover:scale-105",
                            isActive
                              ? "text-neutral-950 dark:text-neutral-100"
                              : "text-neutral-900 group-hover:text-black dark:text-neutral-100 dark:group-hover:text-white",
                          )}
                        />
                      </div>
                      {!collapsed && (
                        <span className="truncate pr-3 overflow-hidden whitespace-nowrap">
                          {title}
                        </span>
                      )}
                    </Link>
                  );

                  return (
                    <Tooltip key={item.href} open={showTooltips ? undefined : false}>
                      <TooltipTrigger asChild>{linkElement}</TooltipTrigger>
                      {showTooltips && (
                        <TooltipContent side="right" sideOffset={12}>
                          {title}
                        </TooltipContent>
                      )}
                    </Tooltip>
                  );
                })}
            </nav>
          </div>
        </div>

        {/* Bottom Profile and Footer matching Mindtrip aesthetic */}
        <div className="mt-auto shrink-0 border-t border-border bg-sidebar/50">
          <div
            className={cn(
              "flex transition-all duration-200",
              collapsed
                ? "flex-col items-center justify-center gap-3 py-3 px-0 w-full"
                : "items-center justify-between gap-2 px-3 pt-1.5 pb-0.5",
            )}
          >
            {isAuthenticated && user ? (
              collapsed ? (
                <DropdownMenu>
                  <DropdownMenuTrigger asChild>
                    <button
                      type="button"
                      className="w-10 h-10 flex items-center justify-center hover:opacity-80 transition-opacity mx-auto shrink-0 outline-none rounded-full cursor-pointer focus-visible:ring-2 focus-visible:ring-primary"
                      title={resolvedDisplayName}
                    >
                      <Avatar className="h-8 w-8 shrink-0 ring-1 ring-border">
                        <AvatarImage
                          src={displayAvatar}
                          alt={resolvedDisplayName}
                        />
                        <AvatarFallback className="text-micro font-bold bg-primary/10 text-primary border border-primary/20">
                          {displayInitials.charAt(0)}
                        </AvatarFallback>
                      </Avatar>
                    </button>
                  </DropdownMenuTrigger>
                  <DropdownMenuContent side="right" align="end" sideOffset={12} className="w-56">
                    <DropdownMenuLabel className="font-normal">
                      <div className="flex flex-col space-y-1">
                        <p className="text-sm font-medium leading-none text-foreground truncate">
                          {resolvedDisplayName}
                        </p>
                        {user.email ? (
                          <p className="text-micro leading-none text-muted-foreground truncate">
                            {user.email}
                          </p>
                        ) : null}
                      </div>
                    </DropdownMenuLabel>
                    <DropdownMenuSeparator />
                    <DropdownMenuItem asChild>
                      <Link
                        href="/settings?tab=personalization"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <Sparkles className="h-4 w-4 text-primary" />
                        <span>{t("nav.personalization", { defaultValue: "Cá nhân hóa" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuItem asChild>
                      <Link
                        href="/settings"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <Settings className="h-4 w-4" />
                        <span>{t("nav.settings", { defaultValue: "Cài đặt" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuItem asChild>
                      <Link
                        href="/profile"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <User className="h-4 w-4" />
                        <span>{t("nav.profile", { defaultValue: "Hồ sơ" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuSeparator />
                    <DropdownMenuItem
                      onClick={() => setLogoutModalOpen(true)}
                      className="flex items-center gap-2 text-destructive focus:text-destructive cursor-pointer"
                    >
                      <LogOut className="h-4 w-4" />
                      <span>{t("common.logOut", { defaultValue: "Đăng xuất" })}</span>
                    </DropdownMenuItem>
                  </DropdownMenuContent>
                </DropdownMenu>
              ) : (
                <DropdownMenu>
                  <DropdownMenuTrigger asChild>
                    <button
                      type="button"
                      className="flex items-center gap-2.5 min-w-0 flex-1 hover:bg-muted/70 p-1.5 -ml-1 rounded-xl transition-all text-left outline-none group cursor-pointer focus-visible:ring-2 focus-visible:ring-primary"
                      title={resolvedDisplayName}
                    >
                      <Avatar className="h-8 w-8 shrink-0 ring-1 ring-border">
                        <AvatarImage
                          src={displayAvatar}
                          alt={resolvedDisplayName}
                        />
                        <AvatarFallback className="text-micro font-bold bg-primary/10 text-primary border border-primary/20">
                          {displayInitials.charAt(0)}
                        </AvatarFallback>
                      </Avatar>
                      <div className="min-w-0 flex-1">
                        <p className="text-[13px] font-bold text-foreground truncate leading-tight">
                          {resolvedDisplayName}
                        </p>
                        {user.email ? (
                          <p className="text-micro text-muted-foreground truncate leading-tight mt-0.5">
                            {user.email}
                          </p>
                        ) : null}
                      </div>
                      <MoreHorizontal className="h-4 w-4 text-muted-foreground/70 group-hover:text-foreground shrink-0 transition-colors" />
                    </button>
                  </DropdownMenuTrigger>
                  <DropdownMenuContent side="top" align="start" sideOffset={10} className="w-60">
                    <DropdownMenuLabel className="font-normal">
                      <div className="flex flex-col space-y-1">
                        <p className="text-sm font-medium leading-none text-foreground truncate">
                          {resolvedDisplayName}
                        </p>
                        {user.email ? (
                          <p className="text-micro leading-none text-muted-foreground truncate">
                            {user.email}
                          </p>
                        ) : null}
                      </div>
                    </DropdownMenuLabel>
                    <DropdownMenuSeparator />
                    <DropdownMenuItem asChild>
                      <Link
                        href="/settings?tab=personalization"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <Sparkles className="h-4 w-4 text-primary" />
                        <span>{t("nav.personalization", { defaultValue: "Cá nhân hóa" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuItem asChild>
                      <Link
                        href="/settings"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <Settings className="h-4 w-4" />
                        <span>{t("nav.settings", { defaultValue: "Cài đặt" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuItem asChild>
                      <Link
                        href="/profile"
                        className="flex items-center gap-2 cursor-pointer"
                      >
                        <User className="h-4 w-4" />
                        <span>{t("nav.profile", { defaultValue: "Hồ sơ" })}</span>
                      </Link>
                    </DropdownMenuItem>
                    <DropdownMenuSeparator />
                    <DropdownMenuItem
                      onClick={() => setLogoutModalOpen(true)}
                      className="flex items-center gap-2 text-destructive focus:text-destructive cursor-pointer"
                    >
                      <LogOut className="h-4 w-4" />
                      <span>{t("common.logOut", { defaultValue: "Đăng xuất" })}</span>
                    </DropdownMenuItem>
                  </DropdownMenuContent>
                </DropdownMenu>
              )
            ) : (
              !collapsed && (
                <div className="min-w-0 flex-1">
                  <p className="text-xs font-medium text-muted-foreground">
                    TripSense Platform
                  </p>
                </div>
              )
            )}

            <SidebarCollapseButton
              collapsed={collapsed}
              onToggleCollapse={onToggleCollapse}
              collapseTitle={t("nav.collapseSidebar", { defaultValue: "Collapse sidebar" })}
              expandTitle={t("nav.expandSidebar", { defaultValue: "Expand sidebar" })}
              className={collapsed ? "mx-auto" : ""}
            />
          </div>

          {!collapsed && (
            <div className="flex items-center justify-between gap-2 px-3.5 pb-1.5 text-micro text-muted-foreground/75 select-none">
              <div className="flex items-center gap-1">
                <Link href="/support" className="hover:underline">
                  Help
                </Link>
                <span>·</span>
                <Link href="/support" className="hover:underline">
                  Terms
                </Link>
                <span>·</span>
                <Link href="/support" className="hover:underline">
                  Privacy
                </Link>
              </div>
              <p className="whitespace-nowrap">© 2026</p>
            </div>
          )}
        </div>
      </aside>

      <LogoutModal open={logoutModalOpen} onOpenChange={setLogoutModalOpen} />
    </>
  );
}
