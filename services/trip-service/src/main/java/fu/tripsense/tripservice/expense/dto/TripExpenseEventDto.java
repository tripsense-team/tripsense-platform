package fu.tripsense.tripservice.expense.dto;

import java.time.Instant;
import java.util.UUID;

public record TripExpenseEventDto(
    UUID eventId,
    String type,
    UUID tripId,
    long ledgerRevision,
    UUID actorUserId,
    Instant occurredAt) {

  public static TripExpenseEventDto ledgerChanged(UUID tripId, long ledgerRevision, UUID actorUserId) {
    return new TripExpenseEventDto(
        UUID.randomUUID(),
        "EXPENSE_LEDGER_CHANGED",
        tripId,
        ledgerRevision,
        actorUserId,
        Instant.now());
  }
}
