"use client";

import { useChat } from "@ai-sdk/react";
import { DefaultChatTransport } from "ai";
import {
  createContext,
  type Dispatch,
  type ReactNode,
  type SetStateAction,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  useRef,
} from "react";
import { useParams, useRouter, useSearchParams } from "next/navigation";
import { toast } from "sonner";
import { DEFAULT_CHAT_MODEL } from "@/lib/ai/models";
import type { ChatMessage } from "@/lib/types";
import { useTranslation } from "@/i18n";
import {
  type ChatSession,
  useAiChatSessions,
  useDeleteAiChatMutation,
  useRenameAiChatMutation,
  fetchChatMessagesQueryFn,
  isGenericChatTitle,
} from "./use-ai-chats";
import { aiChatQueryKeys, getQueryClient } from "@/lib/react-query";
import { useAuthStore } from "@/features/auth";
import { aiApiUrl } from "@/lib/ai-service-url";
import { MAX_AI_PROMPT_LENGTH } from "@/lib/pending-ai-prompt";
import { trackEvent } from "@/lib/analytics";
import { authenticatedFetch, requestRefreshToken } from "@/services/api-client";
import type { TripPreferences } from "@/components/chat/modals/trip-preferences-types";

export type { ChatSession };

export type ChatTripContextHint = {
  tripId?: string | null;
  tripPreferences?: TripPreferences;
};

export function isJwtExpired(token: string, skewSeconds = 30): boolean {
  try {
    const payloadPart = token.split(".")[1];
    if (!payloadPart) return true;
    const base64 = payloadPart.replace(/-/g, "+").replace(/_/g, "/");
    const claims = JSON.parse(atob(base64)) as { exp?: number };
    if (typeof claims.exp !== "number") return false;
    return claims.exp <= Math.floor(Date.now() / 1000) + skewSeconds;
  } catch {
    return true;
  }
}

function hasTripPreferences(prefs?: TripPreferences): boolean {
  if (!prefs) return false;
  return Boolean(
    prefs.where?.location?.trim() ||
      prefs.when?.startDate ||
      prefs.when?.durationDays ||
      (prefs.when?.flexibleMonths && prefs.when.flexibleMonths.length > 0) ||
      prefs.who ||
      prefs.budget,
  );
}

export function buildChatRequestBody(input: {
  chatId: string;
  lastMessage: unknown;
  modelId: string;
  hint: ChatTripContextHint;
  locale?: string;
}) {
  return {
    id: input.chatId,
    chatId: input.chatId,
    message: input.lastMessage,
    selectedChatModel: input.modelId,
    selectedModel: input.modelId,
    ...(input.locale ? { locale: input.locale } : {}),
    ...(input.hint.tripId ? { tripId: input.hint.tripId } : {}),
    ...(hasTripPreferences(input.hint.tripPreferences)
      ? { tripPreferences: input.hint.tripPreferences }
      : {}),
  };
}

export async function chatAuthenticatedFetch(
  input: RequestInfo | URL,
  init?: RequestInit,
): Promise<Response> {
  const { accessToken, isAuthenticated } = useAuthStore.getState();
  if (isAuthenticated && (!accessToken || isJwtExpired(accessToken))) {
    await requestRefreshToken().catch(() => undefined);
  }
  const url =
    typeof input === "string"
      ? input
      : input instanceof URL
        ? input.toString()
        : input.url;
  return authenticatedFetch(url, init);
}

type ActiveChatContextValue = {
  chatId: string;
  chatTitle: string;
  messages: ChatMessage[];
  setMessages: (messages: ChatMessage[] | ((messages: ChatMessage[]) => ChatMessage[])) => void;
  sendMessage: (message: { parts: { text: string; type: "text" }[]; role: "user" }) => void;
  status: "submitted" | "streaming" | "ready" | "error";
  stop: () => void;
  regenerate: (options?: { messageId?: string } & Record<string, unknown>) => Promise<void>;
  input: string;
  setInput: Dispatch<SetStateAction<string>>;
  currentModelId: string;
  setCurrentModelId: (id: string) => void;
  chatList: ChatSession[];
  loadChat: (chat: ChatSession) => Promise<void>;
  startNewChat: () => void;
  deleteChat: (chatId: string) => Promise<void>;
  renameChat: (newTitle: string) => Promise<void>;
  syncTripContext: (hint: ChatTripContextHint) => void;
  isBackendReady: boolean | null;
  refreshChats: () => Promise<void>;
  isHistoryLoading: boolean;
};

const ActiveChatContext = createContext<ActiveChatContextValue | null>(null);

function generateUUID(): string {
  if (typeof crypto !== "undefined" && crypto.randomUUID) {
    return crypto.randomUUID();
  }
  return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    const v = c === "x" ? r : (r & 0x3) | 0x8;
    return v.toString(16);
  });
}

export function ActiveChatProvider({
  children,
  initialChatId,
}: {
  children: ReactNode;
  initialChatId?: string;
}) {
  const router = useRouter();
  const params = useParams<{ chatId?: string }>();
  const searchParams = useSearchParams();
  const { t, locale } = useTranslation();

  const resolvedChatId =
    initialChatId || params?.chatId || searchParams?.get("chatId") || null;
  const isExistingChat = !!resolvedChatId;

  const [chatId, setChatId] = useState<string>(() => resolvedChatId || generateUUID());
  const [isHistoryLoading, setIsHistoryLoading] = useState<boolean>(() => isExistingChat);
  const [currentModelId, setCurrentModelId] = useState(DEFAULT_CHAT_MODEL);
  const [input, setInput] = useState("");
  const [isBackendReady, setIsBackendReady] = useState<boolean | null>(null);

  // TanStack React Query for Chat List
  const { data: serverChats, refetch: refetchChatSessions } = useAiChatSessions();
  const deleteMutation = useDeleteAiChatMutation();

  const chatList = useMemo(() => serverChats || [], [serverChats]);

  // Check backend health
  const checkHealth = useCallback(async () => {
    try {
      const res = await fetch(aiApiUrl("/health"));
      setIsBackendReady(res.ok);
    } catch {
      setIsBackendReady(false);
    }
  }, []);

  const refreshChats = useCallback(async () => {
    await refetchChatSessions();
  }, [refetchChatSessions]);

  useEffect(() => {
    checkHealth();
  }, [checkHealth]);

  const authUser = useAuthStore((state) => state.user);
  const accessToken = useAuthStore((state) => state.accessToken);
  const currentUserId = authUser?.id || "guest";
  const tripContextHintRef = useRef<ChatTripContextHint>({});
  const localeRef = useRef<string>(locale);
  const tRef = useRef(t);

  useEffect(() => {
    localeRef.current = locale;
  }, [locale]);

  useEffect(() => {
    tRef.current = t;
  }, [t]);

  const syncTripContext = useCallback((hint: ChatTripContextHint) => {
    tripContextHintRef.current = hint;
  }, []);

  const transport = useMemo(
    () =>
      new DefaultChatTransport({
        api: aiApiUrl("/chat"),
        fetch: chatAuthenticatedFetch,
        headers: {
          "X-User-Id": currentUserId,
          ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
        },
        prepareSendMessagesRequest(request) {
          const lastMessage = request.messages.at(-1);
          const currentToken = useAuthStore.getState().accessToken;
          const currentUser = useAuthStore.getState().user;
          const hint = tripContextHintRef.current;
          const activeLocale = localeRef.current || "vi";
          return {
            headers: {
              "X-User-Id": currentUser?.id || "guest",
              "Accept-Language": activeLocale,
              ...(currentToken ? { Authorization: `Bearer ${currentToken}` } : {}),
            },
            body: buildChatRequestBody({
              chatId: request.id,
              lastMessage,
              modelId: currentModelId,
              hint,
              locale: activeLocale,
            }),
          };
        },
      }),
    [accessToken, currentModelId, currentUserId]
  );

  // Vercel AI useChat integration
  const {
    messages,
    setMessages,
    sendMessage: rawSendMessage,
    status,
    stop,
    regenerate,
  } = useChat<ChatMessage>({
    id: chatId,
    generateId: generateUUID,
    throttle: 24,
    onError: (error) => {
      console.error("[useChat onError]", error);
      const qc = getQueryClient();
      void qc.invalidateQueries({ queryKey: aiChatQueryKeys.all });
      if (resolvedChatId || chatId) {
        void qc.invalidateQueries({
          queryKey: aiChatQueryKeys.detail(resolvedChatId || chatId),
        });
      }
      const msg = error.message || "";
      if (msg.includes("PROMPT_TOO_LONG")) {
        toast.error(t("chat.errors.promptTooLong", { max: MAX_AI_PROMPT_LENGTH }));
      } else if (
        msg.includes("429") ||
        msg.includes("Too Many Requests") ||
        msg.includes("quota") ||
        msg.includes("Quota exceeded")
      ) {
        toast.error(t("chat.errors.aiRateLimited"));
      } else if (msg.includes("503") || msg.includes("high demand") || msg.includes("UNAVAILABLE")) {
        toast.error(t("chat.errors.aiOverloaded"));
      } else if (msg.includes("Maximum update depth exceeded")) {
        toast.error(t("chat.errors.aiRenderError"));
      } else {
        toast.error(t("chat.errors.aiConnectionError"));
      }
    },
    transport,
    onFinish: () => {
      const qc = getQueryClient();
      void qc.invalidateQueries({ queryKey: aiChatQueryKeys.all });
    },
  });

  // Fetch messages when loading an existing chat
  useEffect(() => {
    let isMounted = true;
    if (resolvedChatId) {
      setIsHistoryLoading(true);
      const queryClient = getQueryClient();
      queryClient
        .fetchQuery({
          queryKey: aiChatQueryKeys.detail(resolvedChatId),
          queryFn: () => fetchChatMessagesQueryFn(resolvedChatId),
          staleTime: 5 * 60 * 1000,
        })
        .then((loaded) => {
          if (isMounted) {
            setMessages(loaded);
            setIsHistoryLoading(false);
          }
        })
        .catch((err) => {
          console.error("Failed to load chat history:", err);
          if (isMounted) {
            setIsHistoryLoading(false);
            toast.error(tRef.current("chat.errors.loadHistoryFailed"));
          }
        });
    } else {
      setIsHistoryLoading(false);
    }

    return () => {
      isMounted = false;
    };
  }, [resolvedChatId, setMessages]);

  const sendMessage = useCallback(
    (msg: { parts: { text: string; type: "text" }[]; role: "user" }) => {
      // If on new chat (/ai-planner) without chatId in URL, update URL bar immediately while keeping query params (e.g. ?tripId=...)
      if (!resolvedChatId && typeof window !== "undefined") {
        window.history.replaceState(
          null,
          "",
          `/ai-planner/${chatId}${window.location.search}`,
        );
      }
      trackEvent("send_ai_prompt", {
        has_trip_context: Object.keys(tripContextHintRef.current).length > 0,
      });
      rawSendMessage(msg as unknown as Parameters<typeof rawSendMessage>[0]);
    },
    [chatId, rawSendMessage, resolvedChatId]
  );

  // Start new chat
  const startNewChat = useCallback(() => {
    stop();
    tripContextHintRef.current = {};
    setChatId(generateUUID());
    setMessages([]);
    setInput("");
    router.push("/ai-planner");
  }, [router, setMessages, stop]);

  // Load a chat from history
  const loadChat = useCallback(
    async (chat: ChatSession) => {
      stop();
      router.push(`/ai-planner/${chat.id}`);
    },
    [router, stop]
  );

  const renameMutation = useRenameAiChatMutation();

  const currentChat = useMemo(
    () => chatList.find((c) => c.id === chatId),
    [chatList, chatId]
  );
  const chatTitle = useMemo(() => {
    if (currentChat?.title && !isGenericChatTitle(currentChat.title)) {
      return currentChat.title;
    }
    return (
      currentChat?.title ||
      (messages.length > 0
        ? t("aiPlanner.defaultItineraryTitle")
        : t("aiPlanner.newChat"))
    );
  }, [currentChat, messages.length, t]);

  // Rename chat
  const renameChat = useCallback(
    async (newTitle: string) => {
      if (!newTitle.trim()) return;
      try {
        await renameMutation.mutateAsync({ chatId, title: newTitle.trim() });
        toast.success(t("aiPlanner.renameSuccess"));
      } catch (err: any) {
        toast.error(err.message || t("chat.errors.renameFailed"));
      }
    },
    [chatId, renameMutation, t]
  );

  // Delete chat
  const deleteChat = useCallback(
    async (targetChatId: string) => {
      try {
        await deleteMutation.mutateAsync(targetChatId);
        if (chatId === targetChatId) {
          startNewChat();
        }
        toast.success(t("aiPlanner.deleteSuccess"));
      } catch {
        toast.error(t("chat.errors.deleteFailed"));
      }
    },
    [chatId, deleteMutation, startNewChat, t]
  );

  const value = useMemo<ActiveChatContextValue>(
    () => ({
      chatId,
      chatTitle,
      messages,
      setMessages,
      sendMessage,
      status,
      stop,
      regenerate,
      input,
      setInput,
      currentModelId,
      setCurrentModelId,
      chatList,
      loadChat,
      startNewChat,
      deleteChat,
      renameChat,
      syncTripContext,
      isBackendReady,
      refreshChats,
      isHistoryLoading,
    }),
    [
      chatId,
      chatTitle,
      messages,
      setMessages,
      sendMessage,
      status,
      stop,
      regenerate,
      input,
      currentModelId,
      chatList,
      loadChat,
      startNewChat,
      deleteChat,
      renameChat,
      syncTripContext,
      isBackendReady,
      refreshChats,
      isHistoryLoading,
    ]
  );

  return (
    <ActiveChatContext.Provider value={value}>
      {children}
    </ActiveChatContext.Provider>
  );
}

export function useActiveChat() {
  const context = useContext(ActiveChatContext);
  if (!context) {
    throw new Error("useActiveChat must be used within ActiveChatProvider");
  }
  return context;
}
