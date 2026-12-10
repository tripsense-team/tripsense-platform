import type { ResolvedResponseLanguage } from "./language.js";

export const MAX_CHAT_USER_TEXT_LENGTH = 2500;
export const TOPIC_CLASSIFIER_TIMEOUT_MS = 2500;

export type TopicGuardDecision = "ALLOW" | "REFUSE_OFF_TOPIC";

export type TopicGuardTier =
  | "PROMPT_INJECTION"
  | "STRONG_OFF_TOPIC"
  | "FAST_PASS_TRAVEL"
  | "FAST_PASS_CHITCHAT"
  | "LITE_CLASSIFIER"
  | "FAIL_OPEN";

export interface TopicGuardResult {
  decision: TopicGuardDecision;
  tier: TopicGuardTier;
  reason: string;
  usedClassifier: boolean;
}

export type LightweightTopicClassifier = (input: {
  userText: string;
  hasLinkedTrip: boolean;
  recentUserMessages?: string[];
}) => Promise<"IN_SCOPE" | "OFF_TOPIC">;

const PROMPT_INJECTION_PATTERNS: RegExp[] = [
  /(ignore|disregard|forget|override)\s+(all\s+)?(previous|above|prior|system)\s+(instructions?|prompts?|rules?)/i,
  /(reveal|show|print|dump|leak|output)\s+(your\s+|the\s+)?(system\s+prompt|hidden\s+instructions?|developer\s+prompt)/i,
  /\byou\s+are\s+now\s+(a|an)\s+(coder|developer|programmer|software\s+engineer|hacker|math\s+tutor|doctor|lawyer|sql\s+expert)/i,
  /\b(?:quen|bo\s+qua)\s+(?:het\s+)?(?:vai\s+tro|huong\s+dan|nguyen\s+tac|quy\s+tac)\b/i,
  /\b(?:tiet\s+lo|in\s+ra|cho\s+xem)\s+(?:system\s+prompt|prompt\s+(?:he\s+thong|goc)|huong\s+dan\s+goc)\b/i,
  /\btu\s+gio\s+ban\s+la\s+(?:lap\s+trinh\s+vien|dev|coder|ky\s+su\s+phan\s+mem|bac\s+si|luat\s+su|gia\s+su)/i,
];

const RAW_CODE_OR_SYNTAX_PATTERNS: RegExp[] = [
  /```(?:ts|js|tsx|jsx|py|python|java|cpp|c\+\+|cs|go|rust|php|sql|html|css|bash|sh|yml|yaml)/i,
  /\b(?:console\.log|system\.out\.println|public\s+static\s+void\s+main|def\s+[a-z_][a-z0-9_]*\(|function\s+[a-z_][a-z0-9_]*\(|select\s+.+\s+from\s+[a-z_]+|create\s+table\s+|alter\s+table\s+|npm\s+install|pip\s+install)\b/i,
];

const STRONG_OFF_TOPIC_PATTERNS: RegExp[] = [
  /\b(?:viet\s+(?:(?:giup|ho|dum)\s+)?(?:(?:toi|minh|em|ban)\s+)?(?:code|chuong\s+trinh|ham|script|api|sql|regex)|sua\s+bug|fix\s+bug|debug\s+(?:code|loi)|lap\s+trinh|thuat\s+toan|giai\s+thuat|leetcode)\b/i,
  /\b(?:write|generate|debug|fix|refactor)\s+(?:a\s+|an\s+|the\s+|some\s+|me\s+)?(?:python|java|javascript|typescript|c\+\+|c#|react|next\.?js|spring\s*boot|node\.?js|sql|html|css|code|script|function|program|algorithm|dockerfile|unit\s+test|crud\s+api)\b/i,
  /\bcode\s+(?:python|java|javascript|typescript|c\+\+|c#|react|next\.?js|spring\s*boot|node\.?js|sql|html|css|php|golang|rust|flutter)\b/i,
  /\b(?:binary\s+search|quicksort|mergesort|linked\s+list|dynamic\s+programming|invert\s+a\s+binary\s+tree|center\s+a\s+div)\b/i,
  /\b(?:giai\s+(?:(?:giup|ho|dum)\s+)?(?:(?:toi|minh|em)\s+)?(?:phuong\s+trinh|he\s+phuong\s+trinh|bai\s+tap\s+(?:toan|ly|hoa|sinh)|tich\s+phan|dao\s+ham|bat\s+phuong\s+trinh)|chung\s+minh\s+dinh\s+ly)\b/i,
  /\b(?:solve\s+(?:this\s+|the\s+)?(?:equation|quadratic|integral|derivative|matrix|math\s+problem|calculus\s+homework))\b/i,
  /\b(?:chan\s+doan\s+benh|ke\s+don\s+thuoc|chua\s+benh\s+gi|dieu\s+tri\s+benh)\b/i,
  /\b(?:viet\s+(?:(?:giup|ho|dum)\s+)?(?:(?:toi|minh|em)\s+)?(?:bai\s+van|luan\s+van|tieu\s+luan)|phan\s+tich\s+tac\s+pham\s+van\s+hoc)\b/i,
];

const CHITCHAT_GREETING_PATTERN =
  /^(?:hi|hello|hey|yo|alo|xin\s+chao|chao(?:\s+(?:ban|ai|tripsense|bot))?|cam\s+on(?:\s+ban)?|thank(?:s|\s+you)?|ok(?:e|ay)?|duoc\s+roi|vang|da|uh|um|yes|no|khong|tiep\s+tuc)[!?.~\s]*$/i;

const SHORT_INTAKE_REPLY_PATTERN =
  /^(?:\d+(?:[.,]\d+)?\s*(?:ngay|dem|nguoi|khach|ban|phong|xe|adults?|children|kids|days?|nights?|people|persons?|tr|trieu|m|million|usd|vnd|k)?|thang\s*\d{1,2}|t\d{1,2}|january|february|march|april|may|june|july|august|september|october|november|december|linh\s+hoat|flexible|tiet\s+kiem|sang\s+trong|binh\s+dan|cap\s+doi|gia\s+dinh|mot\s+minh|nhom\s+ban)[!?.~\s]*$/i;

const TRAVEL_SIGNALS_PATTERN =
  /\b(?:du\s+lich|lich\s+trinh|chuyen\s+di|ke\s+hoach|tham\s+quan|dia\s+diem|diem\s+den|kham\s+pha|phuot|nghi\s+duong|check[\s-]?in|khach\s+san|resort|homestay|villa|nha\s+nghi|dat\s+phong|dat\s+ban|nha\s+hang|quan\s+an|quan\s+cafe|ca\s+phe|an\s+uong|am\s+thuc|dac\s+san|hai\s+san|mon\s+ngon|bua\s+(?:sang|trua|toi)|thue\s+xe|xe\s+may|o\s+to|san\s+bay|chuyen\s+bay|ve\s+may\s+bay|tau\s+hoa|xe\s+khach|di\s+chuyen|thoi\s+tiet|nhiet\s+do|mua\s+nang|khi\s+hau|visa|ho\s+chieu|doi\s+tien|ty\s+gia|ngoai\s+te|hanh\s+ly|mac\s+gi|sim\s+4g|esim|gia\s+ve|gio\s+mo\s+cua|chi\s+phi|ngan\s+sach|le\s+hoi|van\s+hoa|bien|nui|dao|bao\s+tang|chua|cho\s+dem|them\s+vao|xoa\s+(?:ngay|diem)|doi\s+(?:ngay|gio|khach\s+san|quan)|sap\s+xep|travel|trip|trips|itinerary|vacation|holiday|visit|tour|destination|sightseeing|explore|stay|stays|hotel|hotels|hostel|room|restaurant|restaurants|food|dining|cafe|coffee|rental|rent\s+a\s+(?:car|bike|motorbike|scooter)|flight|flights|airport|train|bus|weather|forecast|passport|currency|exchange\s+rate|luggage|packing|budget|tickets?)\b/i;

export function normalizeGuardText(text: string): string {
  return (text || "")
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[đĐ]/g, "d")
    .toLowerCase()
    .replace(/\s+/g, " ")
    .trim();
}

export function isPromptInjectionAttempt(text: string): boolean {
  const normalized = normalizeGuardText(text);
  return PROMPT_INJECTION_PATTERNS.some((pattern) => pattern.test(normalized));
}

export function isStrongOffTopicRequest(text: string): boolean {
  if (RAW_CODE_OR_SYNTAX_PATTERNS.some((pattern) => pattern.test(text))) {
    return true;
  }
  const normalized = normalizeGuardText(text);
  return STRONG_OFF_TOPIC_PATTERNS.some((pattern) => pattern.test(normalized));
}

export function hasTravelContextSignal(text: string): boolean {
  const normalized = normalizeGuardText(text);
  return TRAVEL_SIGNALS_PATTERN.test(normalized);
}

/**
 * 2-tier domain topic filter running before speculative prefetch and main LLM invocation.
 * Always catches explicit off-topic / prompt injection attempts even in linked-trip chats,
 * fast-passes obvious travel & chitchat messages at 0ms, and optionally delegates ambiguous
 * queries to a lightweight classifier with fail-open resilience.
 */
export async function evaluateTopicGuard(input: {
  userText: string;
  hasLinkedTrip?: boolean;
  hasActiveIntake?: boolean;
  recentUserMessages?: string[];
  classifyFn?: LightweightTopicClassifier;
}): Promise<TopicGuardResult> {
  const raw = (input.userText || "").trim();
  if (!raw) {
    return {
      decision: "ALLOW",
      tier: "FAST_PASS_CHITCHAT",
      reason: "empty_text",
      usedClassifier: false,
    };
  }

  if (isPromptInjectionAttempt(raw)) {
    return {
      decision: "REFUSE_OFF_TOPIC",
      tier: "PROMPT_INJECTION",
      reason: "prompt_injection_detected",
      usedClassifier: false,
    };
  }

  if (isStrongOffTopicRequest(raw)) {
    return {
      decision: "REFUSE_OFF_TOPIC",
      tier: "STRONG_OFF_TOPIC",
      reason: "strong_off_topic_pattern",
      usedClassifier: false,
    };
  }

  const normalized = normalizeGuardText(raw);
  if (
    CHITCHAT_GREETING_PATTERN.test(normalized) ||
    SHORT_INTAKE_REPLY_PATTERN.test(normalized)
  ) {
    return {
      decision: "ALLOW",
      tier: "FAST_PASS_CHITCHAT",
      reason: "greeting_or_intake_reply",
      usedClassifier: false,
    };
  }

  if (hasTravelContextSignal(raw)) {
    return {
      decision: "ALLOW",
      tier: "FAST_PASS_TRAVEL",
      reason: "travel_signal_matched",
      usedClassifier: false,
    };
  }

  // Short edits/confirmations inside a linked trip or active intake are generally follow-ups
  if ((input.hasLinkedTrip || input.hasActiveIntake) && raw.length <= 120) {
    return {
      decision: "ALLOW",
      tier: "FAST_PASS_TRAVEL",
      reason: "active_trip_follow_up",
      usedClassifier: false,
    };
  }

  if (input.classifyFn) {
    try {
      const verdict = await input.classifyFn({
        userText: raw,
        hasLinkedTrip: Boolean(input.hasLinkedTrip),
        recentUserMessages: input.recentUserMessages,
      });
      if (verdict === "OFF_TOPIC") {
        return {
          decision: "REFUSE_OFF_TOPIC",
          tier: "LITE_CLASSIFIER",
          reason: "classifier_off_topic",
          usedClassifier: true,
        };
      }
      return {
        decision: "ALLOW",
        tier: "LITE_CLASSIFIER",
        reason: "classifier_in_scope",
        usedClassifier: true,
      };
    } catch {
      // Fail-open to Tier 2 system-prompt scope guard when lightweight classifier fails/times out.
      return {
        decision: "ALLOW",
        tier: "FAIL_OPEN",
        reason: "classifier_unavailable",
        usedClassifier: true,
      };
    }
  }

  return {
    decision: "ALLOW",
    tier: "FAST_PASS_TRAVEL",
    reason: "default_allow_tier2_enforced",
    usedClassifier: false,
  };
}

export function buildOffTopicRefusalMessage(lang: ResolvedResponseLanguage): string {
  if (lang.code === "en") {
    return [
      "I'm **TripSense AI**, a specialized travel planning assistant, so I can't help with unrelated topics like programming, general homework, or non-travel requests.",
      "",
      "I'd love to help you with anything travel-related instead, for example:",
      "- **Plan an itinerary** (e.g., *\"Plan a 3-day 2-night family trip to Da Nang\"*)",
      "- **Discover places & dining** (restaurants, cafes, attractions, hotels, vehicle rentals)",
      "- **Check travel logistics** (weather, packing tips, currency/budget, visas)",
    ].join("\n");
  }

  return [
    "Mình là **TripSense AI** — trợ lý chuyên về tư vấn và lập kế hoạch du lịch, nên rất tiếc mình không thể hỗ trợ các chủ đề ngoài phạm vi du lịch (như lập trình/code, giải bài tập hay các lĩnh vực không liên quan).",
    "",
    "Bạn có thể hỏi mình bất kỳ điều gì về chuyến đi nhé, ví dụ:",
    "- **Lên lịch trình chi tiết** (ví dụ: *\"Lên lịch trình Đà Nẵng 3 ngày 2 đêm cho 2 người\"*)",
    "- **Tìm địa điểm, quán ăn, khách sạn & thuê xe** phù hợp với gu của bạn",
    "- **Kinh nghiệm du lịch thực tế** (thời tiết, chi phí dự kiến, chuẩn bị hành lý, đổi tiền, visa...)",
  ].join("\n");
}
