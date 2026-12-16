package fu.tripsense.tripservice.expense.dto;

import fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.*;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.*;

public final class ExpenseCollaborationDtos {
  private ExpenseCollaborationDtos() {}
  public record CreateCommentRequest(@NotNull UUID clientRequestId, @NotBlank @Size(max=1000) String content) {}
  public record UpdateCommentRequest(@NotNull @Min(0) Long version, @NotBlank @Size(max=1000) String content) {}
  public record FinalizeRequest(@NotNull UUID clientRequestId, @NotNull @Min(0) Long expectedRevision) {}
  public record ReopenRequest(@NotNull @Min(0) Long expectedRevision, @NotBlank @Size(max=300) String reason) {}
  public record Author(UUID userId, String displayName, String avatarUrl) {}
  public record CommentDto(UUID id, UUID expenseId, Author author, String content, long version,
      boolean deleted, Instant createdAt, Instant editedAt, boolean canEdit, boolean canDelete) {}
  public record CommentPage(List<CommentDto> items, String nextCursor) {}
  public record FinalizationSummary(UUID id, long revision, Instant createdAt, UUID createdByUserId, boolean isCurrent) {}
  public record FinalizationPage(List<FinalizationSummary> items, String nextCursor) {}
  public record Snapshot(ExpenseBudgetCalculator.Summary budget, long totalGroupSpentMinor, String currency,
      int currencyScale, long transferRoundingMinor, List<HouseholdDto> households, SettlementPlanDto plan) {}
  public record FinalizationDto(UUID id, UUID tripId, long revision, Instant createdAt, UUID createdByUserId,
      boolean isCurrent, ExpenseBudgetCalculator.Summary budget, long totalGroupSpentMinor, String currency,
      int currencyScale, long transferRoundingMinor, List<HouseholdDto> households, SettlementPlanDto plan) {}
}
