"use client";

import { memo } from "react";
import type { UseChatHelpers } from "@ai-sdk/react";
import type { ChatMessage, PlaceSearchResult } from "@/lib/types";
import { cn } from "@/lib/utils";
import { MessageContent, MessageResponse } from "../ai-elements/message";
import { Shimmer } from "../ai-elements/shimmer";
import { SparklesIcon } from "./icons";
import { MessageActions } from "./message-actions";
import { Weather } from "./weather";
import { PlaceCards } from "./place-cards";
import {
  PartnerServiceCards,
  type PartnerServiceCardsData,
} from "./partner-service-cards";
import type { TripPreferences } from "./modals/trip-preferences-types";
import { ItineraryPreview } from "./itinerary-preview";
import { TripIntakeCard } from "./trip-intake-card";
import { Suggestion } from "../ai-elements/suggestion";
import { CheckCircle2, Clock, User as UserIcon } from "lucide-react";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { useAuthStore } from "@/features/auth";
import { getDisplayInitials, resolveUserDisplayName } from "@/features/auth/utils/user-display";
import { useTranslation } from "@/i18n";

import {
  decorateItineraryMarkdown,
  richMarkdownComponents,
} from "./rich-itinerary-decorator";
import { usePlaceDetailAction } from "./place-detail-action-context";

/**
 * Assistant avatar showing a rotating circular arc while AI generation is active
 * and settling to a static Sparkles badge once streaming completes.
 */
export function AiResponseAvatar({
  isRunning,
  isInitializing = false,
}: {
  isRunning: boolean;
  isInitializing?: boolean;
}) {
  const { t } = useTranslation();

  return (
    <div
      className="relative flex size-8 shrink-0 items-center justify-center rounded-full"
      data-testid="ai-response-avatar"
      data-ai-running={isRunning ? "true" : "false"}
      data-ai-initializing={isInitializing ? "true" : "false"}
      role={isRunning ? "status" : undefined}
      aria-live={isRunning ? "polite" : undefined}
      aria-label={isRunning ? t("aiPlanner.aiRunning") : undefined}
      aria-hidden={!isRunning ? true : undefined}
    >
      {isRunning ? (
        <>
          <svg
            aria-hidden="true"
            className="pointer-events-none absolute inset-0 size-8 text-foreground/85 motion-safe:animate-spin"
            viewBox="0 0 32 32"
            fill="none"
          >
            <circle
              cx="16"
              cy="16"
              r="14"
              stroke="currentColor"
              strokeOpacity="0.12"
              strokeWidth="1.5"
            />
            <circle
              cx="16"
              cy="16"
              r="14"
              stroke="currentColor"
              strokeWidth="1.75"
              strokeLinecap="round"
              strokeDasharray="66 22"
            />
          </svg>
          <span
            aria-hidden="true"
            data-ai-sparkles="true"
            className={cn(
              "flex items-center justify-center text-foreground",
              isInitializing && "motion-safe:animate-pulse"
            )}
          >
            <SparklesIcon size={15} />
          </span>
        </>
      ) : (
        <div className="flex size-8 items-center justify-center rounded-full bg-primary/10 text-primary ring-1 ring-border/50 shadow-2xs">
          <SparklesIcon size={15} />
        </div>
      )}
    </div>
  );
}

function WaitingText({ text }: { text?: string }) {
  const { t } = useTranslation();
  const displayText = text || t("aiPlanner.thinking");

  return (
    <div className="flex min-h-[calc(15px*1.6)] min-w-0 items-center text-[15px] leading-[1.6]">
      <Shimmer
        as="span"
        className="font-medium whitespace-normal break-words"
        duration={1}
      >
        {displayText}
      </Shimmer>
    </div>
  );
}

function ActiveAgentStatus({ message }: { message: ChatMessage }) {
  const { t, locale } = useTranslation();
  const activeToolPart = [...(message.parts ?? [])].reverse().find((p: any) => {
    return (
      p.state === "call" ||
      p.state === "input-available" ||
      p.toolInvocation?.state === "call"
    );
  }) as any;

  const hasText = Boolean(
    message.parts?.some((p) => p.type === "text" && p.text?.trim().length > 0)
  );

  // Once text is actively streaming and no tool call is running, avoid rendering a bouncing status box underneath it.
  if (hasText && !activeToolPart) {
    return null;
  }

  let statusText = t("aiPlanner.thinkingAndPreparing");
  if (activeToolPart) {
    const toolName =
      activeToolPart.type?.replace("tool-", "") ||
      activeToolPart.toolInvocation?.toolName;
    if (toolName === "createTripProposal") {
      const dest =
        activeToolPart.input?.destination ||
        activeToolPart.toolInvocation?.args?.destination;
      const days =
        activeToolPart.input?.durationDays ||
        activeToolPart.toolInvocation?.args?.durationDays;
      const details = (dest ? ` cho ${dest}` : "") + (days ? ` (${days} ngày)` : "");
      statusText = t("aiPlanner.designingItinerary", { details });
    } else if (toolName === "prepareTripCandidates") {
      const dest =
        activeToolPart.input?.destination ||
        activeToolPart.toolInvocation?.args?.destination;
      statusText = dest
        ? locale === "vi"
          ? `Đang chọn lọc địa điểm phù hợp tại ${dest}...`
          : `Curating personalized places in ${dest}...`
        : locale === "vi"
          ? "Đang chọn lọc địa điểm phù hợp với gu của bạn..."
          : "Curating personalized places for your trip...";
    } else if (
      toolName === "addItineraryItems" ||
      toolName === "replaceDayItinerary" ||
      toolName === "manageItineraryDays" ||
      toolName === "replaceItineraryItem" ||
      toolName === "updateItineraryItem" ||
      toolName === "removeItineraryItem" ||
      toolName === "reorderItineraryItems"
    ) {
      statusText =
        locale === "vi"
          ? "Đang cập nhật lịch trình vào chuyến đi..."
          : "Updating your trip itinerary...";
    } else if (toolName === "updateTripDetails") {
      statusText = t("aiPlanner.updatingTripInfo");
    } else if (toolName === "recommendPlaces") {
      const dest =
        activeToolPart.input?.destination ||
        activeToolPart.toolInvocation?.args?.destination;
      statusText = dest
        ? `Đang tuyển chọn các địa điểm nổi bật tại ${dest}...`
        : "Đang tuyển chọn các địa điểm phù hợp...";
    } else if (toolName === "searchPartnerStaysAndRentals") {
      const dest =
        activeToolPart.input?.destination ||
        activeToolPart.toolInvocation?.args?.destination;
      statusText = dest
        ? t("trip.partnerRecs.searchingPartnerServicesFor", { destination: dest })
        : t("trip.partnerRecs.searchingPartnerServices");
    } else if (toolName === "searchPlaces") {
      const q =
        activeToolPart.input?.query ||
        activeToolPart.toolInvocation?.args?.query;
      statusText = q
        ? t("aiPlanner.searchingPlacesFor", { query: q })
        : t("aiPlanner.searchingTopPlaces");
    } else if (toolName === "updateTripPlanningBrief") {
      statusText = t("aiPlanner.updatingTripInfo");
    } else if (toolName === "getWeather") {
      const city =
        activeToolPart.input?.city ||
        activeToolPart.toolInvocation?.args?.city;
      statusText = city
        ? t("aiPlanner.gettingWeatherFor", { city })
        : t("aiPlanner.gettingWeather");
    }
  } else {
    const hasProposal = message.parts?.some(
      (p: any) =>
        p.type === "tool-createTripProposal" ||
        p.toolInvocation?.toolName === "createTripProposal"
    );
    const hasCandidates = message.parts?.some(
      (p: any) =>
        p.type === "tool-prepareTripCandidates" ||
        p.toolInvocation?.toolName === "prepareTripCandidates"
    );
    const hasRecommend = message.parts?.some(
      (p: any) =>
        p.type === "tool-recommendPlaces" ||
        p.toolInvocation?.toolName === "recommendPlaces"
    );
    const hasSearch = message.parts?.some(
      (p: any) =>
        p.type === "tool-searchPlaces" ||
        p.toolInvocation?.toolName === "searchPlaces"
    );
    if (hasProposal) {
      statusText = !hasText
        ? locale === "vi"
          ? "Đã lưu lịch trình — đang viết lưu ý thực tế cho bạn..."
          : "Itinerary saved — writing practical tips for your trip..."
        : t("aiPlanner.optimizingItinerary");
    } else if (hasCandidates || hasRecommend) {
      statusText =
        locale === "vi"
          ? "Đang hoàn thiện gợi ý & chuẩn bị bước tiếp theo..."
          : "Organizing recommendations and preparing next step...";
    } else if (hasSearch) {
      statusText = t("aiPlanner.aggregatingPlaces");
    } else {
      statusText = t("aiPlanner.thinkingAndPreparing");
    }
  }

  return (
    <div className="flex items-center gap-2.5 text-xs text-muted-foreground bg-muted/30 border border-border/50 rounded-xl px-3.5 py-2 my-1.5 w-fit">
      <span
        aria-hidden="true"
        className="size-1.5 rounded-full bg-primary/75 motion-safe:animate-pulse shrink-0"
      />
      <Shimmer
        as="span"
        duration={1.2}
        className="font-medium whitespace-normal break-words"
      >
        {statusText}
      </Shimmer>
    </div>
  );
}

const PurePreviewMessage = ({
  chatId,
  activeTrip,
  tripPreferences,
  message,
  isLoading,
  onEdit,
  onQuickReply,
  showRefinementChips,
}: {
  chatId?: string;
  activeTrip?: { id: string; name: string } | null;
  tripPreferences?: TripPreferences;
  message: ChatMessage;
  isLoading?: boolean;
  setMessages?: UseChatHelpers<ChatMessage>["setMessages"];
  regenerate?: UseChatHelpers<ChatMessage>["regenerate"];
  onEdit?: (message: ChatMessage) => void;
  onQuickReply?: (prompt: string) => void;
  showRefinementChips?: boolean;
}) => {
  const { t, locale } = useTranslation();
  const { placeMentionTargets, excludedPlaceNames } = usePlaceDetailAction();
  const isUser = message.role === "user";
  const isAssistant = message.role === "assistant";

  const hasAnyContent = message.parts?.some(
    (part) =>
      (part.type === "text" && part.text?.trim().length > 0) ||
      part.type.startsWith("tool-") ||
      part.type === "tool-invocation" ||
      (part as any).type === "data-tripBrief"
  );
  const isThinking = isAssistant && !hasAnyContent;

  const authUser = useAuthStore((state) => state.user);
  const displayAvatar = authUser?.avatar;
  const displayName = resolveUserDisplayName(authUser, t("common.guestUser"));
  const initials = getDisplayInitials(authUser, "TS");

  // Group parts into deterministic slots:
  // 1) weather -> 2) AI text intro & tips -> 3) itinerary proposal -> 4) mutation confirmations -> 5) intake card -> 6) suggested place carousel
  const weatherParts: React.ReactNode[] = [];
  const textParts: React.ReactNode[] = [];
  const proposalParts: React.ReactNode[] = [];
  const mutationConfirmationParts: React.ReactNode[] = [];
  const intakeCardParts: React.ReactNode[] = [];
  const placeCardsParts: React.ReactNode[] = [];

  const GRANULAR_MUTATION_TOOLS = new Set([
    "addItineraryItems",
    "replaceDayItinerary",
    "manageItineraryDays",
    "updateItineraryItem",
    "replaceItineraryItem",
    "removeItineraryItem",
    "reorderItineraryItems",
    "updateTripDetails",
  ]);

  const curatedPlaces: PlaceSearchResult[] = [];
  const proposalSuggestedPlaces: PlaceSearchResult[] = [];
  const fallbackSearchPlaces: PlaceSearchResult[] = [];
  const seenPlaceIds = new Set<string>();
  let customPlaceTitle: string | undefined;
  let activeSearchQuery: string | undefined;
  let isSearchingPlaces = false;
  let readyProposalTitle: string | undefined;

  const hasProposalInMessage = Boolean(
    message.parts?.some(
      (p: any) =>
        p.type === "tool-createTripProposal" ||
        p.toolInvocation?.toolName === "createTripProposal"
    )
  );

  message.parts?.forEach((part, index) => {
    const { type } = part;
    const key = `message-${message.id}-part-${index}`;

    if (type === "text") {
      const textContent = isAssistant
        ? decorateItineraryMarkdown(part.text, {
            placeTargets: placeMentionTargets,
            excludedNames: excludedPlaceNames,
            isStreaming: Boolean(isLoading),
            locale,
          })
        : part.text.replace(/<!--[\s\S]*?-->/g, "").trim();

      if (!textContent) return;

      textParts.push(
        <MessageContent
          className={cn("text-[15px] leading-[1.6]", {
            "w-fit max-w-full overflow-hidden break-words rounded-2xl rounded-tr-xs border border-border/30 bg-gradient-to-br from-secondary to-muted px-4 py-2.5 shadow-[var(--shadow-card)]":
              isUser,
          })}
          data-testid="message-content"
          key={key}
        >
          <MessageResponse
            components={isAssistant ? richMarkdownComponents : undefined}
            isAnimating={Boolean(isLoading) && isAssistant}
          >
            {textContent}
          </MessageResponse>
        </MessageContent>
      );
      return;
    }

    // 1. Weather Tool
    if (
      type === "tool-getWeather" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "getWeather")
    ) {
      const toolPart = part as any;
      const weatherData =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      const city =
        toolPart.input?.city || toolPart.toolInvocation?.args?.city;
      const isCall =
        toolPart.state === "call" ||
        toolPart.state === "input-available" ||
        toolPart.toolInvocation?.state === "call";

      // Only the "current conditions" shape fits the card. A day-by-day forecast (startDate and
      // endDate were passed) has no `current`/`hourly`; the assistant's reply covers it.
      if (
        weatherData &&
        !weatherData.error &&
        weatherData.current &&
        weatherData.hourly
      ) {
        weatherParts.push(
          <div className="w-[min(100%,460px)] my-1.5" key={key}>
            <Weather weatherAtLocation={weatherData} />
          </div>
        );
      } else if (isCall && !isLoading) {
        weatherParts.push(
          <div
            key={key}
            className="flex items-center gap-2 text-xs text-muted-foreground bg-muted/40 border border-border/50 rounded-xl px-3.5 py-2 my-1.5 w-fit"
          >
            <Clock className="size-3.5 text-muted-foreground shrink-0" />
            <span>
              Đang tra cứu dữ liệu thời tiết {city ? `cho ${city}...` : "..."}
            </span>
          </div>
        );
      }
      return;
    }

    // 2a. Recommend Places Tool (AI-curated recommendations)
    if (
      type === "tool-recommendPlaces" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "recommendPlaces")
    ) {
      const toolPart = part as any;
      const placeData =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      const isCall =
        toolPart.state === "call" ||
        toolPart.state === "input-available" ||
        toolPart.toolInvocation?.state === "call";

      if (isCall) {
        isSearchingPlaces = true;
      }

      if (placeData?.title) {
        customPlaceTitle = placeData.title;
      }

      if (placeData && Array.isArray(placeData.places)) {
        for (const place of placeData.places) {
          if (place && place.id && !seenPlaceIds.has(place.id)) {
            seenPlaceIds.add(place.id);
            curatedPlaces.push(place);
          }
        }
      }
      return;
    }

    // 2b. Search Places Tool (Fallback for direct searches)
    if (
      type === "tool-searchPlaces" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "searchPlaces")
    ) {
      const toolPart = part as any;
      const placeData =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      const query =
        toolPart.input?.query || toolPart.toolInvocation?.args?.query;
      const isCall =
        toolPart.state === "call" ||
        toolPart.state === "input-available" ||
        toolPart.toolInvocation?.state === "call";

      if (isCall) {
        isSearchingPlaces = true;
        if (query) activeSearchQuery = query;
      }

      if (placeData && Array.isArray(placeData.places)) {
        for (const place of placeData.places) {
          if (place && place.id && !seenPlaceIds.has(place.id)) {
            seenPlaceIds.add(place.id);
            fallbackSearchPlaces.push(place);
          }
        }
      }
      return;
    }

    // 2c. Direct Bookable Partner Stays & Rentals Tool
    if (
      type === "tool-searchPartnerStaysAndRentals" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "searchPartnerStaysAndRentals")
    ) {
      const toolPart = part as any;
      const partnerData: PartnerServiceCardsData | undefined =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      if (
        partnerData &&
        ((Array.isArray(partnerData.hotels) && partnerData.hotels.length > 0) ||
          (Array.isArray(partnerData.rentals) &&
            partnerData.rentals.length > 0) ||
          (Array.isArray(partnerData.restaurants) &&
            partnerData.restaurants.length > 0))
      ) {
        placeCardsParts.push(
          <PartnerServiceCards
            key={key}
            data={partnerData}
            activeTrip={activeTrip}
            tripPreferences={tripPreferences}
          />
        );
      }
      return;
    }

    // 3. Create Trip Proposal Tool
    if (
      type === "tool-createTripProposal" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "createTripProposal")
    ) {
      const toolPart = part as any;
      const proposal =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      const destination =
        toolPart.input?.destination ||
        toolPart.toolInvocation?.args?.destination;
      const durationDays =
        toolPart.input?.durationDays ||
        toolPart.toolInvocation?.args?.durationDays;
      const isCall =
        toolPart.state === "call" ||
        toolPart.state === "input-available" ||
        toolPart.toolInvocation?.state === "call";

      if (proposal && proposal.proposalId) {
        readyProposalTitle =
          typeof proposal.title === "string" && proposal.title.trim()
            ? proposal.title.trim()
            : typeof proposal.destination === "string" && proposal.destination.trim()
              ? proposal.destination.trim()
              : undefined;
        if (Array.isArray(proposal.suggestedPlaces)) {
          for (const place of proposal.suggestedPlaces) {
            if (place && place.id && !seenPlaceIds.has(place.id)) {
              seenPlaceIds.add(place.id);
              proposalSuggestedPlaces.push(place);
            }
          }
        }
        proposalParts.push(
          <div className="w-full my-1.5" key={key}>
            <ItineraryPreview
              proposal={proposal}
              chatId={chatId}
              variant="chat"
            />
          </div>
        );
      } else if (isCall && !isLoading) {
        proposalParts.push(
          <div
            key={key}
            className="flex items-center gap-2 text-xs text-muted-foreground bg-muted/40 border border-border/50 rounded-xl px-3.5 py-2 my-1.5 w-fit"
          >
            <Clock className="size-3.5 text-muted-foreground shrink-0" />
            <span>
              Đang thiết kế kế hoạch lịch trình{" "}
              {destination ? `cho ${destination}` : ""}
              {durationDays ? ` (${durationDays} ngày)...` : "..."}
            </span>
          </div>
        );
      }
      return;
    }

    // 4. Update Trip Planning Brief Tool or data-tripBrief
    if (
      type === "tool-updateTripPlanningBrief" ||
      (type === "tool-invocation" &&
        (part as any).toolInvocation?.toolName === "updateTripPlanningBrief") ||
      (type as any) === "data-tripBrief"
    ) {
      const toolPart = part as any;
      const state =
        toolPart.output?.state ||
        toolPart.result?.state ||
        toolPart.toolInvocation?.result?.state ||
        ((type as any) === "data-tripBrief" ? toolPart : undefined);

      if (state) {
        intakeCardParts.push(
          <div className="w-full my-2" key={key}>
            <TripIntakeCard
              chatId={chatId}
              initialState={state}
              isLatestMessage={!isLoading}
              hasProposal={hasProposalInMessage}
            />
          </div>
        );
      }
      return;
    }

    // 5. Granular Itinerary & Trip Mutation Tool Confirmations
    const resolvedToolName =
      (typeof type === "string" && type.startsWith("tool-")
        ? type.slice(5)
        : undefined) || (part as any).toolInvocation?.toolName;
    if (resolvedToolName && GRANULAR_MUTATION_TOOLS.has(resolvedToolName)) {
      const toolPart = part as any;
      const result =
        toolPart.output || toolPart.result || toolPart.toolInvocation?.result;
      if (result?.success === true && typeof result?.message === "string" && result.message.trim()) {
        mutationConfirmationParts.push(
          <div
            key={key}
            data-testid={`itinerary-mutation-pill-${resolvedToolName}`}
            className="inline-flex items-center gap-1.5 rounded-full border border-border/60 bg-muted/40 px-3 py-1 text-xs font-medium text-muted-foreground w-fit"
          >
            <CheckCircle2 className="size-3.5 shrink-0 text-primary" aria-hidden="true" />
            <span>{result.message}</span>
          </div>
        );
      }
      return;
    }
  });

  const displayPlaces =
    curatedPlaces.length > 0
      ? curatedPlaces
      : proposalSuggestedPlaces.length > 0
        ? proposalSuggestedPlaces
        : hasProposalInMessage
          ? []
          : fallbackSearchPlaces;

  const resolvedCarouselTitle =
    curatedPlaces.length > 0
      ? customPlaceTitle
      : proposalSuggestedPlaces.length > 0
        ? t("aiPlanner.suggestedIdeasTitle")
        : customPlaceTitle;

  // Render single carousel of suggested places (if any)
  if (displayPlaces.length > 0) {
    placeCardsParts.push(
      <div className="w-full my-2" key={`places-${message.id}`}>
        <PlaceCards
          places={displayPlaces}
          total={displayPlaces.length}
          title={resolvedCarouselTitle}
          activeTrip={activeTrip}
        />
      </div>
    );
  } else if (isSearchingPlaces && !isLoading) {
    placeCardsParts.push(
      <div
        key={`places-loading-${message.id}`}
        className="flex items-center gap-2 text-xs text-muted-foreground bg-muted/40 border border-border/50 rounded-xl px-3.5 py-2 my-1.5 w-fit"
      >
        <Clock className="size-3.5 text-muted-foreground shrink-0" />
        <span>
          {activeSearchQuery
            ? t("aiPlanner.searchingPlacesFor", { query: activeSearchQuery })
            : t("aiPlanner.searchingTopPlaces")}
        </span>
      </div>
    );
  }

  if (!isLoading && isAssistant && textParts.length === 0 && readyProposalTitle) {
    const fallbackNote =
      locale === "vi"
        ? `Lịch trình **${readyProposalTitle}** đã được đồng bộ sang bảng Chuyến đi bên phải — bạn có thể bấm vào từng địa điểm để xem chi tiết hoặc nhắn mình điều chỉnh bất kỳ mục nào.`
        : `Your **${readyProposalTitle}** itinerary is synced to your trip panel — click any stop for details or let me know if you'd like any adjustments.`;
    textParts.push(
      <MessageContent
        className="text-[15px] leading-[1.6]"
        data-testid="message-content"
        key={`fallback-intro-${message.id}`}
      >
        <MessageResponse components={richMarkdownComponents}>
          {fallbackNote}
        </MessageResponse>
      </MessageContent>
    );
  }

  const hasText = textParts.length > 0;
  const hasProposalRendered = proposalParts.length > 0;

  const actions = (
    <MessageActions
      chatId={chatId}
      isLoading={isLoading}
      key={`action-${message.id}`}
      message={message}
      onEdit={onEdit ? () => onEdit(message) : undefined}
    />
  );

  const refinementChips =
    !isLoading && showRefinementChips && readyProposalTitle && onQuickReply ? (
      <div
        className="flex flex-wrap items-center gap-2 pt-1 pb-1.5"
        data-testid="itinerary-refinement-chips"
      >
        <span className="mr-0.5 text-xs font-medium text-muted-foreground">
          {t("aiPlanner.refineSuggestionsTitle")}
        </span>
        {[
          t("aiPlanner.refinePromptHotel"),
          t("aiPlanner.refinePromptRelax"),
          t("aiPlanner.refinePromptFood"),
          t("aiPlanner.refinePromptCost"),
        ].map((chipText) => (
          <Suggestion
            className="h-auto rounded-full border-border/60 bg-muted/30 px-3 py-1.5 text-xs font-normal text-foreground/90 transition-colors hover:border-primary/30 hover:bg-primary/10 hover:text-primary"
            key={chipText}
            onClick={onQuickReply}
            suggestion={chipText}
          >
            {chipText}
          </Suggestion>
        ))}
      </div>
    ) : null;

  const mutationChips =
    mutationConfirmationParts.length > 0 ? (
      <div className="flex flex-wrap items-center gap-1.5 py-0.5">
        {mutationConfirmationParts}
      </div>
    ) : null;

  const content = isThinking ? (
    <WaitingText />
  ) : hasProposalRendered ? (
    <>
      {weatherParts}
      {proposalParts}
      {mutationChips}
      {textParts}
      {isLoading && isAssistant && <ActiveAgentStatus message={message} />}
      {refinementChips}
      {intakeCardParts}
      {(!isLoading || hasText) && placeCardsParts}
      {actions}
    </>
  ) : (
    <>
      {weatherParts}
      {textParts}
      {mutationChips}
      {intakeCardParts}
      {isLoading && isAssistant && <ActiveAgentStatus message={message} />}
      {(!isLoading || hasText) && placeCardsParts}
      {actions}
    </>
  );

  return (
    <div
      className={cn(
        "group/message w-full",
        !isAssistant && "animate-[fade-up_0.25s_cubic-bezier(0.22,1,0.36,1)]"
      )}
      data-role={message.role}
      data-testid={`message-${message.role}`}
    >
      <div
        className={cn(
          isUser
            ? "flex items-start justify-end gap-3 w-full"
            : "flex items-start gap-3 w-full"
        )}
      >
        {isAssistant && (
          <div className="flex h-8 shrink-0 items-center">
            <AiResponseAvatar
              isInitializing={Boolean(isLoading) && isThinking}
              isRunning={Boolean(isLoading)}
            />
          </div>
        )}

        <div
          className={cn(
            "flex min-w-0 flex-col gap-2",
            isAssistant ? "flex-1" : "items-end max-w-[min(85%,60ch)]"
          )}
        >
          {content}
        </div>

        {isUser && (
          <div className="flex h-8 shrink-0 items-center">
            <Avatar className="size-8 rounded-full border border-border/60 shadow-2xs overflow-hidden shrink-0">
              <AvatarImage
                src={displayAvatar}
                alt={displayName}
                className="object-cover"
              />
              <AvatarFallback className="bg-primary/15 text-primary font-semibold text-xs rounded-full">
                {initials || <UserIcon className="size-3.5" />}
              </AvatarFallback>
            </Avatar>
          </div>
        )}
      </div>
    </div>
  );
};

export const PreviewMessage = memo(
  PurePreviewMessage,
  (prevProps, nextProps) => {
    if (prevProps.isLoading !== nextProps.isLoading) return false;
    if (prevProps.chatId !== nextProps.chatId) return false;
    if (prevProps.activeTrip?.id !== nextProps.activeTrip?.id) return false;
    if (prevProps.activeTrip?.name !== nextProps.activeTrip?.name) return false;
    if (prevProps.tripPreferences !== nextProps.tripPreferences) return false;
    if (prevProps.message !== nextProps.message) return false;
    if (prevProps.onEdit !== nextProps.onEdit) return false;
    if (prevProps.onQuickReply !== nextProps.onQuickReply) return false;
    if (prevProps.showRefinementChips !== nextProps.showRefinementChips) return false;
    return true;
  }
);

export const ThinkingMessage = () => (
  <div
    className="group/message w-full"
    data-role="assistant"
    data-testid="message-assistant-loading"
  >
    <div className="flex items-start gap-3 w-full">
      <div className="flex h-8 shrink-0 items-center">
        <AiResponseAvatar isInitializing isRunning />
      </div>

      <WaitingText />
    </div>
  </div>
);
