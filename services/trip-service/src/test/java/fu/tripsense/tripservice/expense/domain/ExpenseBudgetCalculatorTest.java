package fu.tripsense.tripservice.expense.domain;

import static org.assertj.core.api.Assertions.*;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class ExpenseBudgetCalculatorTest {
  @Test void boundariesAndOverspendingAreExact() {
    assertThat(c(2_399_999).status()).isEqualTo(ExpenseBudgetCalculator.Status.NORMAL);
    assertThat(c(2_400_000).status()).isEqualTo(ExpenseBudgetCalculator.Status.NEAR_LIMIT);
    assertThat(c(3_000_000).status()).isEqualTo(ExpenseBudgetCalculator.Status.AT_LIMIT);
    var over = c(3_110_000);
    assertThat(over.status()).isEqualTo(ExpenseBudgetCalculator.Status.OVER_BUDGET);
    assertThat(over.overrunMinor()).isEqualTo(110_000);
    assertThat(over.remainingMinor()).isEqualTo(-110_000);
    assertThat(over.usedBasisPoints()).isEqualTo("10366");
  }
  @Test void missingBudgetAndDifferentCurrenciesDoNotPretendToBeComparable() {
    assertThat(ExpenseBudgetCalculator.calculate(null,"VND","VND",100).status()).isEqualTo(ExpenseBudgetCalculator.Status.UNSET);
    assertThat(ExpenseBudgetCalculator.calculate(BigDecimal.ZERO,"VND","VND",100).usedBasisPoints()).isNull();
    assertThat(ExpenseBudgetCalculator.calculate(BigDecimal.TEN,"USD","VND",100).status()).isEqualTo(ExpenseBudgetCalculator.Status.CURRENCY_MISMATCH);
    assertThat(ExpenseBudgetCalculator.calculate(new BigDecimal("12.50"),"USD","USD",1250).budgetMinor()).isEqualTo(1250);
  }
  @Test void precisionAndHugeRatiosDoNotSilentlyRoundOrOverflow() {
    assertThatThrownBy(() -> ExpenseBudgetCalculator.toMinor(new BigDecimal("1.01"),"VND")).isInstanceOf(ArithmeticException.class);
    assertThat(ExpenseBudgetCalculator.calculate(BigDecimal.ONE,"VND","VND",2_000_000_000_000_000L).usedBasisPoints())
        .isEqualTo("20000000000000000000");
  }
  private ExpenseBudgetCalculator.Summary c(long spent) {
    return ExpenseBudgetCalculator.calculate(new BigDecimal("3000000"),"VND","VND",spent);
  }
}
