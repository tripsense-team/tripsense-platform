package fu.tripsense.tripservice.expense.domain;

import java.util.Currency;
import java.util.Locale;

/** Currency scale and default settlement rounding rules (pure domain, no Spring dependencies). */
public final class CurrencyRoundingPolicy {

  public static final String DEFAULT_CURRENCY = "VND";
  public static final long VND_TRANSFER_ROUNDING_MINOR = 1_000L;
  public static final long MAX_AMOUNT_MINOR = 1_000_000_000_000L;

  private CurrencyRoundingPolicy() {}

  public static String normalizeCurrency(String rawCurrency) {
    if (rawCurrency == null || rawCurrency.isBlank()) {
      return DEFAULT_CURRENCY;
    }
    String normalized = rawCurrency.trim().toUpperCase(Locale.ROOT);
    if (normalized.length() != 3 || !normalized.chars().allMatch(c -> c >= 'A' && c <= 'Z')) {
      return DEFAULT_CURRENCY;
    }
    return normalized;
  }

  public static int currencyScale(String currencyCode) {
    String code = normalizeCurrency(currencyCode);
    if ("VND".equals(code) || "JPY".equals(code) || "KRW".equals(code)) {
      return 0;
    }
    try {
      int digits = Currency.getInstance(code).getDefaultFractionDigits();
      return Math.max(digits, 0);
    } catch (IllegalArgumentException ignored) {
      return 0;
    }
  }

  public static long defaultTransferRoundingMinor(String currencyCode) {
    String code = normalizeCurrency(currencyCode);
    if ("VND".equals(code)) {
      return VND_TRANSFER_ROUNDING_MINOR;
    }
    return 1L;
  }
}
