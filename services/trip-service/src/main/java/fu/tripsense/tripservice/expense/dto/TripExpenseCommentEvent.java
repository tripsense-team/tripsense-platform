package fu.tripsense.tripservice.expense.dto;

import java.time.Instant;
import java.util.UUID;

/** Invalidation only: never sends comment content, personal expense data or profile details. */
public record TripExpenseCommentEvent(UUID eventId, String type, UUID tripId, UUID expenseId,
    UUID commentId, String action, Instant occurredAt) {
  public static TripExpenseCommentEvent changed(UUID tripId, UUID expenseId, UUID id, String action) {
    return new TripExpenseCommentEvent(UUID.randomUUID(), "COMMENT_CHANGED", tripId, expenseId, id, action, Instant.now());
  }
}
