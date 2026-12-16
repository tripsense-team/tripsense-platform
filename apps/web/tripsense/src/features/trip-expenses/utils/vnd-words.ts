const VI_DIGITS = [
  "không",
  "một",
  "hai",
  "ba",
  "bốn",
  "năm",
  "sáu",
  "bảy",
  "tám",
  "chín",
] as const;

const VI_SCALES = ["", "nghìn", "triệu", "tỷ", "nghìn tỷ"] as const;

function readThreeDigitsVi(
  num: number,
  hasHigherNonZeroBlock: boolean,
): string {
  const h = Math.floor(num / 100);
  const t = Math.floor((num % 100) / 10);
  const u = num % 10;

  const parts: string[] = [];

  if (h > 0 || hasHigherNonZeroBlock) {
    parts.push(`${VI_DIGITS[h]} trăm`);
  }

  if (t === 0) {
    if (u > 0) {
      if (h > 0 || hasHigherNonZeroBlock) {
        parts.push("lẻ");
      }
      parts.push(VI_DIGITS[u]);
    }
    return parts.join(" ");
  }

  if (t === 1) {
    parts.push("mười");
    if (u === 5) {
      parts.push("lăm");
    } else if (u > 0) {
      parts.push(VI_DIGITS[u]);
    }
    return parts.join(" ");
  }

  parts.push(`${VI_DIGITS[t]} mươi`);
  if (u === 1) {
    parts.push("mốt");
  } else if (u === 4) {
    parts.push("tư");
  } else if (u === 5) {
    parts.push("lăm");
  } else if (u > 0) {
    parts.push(VI_DIGITS[u]);
  }
  return parts.join(" ");
}

/**
 * Converts a non-negative VND integer into natural Vietnamese words (e.g. 1700000 -> "một triệu bảy trăm nghìn đồng").
 * Crucial for helping elderly travelers verify zero-counts before saving.
 */
export function formatVndInWords(amount: number): string {
  if (!Number.isFinite(amount) || amount < 0) return "";
  const integer = Math.floor(amount);
  if (integer === 0) return "không đồng";
  if (integer > 1_000_000_000_000) return "";

  const blocks: number[] = [];
  let remaining = integer;
  while (remaining > 0) {
    blocks.push(remaining % 1000);
    remaining = Math.floor(remaining / 1000);
  }

  const phrases: string[] = [];
  let seenNonZero = false;
  for (let idx = blocks.length - 1; idx >= 0; idx--) {
    const block = blocks[idx];
    if (block === 0) continue;
    const blockWords = readThreeDigitsVi(block, seenNonZero);
    const scale = VI_SCALES[idx] ?? "";
    phrases.push(scale ? `${blockWords} ${scale}` : blockWords);
    seenNonZero = true;
  }

  return `${phrases.join(" ")} đồng`;
}

export function formatMoneyMinor(
  amountMinor: number,
  currency = "VND",
  currencyScale = 0,
  locale: string = "vi",
): string {
  const code = (currency || "VND").toUpperCase();
  const scale = code === "VND" || code === "JPY" || code === "KRW" ? 0 : currencyScale;
  const major = scale > 0 ? amountMinor / 10 ** scale : amountMinor;
  const numberLocale = locale === "vi" ? "vi-VN" : "en-US";

  if (code === "VND") {
    const sign = major < 0 ? "-" : "";
    return `${sign}${Math.abs(Math.round(major)).toLocaleString(numberLocale)} đ`;
  }

  try {
    return new Intl.NumberFormat(numberLocale, {
      style: "currency",
      currency: code,
      minimumFractionDigits: scale,
      maximumFractionDigits: scale,
    }).format(major);
  } catch {
    return `${major.toLocaleString(numberLocale)} ${code}`;
  }
}

export function formatCompactBadgeMinor(
  netMinor: number,
  currency = "VND",
  currencyScale = 0,
  locale = "vi",
): string {
  if (netMinor === 0) return "";
  const sign = netMinor > 0 ? "+" : "-";
  const abs = Math.abs(netMinor);
  if (currency.toUpperCase() === "VND") {
    if (abs >= 1_000_000) {
      const tr = (abs / 1_000_000).toFixed(abs % 1_000_000 === 0 ? 0 : 2).replace(/\.?0+$/, "");
      return `${sign}${tr}${locale === "vi" ? "tr" : "M"}`;
    }
    if (abs >= 1_000) {
      return `${sign}${Math.round(abs / 1_000)}k`;
    }
  }
  return `${sign}${formatMoneyMinor(abs, currency, currencyScale, locale)}`;
}

/**
 * Suggests quick `.000` completions for VND when user types short prefixes like `170` -> `[170000, 1700000]`.
 */
export function suggestVndQuickAmounts(currentMinor: number, currency = "VND"): number[] {
  if (currency.toUpperCase() !== "VND") return [];
  if (!Number.isFinite(currentMinor) || currentMinor <= 0 || currentMinor >= 100_000) {
    return [];
  }
  const multipliers = [1_000, 10_000, 100_000];
  const suggestions: number[] = [];
  for (const mult of multipliers) {
    const candidate = currentMinor * mult;
    if (
      candidate >= 1_000 &&
      candidate <= 100_000_000 &&
      candidate !== currentMinor &&
      !suggestions.includes(candidate)
    ) {
      suggestions.push(candidate);
    }
  }
  return suggestions.slice(0, 3);
}

export function parseMajorInputToMinor(rawInput: string, currencyScale = 0): number {
  if (!rawInput) return 0;
  if (currencyScale <= 0) {
    const digits = rawInput.replace(/[^\d]/g, "");
    if (!digits) return 0;
    const parsed = Number.parseInt(digits, 10);
    return Number.isSafeInteger(parsed) ? parsed : 0;
  }
  const normalized = rawInput.replace(/,/g, ".").replace(/[^\d.]/g, "");
  const parsed = Number.parseFloat(normalized);
  if (!Number.isFinite(parsed) || parsed <= 0) return 0;
  return Math.round(parsed * 10 ** currencyScale);
}

export function formatMinorForInput(
  amountMinor: number,
  currencyScale = 0,
  locale = "vi",
): string {
  if (!amountMinor || amountMinor <= 0) return "";
  if (currencyScale <= 0) {
    return Math.round(amountMinor).toLocaleString(locale === "vi" ? "vi-VN" : "en-US");
  }
  return (amountMinor / 10 ** currencyScale).toFixed(currencyScale);
}
