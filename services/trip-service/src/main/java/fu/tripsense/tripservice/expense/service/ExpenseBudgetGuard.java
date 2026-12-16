package fu.tripsense.tripservice.expense.service;

import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.exception.*;
import fu.tripsense.tripservice.expense.domain.*;
import fu.tripsense.tripservice.expense.repository.*;
import fu.tripsense.tripservice.expense.dto.TripExpenseEventDto;
import fu.tripsense.tripservice.service.CollaborationRealtime;
import java.math.BigDecimal;
import java.util.Objects;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** Called with the Trip row locked, before modifying the existing trip budget fields. */
@Component
@RequiredArgsConstructor
public class ExpenseBudgetGuard {
  private final TripExpenseLedgerRepository ledgers;
  private final TripExpenseRepository expenses;
  private final TripSettlementRepository settlements;
  private final CollaborationRealtime realtime;
  private final TripExpenseAuditEventRepository audit;

  public void beforeUpdate(Trip trip, java.util.UUID actorUserId, BigDecimal requestedAmount, String requestedCurrency) {
    BigDecimal amount = requestedAmount != null ? requestedAmount : trip.getBudgetAmount();
    String currency = CurrencyRoundingPolicy.normalizeCurrency(
        requestedCurrency != null ? requestedCurrency : trip.getBudgetCurrency());
    validateBudget(amount, currency);
    boolean changed = !Objects.equals(currency, CurrencyRoundingPolicy.normalizeCurrency(trip.getBudgetCurrency()))
        || (amount == null ? trip.getBudgetAmount() != null
            : trip.getBudgetAmount() == null || amount.compareTo(trip.getBudgetAmount()) != 0);
    if (!changed) return;
    ledgers.findByTripIdForUpdate(trip.getId()).ifPresent(ledger -> {
      if (ledger.getLockedAt() != null) {
        throw new ConflictException("LEDGER_BUDGET_LOCKED", "Reopen the expense ledger before changing its budget");
      }
      if (!currency.equals(ledger.getCurrency())) {
        if (expenses.existsByTripId(trip.getId())
            || !settlements.findByTripIdOrderByCreatedAtDescIdDesc(trip.getId()).isEmpty()) {
          throw new ConflictException("LEDGER_CURRENCY_LOCKED", "A ledger with financial history cannot change currency");
        }
        ledger.setCurrency(currency);
        ledger.setTransferRoundingMinor(CurrencyRoundingPolicy.defaultTransferRoundingMinor(currency));
      }
      ledger.setRevision(ledger.getRevision() + 1);
      ledgers.save(ledger);
      audit.save(fu.tripsense.tripservice.expense.entity.TripExpenseAuditEvent.builder()
          .tripId(trip.getId()).actorUserId(actorUserId).action("BUDGET_CHANGED")
          .entityType("LEDGER").entityId(trip.getId()).personal(false)
          .diff(java.util.Map.of("revision", ledger.getRevision())).build());
      realtime.publishExpenseAfterCommit(TripExpenseEventDto.ledgerChanged(trip.getId(), ledger.getRevision(), actorUserId));
    });
  }

  public static void validateBudget(BigDecimal amount, String currency) {
    if (amount == null || amount.signum() <= 0) return;
    try { ExpenseBudgetCalculator.toMinor(amount, currency); }
    catch (ArithmeticException exception) {
      throw new ValidationException("BUDGET_INVALID_PRECISION", "Budget is not representable in this currency");
    }
  }
}
