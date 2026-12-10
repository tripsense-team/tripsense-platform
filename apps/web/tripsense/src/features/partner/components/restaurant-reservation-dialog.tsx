"use client";

import * as React from "react";
import Link from "next/link";
import {
  Clock,
  Utensils,
  Loader2,
  CheckCircle2,
  AlertCircle,
  Send,
  Info,
  User,
  MessageSquare,
  ChevronDown,
  ChevronUp,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Textarea } from "@/components/ui/textarea";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { useTranslation } from "@/i18n";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { resolveUserDisplayName } from "@/features/auth/utils/user-display";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { chatApi } from "@/features/chat/services/chat-api";
import { notifyBookingActivityChanged } from "@/features/reservations/services/reservations-activity-api";
import {
  createRestaurantReservation,
  getRestaurantAvailability,
} from "../services/partner-api";
import type {
  RestaurantMenuItemDto,
  RestaurantReservationDto,
  RestaurantSlotDto,
} from "../types";

export interface RestaurantReservationDialogProps {
  businessId: string;
  restaurantName: string;
  ownerUserId?: string;
  open: boolean;
  onOpenChange: (open: boolean) => void;
  defaultDate?: string | null;
  defaultTime?: string | null;
  defaultPartySize?: number | null;
  menu?: RestaurantMenuItemDto[];
  cuisineTags?: string[];
  openingHours?: string | null;
  tripId?: string | null;
  onSuccess?: (reservation: RestaurantReservationDto) => void;
}

function toLocalDateTimeInput(date: Date): string {
  const local = new Date(date.getTime() - date.getTimezoneOffset() * 60000);
  return local.toISOString().slice(0, 16);
}

function normalizeTimeHHmm(raw?: string | null): string {
  if (!raw) return "19:00";
  const match = raw.trim().match(/^(\d{1,2}):(\d{2})/);
  if (!match) return "19:00";
  const hh = Math.min(23, Math.max(0, parseInt(match[1], 10)));
  const mm = Math.min(59, Math.max(0, parseInt(match[2], 10)));
  return `${String(hh).padStart(2, "0")}:${String(mm).padStart(2, "0")}`;
}

function buildInitialDateTime(
  defaultDate?: string | null,
  defaultTime?: string | null,
): string {
  const hhmm = normalizeTimeHHmm(defaultTime);
  if (defaultDate && /^\d{4}-\d{2}-\d{2}$/.test(defaultDate.trim())) {
    const candidate = new Date(`${defaultDate.trim()}T${hhmm}:00`);
    if (!Number.isNaN(candidate.getTime()) && candidate.getTime() > Date.now() + 15 * 60000) {
      return `${defaultDate.trim()}T${hhmm}`;
    }
  }
  const tomorrow = new Date();
  tomorrow.setDate(tomorrow.getDate() + 1);
  const [hStr, mStr] = hhmm.split(":");
  tomorrow.setHours(parseInt(hStr, 10) || 19, parseInt(mStr, 10) || 0, 0, 0);
  return toLocalDateTimeInput(tomorrow);
}

function formatSlotChipLabel(startsAtIso: string): {
  label: string;
  localInputValue: string;
} | null {
  const date = new Date(startsAtIso);
  if (Number.isNaN(date.getTime())) return null;
  const localInputValue = toLocalDateTimeInput(date);
  const label = localInputValue.slice(11, 16);
  return { label, localInputValue };
}

function formatDishPrice(
  price: number,
  currency?: string,
  numberLocale = "vi-VN",
): string {
  const curr = (currency || "VND").toUpperCase();
  if (curr === "VND") {
    return `${new Intl.NumberFormat(numberLocale).format(Math.round(price))}₫`;
  }
  return `${new Intl.NumberFormat(numberLocale).format(price)} ${curr}`;
}

function RestaurantReservationFormContent({
  businessId,
  restaurantName,
  ownerUserId,
  open,
  onClose,
  defaultDate,
  defaultTime,
  defaultPartySize,
  menu,
  cuisineTags,
  openingHours,
  tripId,
  onSuccess,
}: Omit<RestaurantReservationDialogProps, "onOpenChange"> & {
  onClose: () => void;
}) {
  const { t, locale } = useTranslation();
  const numberLocale = locale === "vi" ? "vi-VN" : "en-US";
  const user = useAuthStore((state) => state.user);
  const initialFullName = user ? resolveUserDisplayName(user) || "" : "";
  const initialAdults =
    defaultPartySize && Number.isFinite(defaultPartySize) && defaultPartySize >= 1
      ? String(Math.min(20, Math.max(1, Math.round(defaultPartySize))))
      : "2";

  const [fullName, setFullName] = React.useState(initialFullName);
  const [phone, setPhone] = React.useState("");
  const [dateTime, setDateTime] = React.useState(() =>
    buildInitialDateTime(defaultDate, defaultTime),
  );
  const [adults, setAdults] = React.useState(initialAdults);
  const [children, setChildren] = React.useState("0");
  const [notes, setNotes] = React.useState("");
  const [submitting, setSubmitting] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const [menuExpanded, setMenuExpanded] = React.useState(false);
  const [createdReservation, setCreatedReservation] =
    React.useState<RestaurantReservationDto | null>(null);
  const [confirmedContact, setConfirmedContact] = React.useState<{
    name: string;
    phone: string;
  } | null>(null);
  const requestKeyRef = React.useRef<string | null>(null);

  // Live availability slots for selected date + party size
  const selectedDate = /^\d{4}-\d{2}-\d{2}/.test(dateTime)
    ? dateTime.slice(0, 10)
    : "";
  const totalGuests = Math.max(
    1,
    Math.min(20, (parseInt(adults, 10) || 2) + (parseInt(children, 10) || 0)),
  );
  const availabilityKey =
    open && businessId && selectedDate
      ? `${businessId}:${selectedDate}:${totalGuests}`
      : null;

  const [availabilityState, setAvailabilityState] = React.useState<{
    key: string;
    slots: RestaurantSlotDto[];
  } | null>(null);

  React.useEffect(() => {
    if (!availabilityKey || !businessId || !selectedDate) return;
    if (typeof getRestaurantAvailability !== "function") return;

    let cancelled = false;
    const controller = new AbortController();

    Promise.resolve(
      getRestaurantAvailability(
        businessId,
        selectedDate,
        totalGuests,
        controller.signal,
      ),
    )
      .then((res) => {
        if (cancelled) return;
        setAvailabilityState({
          key: availabilityKey,
          slots: res?.slots ?? [],
        });
      })
      .catch(() => {
        if (!cancelled) {
          setAvailabilityState({ key: availabilityKey, slots: [] });
        }
      });

    return () => {
      cancelled = true;
      controller.abort();
    };
  }, [availabilityKey, businessId, selectedDate, totalGuests]);

  const availableSlotChips = React.useMemo(() => {
    if (!availabilityKey || availabilityState?.key !== availabilityKey) {
      return [];
    }
    const seen = new Set<string>();
    const chips: { label: string; localInputValue: string }[] = [];
    for (const slot of availabilityState.slots) {
      if (!slot.available || !slot.startsAt) continue;
      const parsed = formatSlotChipLabel(slot.startsAt);
      if (!parsed || seen.has(parsed.localInputValue)) continue;
      seen.add(parsed.localInputValue);
      chips.push(parsed);
    }
    return chips.slice(0, 12);
  }, [availabilityKey, availabilityState]);

  const sortedMenu = React.useMemo(() => {
    if (!menu || menu.length === 0) return [];
    return [...menu]
      .filter((item) => item.available !== false)
      .sort((a, b) => {
        const aHasPhoto = a.imageUrl?.trim() ? 0 : 1;
        const bHasPhoto = b.imageUrl?.trim() ? 0 : 1;
        if (aHasPhoto !== bHasPhoto) return aHasPhoto - bHasPhoto;
        return (a.displayOrder ?? 0) - (b.displayOrder ?? 0);
      });
  }, [menu]);

  const visibleMenu = menuExpanded ? sortedMenu : sortedMenu.slice(0, 4);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!dateTime || submitting) return;

    const trimmedName = fullName.trim();
    if (!trimmedName) {
      setError(
        t("partner.restaurant.invalidFullName", {
          defaultValue: "Vui lòng nhập họ và tên người đặt bàn.",
        }),
      );
      return;
    }

    const cleanPhone = phone.trim();
    if (!cleanPhone || !/^[0-9+() -]{8,15}$/.test(cleanPhone)) {
      setError(
        t("partner.restaurant.invalidPhone", {
          defaultValue:
            "Vui lòng nhập số điện thoại hợp lệ (8 - 15 chữ số) để quán liên hệ xác nhận.",
        }),
      );
      return;
    }

    const numAdults = parseInt(adults, 10);
    const numChildren = parseInt(children, 10) || 0;

    if (Number.isNaN(numAdults) || numAdults < 1 || numAdults > 20) {
      setError(
        t("partner.restaurant.invalidAdults", {
          defaultValue: "Số người lớn phải từ 1 đến 20.",
        }),
      );
      return;
    }

    if (numAdults + numChildren > 20) {
      setError(
        t("partner.restaurant.maxGuestsExceeded", {
          defaultValue: "Tổng số khách tối đa là 20 người.",
        }),
      );
      return;
    }

    const startInstant = new Date(dateTime).toISOString();
    const timeZone =
      Intl.DateTimeFormat().resolvedOptions().timeZone || "Asia/Ho_Chi_Minh";

    // Format contact into notes so backend and partner dashboard have access to name & phone
    const contactHeader = `[Khách đặt: ${trimmedName} | SĐT: ${cleanPhone}]`;
    const payloadNotes = notes.trim()
      ? `${contactHeader} - Ghi chú: ${notes.trim()}`
      : contactHeader;

    try {
      setSubmitting(true);
      setError(null);
      if (!requestKeyRef.current) {
        requestKeyRef.current = `res-${businessId}-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
      }
      const requestKey = requestKeyRef.current;
      const res = await createRestaurantReservation(
        businessId,
        {
          startAt: startInstant,
          timeZone,
          adults: numAdults,
          children: numChildren,
          notes: payloadNotes,
          ...(tripId ? { tripId } : {}),
        },
        requestKey,
      );
      setCreatedReservation(res);
      setConfirmedContact({ name: trimmedName, phone: cleanPhone });
      requestKeyRef.current = null;
      notifyBookingActivityChanged();
      onSuccess?.(res);

      // Automatically dispatch consultation message to the restaurant owner
      if (ownerUserId && user?.id && ownerUserId !== user.id) {
        const childrenText =
          numChildren > 0
            ? t("partner.dialogs.childrenCountSuffix", { count: numChildren })
            : "";
        const notesLine = notes.trim()
          ? t("partner.dialogs.restaurantChatNote", { note: notes.trim() })
          : "";
        const bookingSummaryMsg = t("partner.dialogs.restaurantChatSummary", {
          restaurantName,
          dateTime: new Date(startInstant).toLocaleString(numberLocale),
          adults: numAdults,
          childrenText,
          customerName: trimmedName,
          phone: cleanPhone,
          notesLine,
          code: res.id.slice(-8).toUpperCase(),
        });
        void chatApi
          .sendDirectMessage(ownerUserId, bookingSummaryMsg)
          .catch(() => undefined);
      }

      if (typeof window !== "undefined") {
        window.dispatchEvent(new CustomEvent("app:notifications-refresh"));
        window.dispatchEvent(
          new CustomEvent("app:notification-toast", {
            detail: {
              title: t("partner.restaurant.toastSuccessTitle", {
                defaultValue: "Đã gửi yêu cầu đặt bàn thành công!",
              }),
              body: t("partner.restaurant.toastSuccessBody", {
                restaurantName,
                guestName: trimmedName,
                totalGuests: numAdults + numChildren,
                phone: cleanPhone,
                defaultValue: `Yêu cầu đặt bàn tại ${restaurantName} cho ${trimmedName} (${numAdults + numChildren} khách) đã được gửi. Quán sẽ gọi xác nhận qua SĐT: ${cleanPhone}.`,
              }),
              clickActionUrl: "/reservations?tab=restaurants",
            },
          }),
        );
      }
    } catch (err: unknown) {
      const rawMsg = getSafeErrorMessage(err, t("common.unexpectedError"));
      const lower = rawMsg.toLowerCase();
      if (
        lower.includes("availability is not configured") ||
        lower.includes("availability_not_configured")
      ) {
        setError(
          t("partner.restaurant.errorAvailabilityNotConfigured", {
            defaultValue:
              "Nhà hàng hiện chưa cấu hình khung giờ nhận đặt bàn trực tuyến. Quý khách vui lòng gọi hotline hoặc nhắn tin cho quán để đặt chỗ.",
          }),
        );
      } else if (lower.includes("not currently accepting reservations")) {
        setError(
          t("partner.restaurant.errorNotAccepting", {
            defaultValue:
              "Nhà hàng hiện đang tạm dừng tiếp nhận đặt bàn trực tuyến.",
          }),
        );
      } else if (
        lower.includes("opening intervals") ||
        lower.includes("opening hours")
      ) {
        setError(
          t("partner.restaurant.errorOutsideOpeningHours", {
            defaultValue:
              "Khung giờ bạn chọn nằm ngoài thời gian mở cửa của nhà hàng (08:00 - 22:00). Vui lòng chọn giờ khác.",
          }),
        );
      } else if (lower.includes("capacity") || lower.includes("exceeds")) {
        setError(
          t("partner.restaurant.errorCapacityExceeded", {
            defaultValue:
              "Số lượng khách vượt quá công suất phục vụ còn trống trong khung giờ này. Vui lòng chọn thời gian khác.",
          }),
        );
      } else {
        setError(rawMsg);
      }
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <>
      <DialogHeader>
        <div className="flex items-center gap-2">
          <Utensils className="h-5 w-5 text-primary" />
          <DialogTitle className="text-base font-bold">
            {t("partner.restaurant.reservationTitle", {
              defaultValue: "Yêu cầu Đặt bàn & Giữ chỗ",
            })}
          </DialogTitle>
        </div>
        <DialogDescription className="text-xs">
          {restaurantName}
        </DialogDescription>
        {(cuisineTags?.length || openingHours) && (
          <div className="flex flex-wrap items-center gap-1.5 pt-1">
            {cuisineTags?.slice(0, 3).map((tag) => (
              <span
                key={tag}
                className="inline-flex items-center rounded-full bg-muted px-2 py-0.5 text-micro font-medium text-muted-foreground"
              >
                {tag}
              </span>
            ))}
            {openingHours && (
              <span className="inline-flex items-center gap-1 text-micro text-muted-foreground">
                <Clock className="h-3 w-3 shrink-0" />
                {openingHours}
              </span>
            )}
          </div>
        )}
      </DialogHeader>

      {createdReservation ? (
        <div className="py-4 space-y-3 text-center">
          <CheckCircle2 className="mx-auto h-12 w-12 text-emerald-600" />
          <h4 className="font-bold text-sm text-foreground">
            {t("partner.restaurant.reservationSentTitle", {
              defaultValue: "Đã gửi yêu cầu đặt bàn!",
            })}
          </h4>
          <div className="rounded-xl bg-muted/40 p-3.5 text-xs text-left space-y-2 border border-border/50">
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("partner.restaurant.requestId", {
                  defaultValue: "Mã yêu cầu",
                })}
                :
              </span>
              <span className="font-mono font-bold text-primary">
                #TS-RES-{createdReservation.id.slice(-8).toUpperCase()}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("partner.restaurant.fullNameLabel", {
                  defaultValue: "Người đặt",
                })}
                :
              </span>
              <span className="font-semibold">
                {confirmedContact?.name ||
                  createdReservation.customerName ||
                  t("partner.dialogs.defaultGuestName")}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("partner.restaurant.phoneLabel", {
                  defaultValue: "SĐT liên hệ",
                })}
                :
              </span>
              <span className="font-mono font-bold text-primary">
                {confirmedContact?.phone || t("partner.dialogs.savedFallback")}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("partner.restaurant.time", { defaultValue: "Thời gian" })}:
              </span>
              <span className="font-semibold">
                {new Date(createdReservation.startAt).toLocaleString(
                  numberLocale,
                )}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("partner.restaurant.guests", { defaultValue: "Số khách" })}:
              </span>
              <span>
                {createdReservation.adults}{" "}
                {t("partner.restaurant.adults", { defaultValue: "người lớn" })}
                {createdReservation.children > 0 &&
                  `, ${createdReservation.children} ${t("partner.restaurant.childrenShort", { defaultValue: "trẻ em" })}`}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-muted-foreground">
                {t("common.status", { defaultValue: "Trạng thái" })}:
              </span>
              <span className="font-bold text-amber-600 dark:text-amber-400">
                {t("partner.restaurant.statusRequested", {
                  defaultValue: "Chờ nhà hàng gọi xác nhận",
                })}
              </span>
            </div>
          </div>
          <p className="text-micro text-muted-foreground leading-relaxed">
            {t("partner.restaurant.reservationSentHelp", {
              defaultValue:
                "Nhà hàng sẽ sớm liên hệ theo số điện thoại trên để xác nhận giữ chỗ cho quý khách.",
            })}
          </p>
          <div className="flex flex-col sm:flex-row gap-2 pt-2">
            <Button
              asChild
              size="sm"
              variant="outline"
              className="flex-1 text-xs"
            >
              <Link href="/reservations?tab=restaurants" onClick={onClose}>
                {t("partner.restaurant.viewMyReservations", {
                  defaultValue: "Đơn đặt bàn của tôi",
                })}
              </Link>
            </Button>
            {ownerUserId && user?.id !== ownerUserId && (
              <Button
                asChild
                size="sm"
                variant="secondary"
                className="flex-1 text-xs gap-1.5 font-medium"
              >
                <Link href={`/chat?userId=${ownerUserId}`} onClick={onClose}>
                  <MessageSquare className="h-3.5 w-3.5 text-primary" />
                  <span>
                    {t("partner.restaurant.chatWithOwner", {
                      defaultValue: "Nhắn tin với quán",
                    })}
                  </span>
                </Link>
              </Button>
            )}
            <Button size="sm" onClick={onClose} className="text-xs">
              {t("common.close")}
            </Button>
          </div>
        </div>
      ) : (
        <form onSubmit={handleSubmit} className="space-y-4 py-2 text-xs">
          {error && (
            <div className="p-3 rounded-xl bg-destructive/10 text-destructive flex items-center gap-2">
              <AlertCircle className="h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          {visibleMenu.length > 0 && (
            <div
              data-testid="restaurant-dialog-menu-preview"
              className="rounded-2xl border border-border/60 bg-muted/20 p-3 space-y-2"
            >
              <div className="flex items-center justify-between">
                <span className="font-semibold text-foreground text-xs">
                  {t("partner.restaurant.featuredMenuTitle", {
                    defaultValue: "Món nổi bật tại quán",
                  })}
                </span>
                {sortedMenu.length > 4 && (
                  <button
                    type="button"
                    onClick={() => setMenuExpanded((prev) => !prev)}
                    className="inline-flex items-center gap-1 text-micro font-medium text-primary hover:underline"
                  >
                    {menuExpanded ? (
                      <>
                        {t("partner.restaurant.collapseMenu", {
                          defaultValue: "Thu gọn",
                        })}
                        <ChevronUp className="h-3 w-3" />
                      </>
                    ) : (
                      <>
                        {t("partner.restaurant.expandMenu", {
                          count: sortedMenu.length,
                          defaultValue: `Xem tất cả (${sortedMenu.length})`,
                        })}
                        <ChevronDown className="h-3 w-3" />
                      </>
                    )}
                  </button>
                )}
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                {visibleMenu.map((dish, idx) => (
                  <div
                    key={dish.id || `${dish.name}-${idx}`}
                    className="flex items-center gap-2 rounded-xl bg-background/80 p-1.5 border border-border/40"
                  >
                    {dish.imageUrl ? (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img
                        src={dish.imageUrl}
                        alt={dish.name}
                        className="h-9 w-9 rounded-lg object-cover shrink-0 bg-muted"
                      />
                    ) : (
                      <div className="h-9 w-9 rounded-lg bg-muted flex items-center justify-center shrink-0">
                        <Utensils className="h-3.5 w-3.5 text-muted-foreground" />
                      </div>
                    )}
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-micro font-semibold text-foreground">
                        {dish.name}
                      </p>
                      <p className="text-micro text-muted-foreground tabular-nums">
                        {formatDishPrice(
                          dish.price,
                          dish.currency,
                          numberLocale,
                        )}
                      </p>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          <div className="rounded-xl bg-primary/5 p-3 text-muted-foreground text-micro leading-relaxed flex items-start gap-2 border border-primary/10">
            <Info className="h-4 w-4 shrink-0 text-primary mt-0.5" />
            <span>
              {t("partner.restaurant.reservationDisclaimer", {
                defaultValue:
                  "Yêu cầu đặt bàn của bạn sẽ được gửi tới nhà hàng để xác nhận. Chưa trừ tiền và chưa tính là giữ bàn tự động.",
              })}
            </span>
          </div>

          {/* Contact Info Group */}
          <div className="space-y-3 rounded-2xl bg-muted/30 p-3.5 border border-border/60">
            <div className="font-semibold text-foreground flex items-center gap-1.5 text-xs">
              <User className="h-3.5 w-3.5 text-primary" />
              <span>
                {t("partner.restaurant.contactSectionTitle", {
                  defaultValue: "Thông tin liên hệ của bạn",
                })}
              </span>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="font-medium block mb-1 text-micro">
                  {t("partner.restaurant.fullNameLabel", {
                    defaultValue: "Họ và tên người đặt *",
                  })}
                </label>
                <Input
                  type="text"
                  required
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  placeholder={t("partner.restaurant.fullNamePlaceholder", {
                    defaultValue: "Ví dụ: Nguyễn Văn A",
                  })}
                  className="h-9 text-xs"
                />
              </div>

              <div>
                <label className="font-medium block mb-1 text-micro">
                  {t("partner.restaurant.phoneLabel", {
                    defaultValue: "Số điện thoại liên hệ *",
                  })}
                </label>
                <div className="relative">
                  <Input
                    type="tel"
                    required
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder={t("partner.restaurant.phonePlaceholder", {
                      defaultValue: "Ví dụ: 0912 345 678",
                    })}
                    className="h-9 text-xs"
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Booking Details Group */}
          <div className="space-y-3">
            <div>
              <div className="flex items-center justify-between mb-1">
                <label className="font-semibold block">
                  {t("partner.restaurant.dateAndTime", {
                    defaultValue: "Thời gian đến dùng bữa *",
                  })}
                </label>
                <span className="text-micro text-muted-foreground font-mono">
                  {t("partner.restaurant.timeZoneLabel", {
                    defaultValue: "Múi giờ",
                  })}
                  : Asia/Ho_Chi_Minh (UTC+7)
                </span>
              </div>
              <Input
                type="datetime-local"
                required
                value={dateTime}
                onChange={(e) => setDateTime(e.target.value)}
                className="h-9 text-xs"
              />

              {availableSlotChips.length > 0 && (
                <div
                  data-testid="restaurant-availability-slots"
                  className="mt-2 space-y-1.5"
                >
                  <p className="text-micro text-muted-foreground">
                    {t("partner.restaurant.availableSlotsLabel", {
                      defaultValue: "Khung giờ còn bàn gợi ý:",
                    })}
                  </p>
                  <div className="flex flex-wrap gap-1.5">
                    {availableSlotChips.map((chip) => {
                      const isActive = dateTime === chip.localInputValue;
                      return (
                        <button
                          key={chip.localInputValue}
                          type="button"
                          data-testid={`restaurant-slot-chip-${chip.label}`}
                          onClick={() => setDateTime(chip.localInputValue)}
                          className={`rounded-full px-2.5 py-1 text-micro font-medium border transition-colors ${
                            isActive
                              ? "bg-foreground text-background border-foreground"
                              : "bg-background text-foreground border-border hover:bg-muted"
                          }`}
                        >
                          {chip.label}
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="font-semibold block mb-1">
                  {t("partner.restaurant.adultsLabel", {
                    defaultValue: "Người lớn (13+) *",
                  })}
                </label>
                <Input
                  type="number"
                  min="1"
                  max="20"
                  required
                  value={adults}
                  onChange={(e) => setAdults(e.target.value)}
                  className="h-9 text-xs"
                />
              </div>

              <div>
                <label className="font-semibold block mb-1">
                  {t("partner.restaurant.childrenLabel", {
                    defaultValue: "Trẻ em (<12)",
                  })}
                </label>
                <Input
                  type="number"
                  min="0"
                  max="20"
                  value={children}
                  onChange={(e) => setChildren(e.target.value)}
                  className="h-9 text-xs"
                />
              </div>
            </div>

            <div>
              <label className="font-semibold block mb-1">
                {t("partner.restaurant.specialNotes", {
                  defaultValue: "Ghi chú hoặc yêu cầu đặc biệt",
                })}
              </label>
              <Textarea
                rows={2}
                maxLength={1000}
                value={notes}
                onChange={(e) => setNotes(e.target.value)}
                placeholder={t("partner.restaurant.specialNotesPlaceholder", {
                  defaultValue:
                    "Ví dụ: Cần bàn cạnh cửa sổ, có ghế trẻ em, ăn chay, tổ chức kỷ niệm...",
                })}
                className="text-xs resize-none"
              />
            </div>
          </div>

          <DialogFooter className="pt-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={onClose}
            >
              {t("common.cancel")}
            </Button>
            <Button
              type="submit"
              size="sm"
              disabled={submitting || !dateTime}
            >
              {submitting ? (
                <Loader2 className="h-3.5 w-3.5 animate-spin mr-1.5" />
              ) : (
                <Send className="h-3.5 w-3.5 mr-1.5" />
              )}
              {t("partner.restaurant.sendRequest", {
                defaultValue: "Gửi yêu cầu đặt bàn",
              })}
            </Button>
          </DialogFooter>
        </form>
      )}
    </>
  );
}

export function RestaurantReservationDialog(
  props: RestaurantReservationDialogProps,
) {
  const { open, onOpenChange, businessId, defaultDate, defaultTime, defaultPartySize } =
    props;

  const handleClose = () => {
    onOpenChange(false);
  };

  const formKey = `${businessId}:${defaultDate ?? ""}:${defaultTime ?? ""}:${defaultPartySize ?? ""}:${open ? "1" : "0"}`;

  return (
    <Dialog open={open} onOpenChange={(nextOpen) => onOpenChange(nextOpen)}>
      <DialogContent className="max-w-md max-h-[90vh] overflow-y-auto rounded-3xl p-6">
        <RestaurantReservationFormContent
          key={formKey}
          businessId={props.businessId}
          restaurantName={props.restaurantName}
          ownerUserId={props.ownerUserId}
          open={props.open}
          onClose={handleClose}
          defaultDate={props.defaultDate}
          defaultTime={props.defaultTime}
          defaultPartySize={props.defaultPartySize}
          menu={props.menu}
          cuisineTags={props.cuisineTags}
          openingHours={props.openingHours}
          tripId={props.tripId}
          onSuccess={props.onSuccess}
        />
      </DialogContent>
    </Dialog>
  );
}
