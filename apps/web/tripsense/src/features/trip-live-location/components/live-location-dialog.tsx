"use client";

import * as React from "react";
import { toast } from "sonner";
import {
  Bike,
  Car,
  Flag,
  Footprints,
  LocateFixed,
  MapPin,
  Maximize,
  Navigation,
  Radio,
  Route,
  Trash2,
  X,
} from "lucide-react";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { cn } from "@/lib/utils";
import { useTranslation } from "@/i18n";
import { getSafeErrorMessage } from "@/services/error-sanitizer";
import { useAuthStore } from "@/features/auth/store/use-auth-store";
import { useTripCollaboration } from "@/features/trip-management/hooks/use-trip-collaboration";
import type { ItineraryResponse } from "@/features/trip-management/types";
import { isFeatureDisabledError } from "../services/live-location-service";
import {
  useLiveLocationActions,
  useLiveRoutes,
  useLiveSnapshot,
  useLocationSender,
  useMeetupAnnouncer,
  useMemberHistory,
  useNow,
  useReroute,
  someoneMoving,
} from "../hooks/use-live-location";
import { useTripPins } from "../hooks/use-trip-pins";
import { buildRouteLines } from "../utils/route-lines";
import { NO_DAYS, defaultDayChoice } from "../utils/trip-pins";
import { buildMemberViews, chosenName } from "../utils/view-model";
import { answerOf } from "../utils/members";
import { FlagAnswerCard } from "./flag-answer-card";
import type { ResolvedAddress, SharingDuration, TravelMode } from "../types";
import { flagLabelFrom } from "../utils/address";
import { AddressSearch } from "./address-search";
import { GroupMap, type FocusPoint } from "./group-map";
import { MemberList } from "./member-list";
import { TripPlacesBar } from "./trip-places-bar";

interface LiveLocationDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  tripId: string;
  tripName: string;
  itinerary?: ItineraryResponse | null;
  destinationName?: string;
}

const DURATIONS: SharingDuration[] = [15, 30, 60];
const MODES: TravelMode[] = ["walk", "moto", "car"];
const MODE_ICONS = { walk: Footprints, moto: Bike, car: Car } as const;

export function LiveLocationDialog({
  open,
  onOpenChange,
  tripId,
  tripName,
  itinerary = null,
  destinationName = "",
}: LiveLocationDialogProps) {
  const { t } = useTranslation();
  const user = useAuthStore((state) => state.user);
  const selfId = user?.id ?? null;
  const collaboration = useTripCollaboration(tripId);
  const snapshotQuery = useLiveSnapshot(tripId, open);
  const snapshot = snapshotQuery.data;
  const actions = useLiveLocationActions(tripId);

  const [consentOpen, setConsentOpen] = React.useState(false);
  const [duration, setDuration] = React.useState<SharingDuration>(60);
  const [pickMode, setPickMode] = React.useState(false);
  const [pickedPoint, setPickedPoint] = React.useState<{ lat: number; lng: number } | null>(null);
  const [flagLabel, setFlagLabel] = React.useState("");
  const [labelTouched, setLabelTouched] = React.useState(false);
  const [pickedAddress, setPickedAddress] = React.useState<string | null>(null);
  const [travelMode, setTravelMode] = React.useState<TravelMode>("moto");
  const [selectedUserId, setSelectedUserId] = React.useState<string | null>(null);
  const [focusPoint, setFocusPoint] = React.useState<FocusPoint | null>(null);
  const [showRoutes, setShowRoutes] = React.useState(true);
  const [following, setFollowing] = React.useState(false);
  const [fitNonce, setFitNonce] = React.useState(0);
  // Null until the user picks which days' places to see.
  const [dayChoice, setDayChoice] = React.useState<string | null>(null);
  const [openPinId, setOpenPinId] = React.useState<string | null>(null);
  const shownDays =
    dayChoice ?? (itinerary ? defaultDayChoice(itinerary, new Date()) : NO_DAYS);
  // Nothing is looked up while the dialog is closed.
  const places = useTripPins({
    itinerary,
    destinationName,
    choice: open ? shownDays : NO_DAYS,
  });

  const sharing = snapshot?.self.sharing === true;
  const sender = useLocationSender({
    tripId,
    active: open && sharing,
    onSessionLost: () => void snapshotQuery.refetch(),
  });
  const now = useNow();

  const history = useMemberHistory(snapshot);
  const routesQuery = useLiveRoutes(
    tripId,
    open && !!snapshot?.meetup,
    someoneMoving(snapshot),
  );
  // Routes of an older flag are never drawn for a newer one.
  const routes = React.useMemo(
    () =>
      routesQuery.data && routesQuery.data.meetupId === snapshot?.meetup?.id
        ? routesQuery.data.routes
        : [],
    [routesQuery.data, snapshot?.meetup?.id],
  );
  // Someone saying yes or no changes whose lines exist, so ask right away.
  const coming = snapshot?.meetup?.goingUserIds?.slice().sort().join(",") ?? null;
  const refetchRoutes = routesQuery.refetch;
  const comingBefore = React.useRef(coming);
  React.useEffect(() => {
    if (comingBefore.current === coming) return;
    comingBefore.current = coming;
    if (coming !== null) void refetchRoutes();
  }, [coming, refetchRoutes]);
  const ownPath = routes.find((r) => r.userId === selfId && r.source === "ROUTE")?.path ?? null;
  useReroute(tripId, sender.position, ownPath, () => void routesQuery.refetch());
  const views = React.useMemo(() => {
    if (!snapshot) return [];
    return buildMemberViews({
      snapshot,
      identities: collaboration.members,
      selfId,
      history,
      fallbackName: t("trip.memberFallback"),
      routes,
      selfPosition: sender.position,
    });
  }, [snapshot, collaboration.members, selfId, history, routes, t, sender.position]);
  const routeLines = React.useMemo(
    () =>
      buildRouteLines({
        routes,
        members: views,
        meetup: snapshot?.meetup ?? null,
        selectedUserId,
        showAll: showRoutes,
      }),
    [routes, views, snapshot?.meetup, selectedUserId, showRoutes],
  );

  const announcer = useMeetupAnnouncer({
    tripId,
    ready: !!snapshot,
    meetup: snapshot?.meetup ?? null,
    selfId,
  });

  const nameOf = React.useCallback(
    (userId: string) =>
      userId === selfId
        ? t("trip.liveLocation.you")
        : views.find((v) => v.userId === userId)?.name ??
          chosenName(collaboration.members.find((m) => m.userId === userId)?.displayName) ??
          t("trip.memberFallback"),
    [views, collaboration.members, selfId, t],
  );

  const recipients = Math.max(0, collaboration.members.length - 1);
  const self = views.find((v) => v.isSelf);
  const minutesLeft = snapshot?.self.sharingUntil
    ? Math.max(0, Math.ceil((Date.parse(snapshot.self.sharingUntil) - now) / 60_000))
    : 0;

  const fail = (error: unknown) => toast.error(getSafeErrorMessage(error));

  const startSharing = () =>
    actions.startSharing.mutate(duration, {
      onSuccess: () => {
        setConsentOpen(false);
        setFollowing(true);
        toast.success(t("trip.liveLocation.sharingStarted"));
      },
      onError: fail,
    });

  const stopSharing = () =>
    actions.stopSharing.mutate(undefined, {
      onSuccess: () => toast.success(t("trip.liveLocation.sharingStopped")),
      onError: fail,
    });

  const resetFlagForm = () => {
    setPickMode(false);
    setPickedPoint(null);
    setFlagLabel("");
    setLabelTouched(false);
    setPickedAddress(null);
  };

  // Choosing an address puts the flag exactly there and names it after the address.
  const pickAddress = (address: ResolvedAddress) => {
    setPickedPoint({ lat: address.lat, lng: address.lng });
    setPickedAddress(address.address);
    if (!labelTouched) setFlagLabel(flagLabelFrom(address.title));
    setFocusPoint({ lat: address.lat, lng: address.lng, nonce: Date.now() });
  };

  const sendFlag = () => {
    if (!pickedPoint) return;
    actions.setMeetup.mutate(
      {
        lat: pickedPoint.lat,
        lng: pickedPoint.lng,
        label: flagLabel.trim() || undefined,
        travelMode,
      },
      {
        onSuccess: () => {
          resetFlagForm();
          toast.success(t("trip.liveLocation.flagSent"));
        },
        onError: fail,
      },
    );
  };

  const removeFlag = () =>
    actions.clearMeetup.mutate(undefined, {
      onSuccess: () => toast.success(t("trip.liveLocation.flagRemoved")),
      onError: fail,
    });

  const answerFlag = (meetupId: string, going: boolean) =>
    actions.answerMeetup.mutate(
      { meetupId, going },
      {
        onSuccess: () => {
          // Without sharing there is no starting point for a route: offer it, the user
          // still has to agree.
          if (going && !sharing) {
            setConsentOpen(true);
            toast.success(t("trip.liveLocation.answer.shareToRoute"));
          } else {
            toast.success(
              t(going ? "trip.liveLocation.answer.saidYes" : "trip.liveLocation.answer.saidNo"),
            );
          }
        },
        onError: fail,
      },
    );

  const focusFlag = () => {
    setFollowing(false);
    if (snapshot?.meetup) {
      setFocusPoint({ lat: snapshot.meetup.lat, lng: snapshot.meetup.lng, nonce: Date.now() });
    }
    announcer.dismiss();
  };

  const senderMessage =
    sender.status === "denied"
      ? t("trip.liveLocation.permissionDenied")
      : sender.status === "unsupported"
        ? t("trip.liveLocation.unsupported")
        : sender.status === "unavailable"
          ? t("trip.liveLocation.unavailable")
          : null;

  const disabled = isFeatureDisabledError(snapshotQuery.error);
  const meetup = snapshot?.meetup ?? null;
  const ready = !disabled && !(snapshotQuery.isError && !snapshot);
  const selectMember = (userId: string) => {
    setFollowing(false);
    setSelectedUserId(userId);
  };
  // People whose line is only a direction hint, once the routes have actually been answered.
  const unrouted = routes
    .filter((route) => route.source === "ESTIMATE")
    .filter((route) =>
      views.some((v) => v.userId === route.userId && !v.arrived && v.answer === "going"),
    )
    .map((route) => nameOf(route.userId));
  const ModeIcon = meetup ? MODE_ICONS[meetup.travelMode] : Flag;
  // Null with no flag, or from a server that does not ask.
  const myAnswer = selfId && meetup?.goingUserIds ? answerOf(meetup, selfId) : null;
  const hasOwnRoute = ownPath !== null && myAnswer !== "pending" && myAnswer !== "declined";
  const answerCard = meetup && myAnswer && (
    <FlagAnswerCard
      answer={myAnswer}
      question={
        meetup.label
          ? t("trip.liveLocation.answer.ask", {
              name: nameOf(meetup.setByUserId),
              place: meetup.label,
            })
          : t("trip.liveLocation.answer.askNoPlace", { name: nameOf(meetup.setByUserId) })
      }
      busy={actions.answerMeetup.isPending}
      onAnswer={(going) => answerFlag(meetup.id, going)}
    />
  );
  const mapButton =
    "flex h-10 items-center gap-2 rounded-full border bg-background px-3.5 text-xs font-semibold shadow-md transition-colors hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring";

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="flex h-[92dvh] max-h-[820px] w-[calc(100vw-1rem)] max-w-6xl flex-col gap-0 overflow-hidden rounded-2xl p-0">
        <DialogHeader className="space-y-0.5 border-b py-3 pl-5 pr-14">
          <DialogTitle className="flex items-center gap-2">
            <Radio className="size-5 text-primary" />
            {t("trip.liveLocation.title")} · {tripName}
          </DialogTitle>
          <DialogDescription>{t("trip.liveLocation.description")}</DialogDescription>
        </DialogHeader>

        {announcer.announced && (
          <div
            role="status"
            className="flex items-center gap-3 bg-primary px-5 py-2.5 text-primary-foreground"
          >
            <Flag className="size-5 shrink-0" />
            <p className="flex-1 text-sm font-semibold">
              {announcer.announced.label
                ? t("trip.liveLocation.flagBannerNamed", {
                    name: nameOf(announcer.announced.setByUserId),
                    place: announcer.announced.label,
                  })
                : t("trip.liveLocation.flagBanner", {
                    name: nameOf(announcer.announced.setByUserId),
                  })}
            </p>
            <Button size="sm" variant="secondary" onClick={focusFlag}>
              {t("trip.liveLocation.viewFlag")}
            </Button>
            <button
              type="button"
              aria-label={t("trip.liveLocation.dismiss")}
              onClick={announcer.dismiss}
              className="rounded-full p-1 hover:bg-white/20"
            >
              <X className="size-4" />
            </button>
          </div>
        )}

        <div className="grid min-h-0 flex-1 grid-rows-[minmax(220px,44%)_minmax(0,1fr)] md:grid-cols-[minmax(0,1fr)_360px] md:grid-rows-1">
          <div className="relative min-h-0">
            <GroupMap
              members={views}
              meetup={meetup}
              routeLines={routeLines}
              youLabel={t("trip.liveLocation.you")}
              selectedUserId={selectedUserId}
              onSelectMember={selectMember}
              pickMode={pickMode}
              pickedPoint={pickedPoint}
              onPickPoint={(point) => {
                setPickedPoint(point);
                setPickedAddress(null);
              }}
              focusPoint={focusPoint}
              followUserId={following ? selfId : null}
              fitNonce={fitNonce}
              onUserMove={() => setFollowing(false)}
              places={places.pins}
              // On opening too, but not while the camera is already following someone.
              placesFocusKey={
                places.pending === 0 && (dayChoice !== null || !following) ? shownDays : null
              }
              onSelectPlace={(itemId) => {
                setFollowing(false);
                setOpenPinId(itemId);
              }}
            />
            {!pickMode && itinerary && itinerary.days.length > 0 && (
              <TripPlacesBar
                itinerary={itinerary}
                choice={shownDays}
                unplaced={places.unplaced}
                openPin={places.pins.find((pin) => pin.itemId === openPinId) ?? null}
                onChoose={(choice) => {
                  setFollowing(false);
                  setOpenPinId(null);
                  setDayChoice(choice);
                }}
                onClosePin={() => setOpenPinId(null)}
              />
            )}
            {pickMode && (
              <p className="pointer-events-none absolute inset-x-0 top-3 mx-auto w-fit rounded-full bg-black/75 px-4 py-1.5 text-xs font-semibold text-white">
                {t("trip.liveLocation.pickHint")}
              </p>
            )}
            <div className="absolute bottom-8 left-3 flex flex-wrap gap-2">
              {(views.length > 0 || meetup) && (
                <button
                  type="button"
                  className={mapButton}
                  onClick={() => {
                    setFollowing(false);
                    setFitNonce((value) => value + 1);
                  }}
                >
                  <Maximize aria-hidden className="size-4" />
                  {t("trip.liveLocation.fitAll")}
                </button>
              )}
              {self && (
                <button
                  type="button"
                  aria-pressed={following}
                  className={cn(
                    mapButton,
                    following && "border-primary bg-primary text-primary-foreground hover:bg-primary/90",
                  )}
                  onClick={() => setFollowing((value) => !value)}
                >
                  <LocateFixed aria-hidden className="size-4" />
                  {t("trip.liveLocation.followMe")}
                </button>
              )}
            </div>
          </div>

          <aside className="flex min-h-0 flex-col border-t md:border-l md:border-t-0">
            <div className="min-h-0 flex-1 space-y-4 overflow-y-auto p-4">
              {disabled ? (
                <p className="text-sm text-muted-foreground">{t("trip.liveLocation.disabled")}</p>
              ) : !ready ? (
                <div className="space-y-2 text-sm">
                  <p className="text-muted-foreground">{t("trip.liveLocation.loadError")}</p>
                  <Button size="sm" variant="outline" onClick={() => void snapshotQuery.refetch()}>
                    {t("common.retry")}
                  </Button>
                </div>
              ) : pickMode ? (
                  <section className="space-y-3 rounded-xl border p-3">
                    <AddressSearch near={self ? { lat: self.lat, lng: self.lng } : null} onSelect={pickAddress} />
                    {pickedAddress && (
                      <p className="flex items-start gap-1.5 rounded-lg bg-primary/5 px-2.5 py-1.5 text-xs">
                        <MapPin aria-hidden className="mt-0.5 size-3.5 shrink-0 text-primary" />
                        <span>{t("trip.liveLocation.search.picked", { address: pickedAddress })}</span>
                      </p>
                    )}
                    <p className="text-xs text-muted-foreground">{t("trip.liveLocation.pickHint")}</p>
                    {self && (
                      <Button
                        size="sm"
                        variant="outline"
                        className="gap-1.5"
                        onClick={() => setPickedPoint({ lat: self.lat, lng: self.lng })}
                      >
                        <MapPin className="size-3.5" />
                        {t("trip.liveLocation.useMyLocation")}
                      </Button>
                    )}
                    <Input
                      value={flagLabel}
                      maxLength={60}
                      onChange={(event) => {
                        setFlagLabel(event.target.value);
                        setLabelTouched(true);
                      }}
                      placeholder={t("trip.liveLocation.flagLabelPlaceholder")}
                    />
                    <div>
                      <p className="mb-1.5 text-xs font-semibold">{t("trip.liveLocation.travelMode")}</p>
                      <div className="flex gap-2">
                        {MODES.map((mode) => (
                          <button
                            key={mode}
                            type="button"
                            aria-pressed={travelMode === mode}
                            onClick={() => setTravelMode(mode)}
                            className={cn(
                              "flex-1 rounded-lg border px-2 py-1.5 text-xs font-semibold",
                              travelMode === mode
                                ? "border-primary bg-primary/10 text-primary"
                                : "hover:bg-muted",
                            )}
                          >
                            {t(`trip.liveLocation.${mode}`)}
                          </button>
                        ))}
                      </div>
                    </div>
                    <div className="flex gap-2">
                      <Button
                        className="flex-1"
                        onClick={sendFlag}
                        disabled={!pickedPoint || actions.setMeetup.isPending}
                      >
                        {t("trip.liveLocation.sendFlag", { count: recipients })}
                      </Button>
                      <Button variant="outline" onClick={resetFlagForm}>
                        {t("common.cancel")}
                      </Button>
                    </div>
                  </section>
              ) : consentOpen && !sharing ? (
                <>
                  <section className="space-y-3 rounded-xl border p-3">
                    <h3 className="text-sm font-bold">{t("trip.liveLocation.consentTitle")}</h3>
                    <ul className="list-disc space-y-1 pl-4 text-xs text-muted-foreground">
                      <li>{t("trip.liveLocation.consentWho")}</li>
                      <li>{t("trip.liveLocation.consentDuration")}</li>
                      <li>{t("trip.liveLocation.consentNoHistory")}</li>
                      <li>{t("trip.liveLocation.consentProvider")}</li>
                    </ul>
                    <div>
                      <p className="mb-1.5 text-xs font-semibold">{t("trip.liveLocation.duration")}</p>
                      <div className="flex gap-2">
                        {DURATIONS.map((minutes) => (
                          <button
                            key={minutes}
                            type="button"
                            aria-pressed={duration === minutes}
                            onClick={() => setDuration(minutes)}
                            className={cn(
                              "flex-1 rounded-lg border px-2 py-1.5 text-xs font-semibold",
                              duration === minutes
                                ? "border-primary bg-primary/10 text-primary"
                                : "hover:bg-muted",
                            )}
                          >
                            {t("trip.liveLocation.durationOption", { minutes })}
                          </button>
                        ))}
                      </div>
                    </div>
                    <div className="flex gap-2">
                      <Button
                        className="flex-1"
                        onClick={startSharing}
                        disabled={actions.startSharing.isPending}
                      >
                        {t("trip.liveLocation.start")}
                      </Button>
                      <Button variant="outline" onClick={() => setConsentOpen(false)}>
                        {t("common.cancel")}
                      </Button>
                    </div>
                  </section>
                </>
              ) : (
                <>
                  {senderMessage && (
                    <p role="alert" className="rounded-xl bg-amber-50 px-3 py-2 text-xs text-amber-800">
                      {senderMessage}
                    </p>
                  )}

                  {/* A question waiting for you comes first. */}
                  {myAnswer === "pending" && answerCard}

                  {meetup && (
                    <section className="space-y-3 border-b pb-4">
                      <div className="flex items-start gap-3">
                        <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-primary text-primary-foreground">
                          <Flag className="size-5" />
                        </span>
                        <div className="min-w-0 flex-1">
                          <h3 className="line-clamp-2 text-base font-bold leading-snug">
                            {meetup.label ?? t("trip.liveLocation.flagTitle")}
                          </h3>
                          <p className="mt-0.5 flex items-center gap-1.5 text-xs text-muted-foreground">
                            <ModeIcon aria-hidden className="size-3.5 shrink-0" />
                            <span>{t(`trip.liveLocation.${meetup.travelMode}`)}.</span>
                            <span className="truncate">
                              {t("trip.liveLocation.flagBy", { name: nameOf(meetup.setByUserId) })}
                            </span>
                          </p>
                        </div>
                        <Button
                          size="icon"
                          variant="ghost"
                          className="size-9 shrink-0 text-muted-foreground hover:bg-destructive/10 hover:text-destructive"
                          aria-label={t("trip.liveLocation.removeFlag")}
                          title={t("trip.liveLocation.removeFlag")}
                          onClick={removeFlag}
                          disabled={actions.clearMeetup.isPending}
                        >
                          <Trash2 className="size-4" />
                        </Button>
                      </div>
                      <div className={cn("grid gap-2", hasOwnRoute && "grid-cols-2")}>
                        <Button size="sm" variant="outline" className="gap-1.5" onClick={focusFlag}>
                          <MapPin className="size-3.5" />
                          {t("trip.liveLocation.viewFlag")}
                        </Button>
                        {hasOwnRoute && (
                          <Button
                            size="sm"
                            variant="outline"
                            className={cn("gap-1.5", showRoutes && "border-primary text-primary")}
                            aria-pressed={showRoutes}
                            onClick={() => setShowRoutes((value) => !value)}
                          >
                            <Route className="size-3.5" />
                            {showRoutes ? t("trip.liveLocation.routes.hide") : t("trip.liveLocation.routes.show")}
                          </Button>
                        )}
                      </div>
                      {myAnswer !== "pending" && answerCard}
                      {unrouted.length > 0 && (
                        <p role="status" className="rounded-xl bg-amber-50 px-3 py-2 text-xs text-amber-800">
                          {t("trip.liveLocation.routes.pending", { names: unrouted.join(", ") })}
                        </p>
                      )}
                    </section>
                  )}

                  <div>
                    <h3 className="mb-2 text-sm font-bold">{t("trip.liveLocation.listTitle")}</h3>
                    <MemberList views={views} selectedUserId={selectedUserId} onSelect={selectMember} />
                  </div>
                </>
              )}
            </div>

            {ready && !pickMode && !(consentOpen && !sharing) && (
              <div className="space-y-2 border-t bg-background p-3">
                {sharing ? (
                  <div className="flex items-center justify-between gap-3">
                    <p className="flex items-center gap-2 text-xs font-semibold text-emerald-700">
                      <span className="relative flex size-2.5 shrink-0">
                        <span className="absolute inline-flex size-full rounded-full bg-emerald-500 opacity-75 motion-safe:animate-ping" />
                        <span className="relative inline-flex size-2.5 rounded-full bg-emerald-600" />
                      </span>
                      {t("trip.liveLocation.sharingBar", { minutes: minutesLeft })}
                    </p>
                    <Button
                      size="sm"
                      variant="outline"
                      className="shrink-0"
                      onClick={stopSharing}
                      disabled={actions.stopSharing.isPending}
                    >
                      {t("trip.liveLocation.stop")}
                    </Button>
                  </div>
                ) : (
                  <Button className="w-full gap-2" onClick={() => setConsentOpen(true)}>
                    <Navigation className="size-4" />
                    {t("trip.liveLocation.share")}
                  </Button>
                )}
                <Button variant="outline" className="w-full gap-2" onClick={() => setPickMode(true)}>
                  <Flag className="size-4" />
                  {t("trip.liveLocation.plantFlag")}
                </Button>
              </div>
            )}
          </aside>
        </div>
      </DialogContent>
    </Dialog>
  );
}
