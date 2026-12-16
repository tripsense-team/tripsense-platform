package fu.tripsense.tripservice.expense.domain;

/**
 * Pure domain exception for deterministic split/balance validation errors.
 * Free of Spring/HTTP dependencies; mapped to HTTP 422 at the service/controller boundary.
 */
public final class ExpenseDomainException extends RuntimeException {

  public static final String CODE_SPLIT_MISMATCH = "EXPENSE_SPLIT_MISMATCH";
  public static final String CODE_INVALID_INPUT = "EXPENSE_INVALID_INPUT";

  private final String code;
  private final Long differenceMinor;

  private ExpenseDomainException(String code, String message, Long differenceMinor) {
    super(message);
    this.code = code;
    this.differenceMinor = differenceMinor;
  }

  public static ExpenseDomainException splitMismatch(long differenceMinor, String message) {
    return new ExpenseDomainException(CODE_SPLIT_MISMATCH, message, differenceMinor);
  }

  public static ExpenseDomainException invalidInput(String message) {
    return new ExpenseDomainException(CODE_INVALID_INPUT, message, null);
  }

  public String code() {
    return code;
  }

  public Long differenceMinor() {
    return differenceMinor;
  }
}
