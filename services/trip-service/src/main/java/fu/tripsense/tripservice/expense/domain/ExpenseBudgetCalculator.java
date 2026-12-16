package fu.tripsense.tripservice.expense.domain;

import java.math.BigDecimal;
import java.math.BigInteger;

/** Exact group-budget arithmetic. Settlement transfers and personal spending are excluded by callers. */
public final class ExpenseBudgetCalculator {
  private ExpenseBudgetCalculator() {}

  public enum Status { UNSET, NORMAL, NEAR_LIMIT, AT_LIMIT, OVER_BUDGET, CURRENCY_MISMATCH }

  public record Summary(String currency, Long budgetMinor, long spentMinor, Long remainingMinor,
      Long overrunMinor, String usedBasisPoints, Status status) {}

  public record Impact(Summary current, Summary projected, long ledgerRevision) {}

  public static Summary calculate(BigDecimal amount, String budgetCurrency, String ledgerCurrency, long spent) {
    String currency = CurrencyRoundingPolicy.normalizeCurrency(ledgerCurrency);
    if (amount == null || amount.signum() <= 0) {
      return new Summary(currency, null, spent, null, null, null, Status.UNSET);
    }
    if (!currency.equals(CurrencyRoundingPolicy.normalizeCurrency(budgetCurrency))) {
      return new Summary(currency, null, spent, null, null, null, Status.CURRENCY_MISMATCH);
    }
    long budget = toMinor(amount, currency);
    BigInteger spentValue = BigInteger.valueOf(spent);
    BigInteger budgetValue = BigInteger.valueOf(budget);
    Status status = spent > budget ? Status.OVER_BUDGET : spent == budget ? Status.AT_LIMIT
        : spentValue.multiply(BigInteger.valueOf(100)).compareTo(budgetValue.multiply(BigInteger.valueOf(80))) >= 0
            ? Status.NEAR_LIMIT : Status.NORMAL;
    long remaining = Math.subtractExact(budget, spent);
    return new Summary(currency, budget, spent, remaining, Math.max(-remaining, 0),
        spentValue.multiply(BigInteger.valueOf(10_000)).divide(budgetValue).toString(), status);
  }

  public static long toMinor(BigDecimal amount, String currency) {
    return amount.movePointRight(CurrencyRoundingPolicy.currencyScale(currency)).longValueExact();
  }
}
