package fu.tripsense.tripservice.expense.dto;

import fu.tripsense.tripservice.expense.domain.SettlementOptimizer;
import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import fu.tripsense.tripservice.expense.enums.ExpenseCategory;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import fu.tripsense.tripservice.expense.enums.ParticipantAgeGroup;
import fu.tripsense.tripservice.expense.enums.ParticipantKind;
import fu.tripsense.tripservice.expense.enums.ParticipantStatus;
import fu.tripsense.tripservice.expense.enums.SettlementStatus;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class ExpenseLedgerDtos {

  private ExpenseLedgerDtos() {}

  // --- Requests ---

  public record CreateParticipantRequest(
      @NotBlank @Size(max = 80) String displayName,
      ParticipantAgeGroup ageGroup,
      BigDecimal defaultWeight,
      UUID settleViaParticipantId) {}

  public record UpdateParticipantRequest(
      @Size(max = 80) String displayName,
      ParticipantAgeGroup ageGroup,
      BigDecimal defaultWeight,
      UUID settleViaParticipantId,
      Boolean clearSettleVia) {}

  public record ShareInputDto(
      @NotNull UUID participantId, BigDecimal weight, Long amountMinor) {}

  public record ItemInputDto(
      @NotNull SplitCalculator.ItemKind kind,
      @NotBlank @Size(max = 120) String label,
      @NotNull @Min(0) @Max(1_000_000_000_000L) Long amountMinor,
      List<@Valid ShareInputDto> shares) {}

  public record UpsertExpenseRequest(
      UUID clientRequestId,
      Long version,
      @NotBlank @Size(max = 120) String title,
      @NotNull ExpenseCategory category,
      @NotNull @Min(1) @Max(1_000_000_000_000L) Long amountMinor,
      Instant spentAt,
      @NotNull ExpenseVisibility visibility,
      @NotNull UUID payerParticipantId,
      @NotNull SplitCalculator.SplitMethod splitMethod,
      @Size(max = 50) List<@Valid ShareInputDto> shares,
      @Size(max = 100) List<@Valid ItemInputDto> items,
      @Size(max = 500) String note) {}

  public record CreateSettlementRequest(
      @NotNull UUID clientRequestId,
      @NotNull UUID fromParticipantId,
      @NotNull UUID toParticipantId,
      @NotNull @Min(1) @Max(1_000_000_000_000L) Long amountMinor,
      @Size(max = 300) String note) {}

  public record RejectSettlementRequest(@Size(max = 300) String note) {}

  // --- Responses ---

  public record ParticipantDto(
      UUID id,
      ParticipantKind kind,
      UUID userId,
      String displayName,
      ParticipantAgeGroup ageGroup,
      String defaultWeight,
      UUID settleViaParticipantId,
      UUID managedByUserId,
      ParticipantStatus status,
      int sortOrder) {}

  public record HouseholdDto(
      UUID representativeParticipantId,
      List<UUID> memberParticipantIds,
      long paidMinor,
      long owedMinor,
      long sentConfirmedMinor,
      long receivedConfirmedMinor,
      long pendingNetMinor,
      long netExactMinor,
      long netRoundedMinor,
      long roundingDeltaMinor) {}

  public record SuggestedTransferDto(
      UUID fromParticipantId, UUID toParticipantId, long amountMinor) {}

  public record SettlementPlanDto(
      SettlementOptimizer.Algorithm algorithm, List<SuggestedTransferDto> transfers) {}

  public record SettlementDto(
      UUID id,
      UUID fromParticipantId,
      UUID toParticipantId,
      long amountMinor,
      SettlementStatus status,
      String note,
      UUID recordedByUserId,
      UUID resolvedByUserId,
      Instant resolvedAt,
      long version,
      Instant createdAt) {}

  public record MyLedgerSummaryDto(
      UUID participantId,
      UUID representativeParticipantId,
      long householdNetRoundedMinor,
      long householdNetExactMinor,
      boolean isOwner) {}

  public record ExpenseLedgerOverviewDto(
      long revision,
      String currency,
      int currencyScale,
      long transferRoundingMinor,
      boolean editable,
      long totalGroupSpentMinor,
      List<ParticipantDto> participants,
      List<HouseholdDto> households,
      SettlementPlanDto plan,
      List<SettlementDto> settlements,
      MyLedgerSummaryDto me,
      fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Summary budget,
      String ledgerState,
      ExpenseCollaborationDtos.FinalizationSummary currentFinalization,
      long generalCommentCount) {
    public ExpenseLedgerOverviewDto(long revision, String currency, int currencyScale, long transferRoundingMinor,
        boolean editable, long totalGroupSpentMinor, List<ParticipantDto> participants, List<HouseholdDto> households,
        SettlementPlanDto plan, List<SettlementDto> settlements, MyLedgerSummaryDto me) {
      this(revision,currency,currencyScale,transferRoundingMinor,editable,totalGroupSpentMinor,
          participants,households,plan,settlements,me,null,"OPEN",null,0);
    }
  }

  public record ExplanationLineDto(
      String label, String weight, String totalWeight, long amountMinor) {}

  public record ExpenseItemShareDto(UUID participantId, String weight, long itemShareMinor) {}

  public record ExpenseItemDto(
      UUID id,
      SplitCalculator.ItemKind kind,
      String label,
      long amountMinor,
      int sortOrder,
      List<ExpenseItemShareDto> shares) {}

  public record ExpenseShareDto(
      UUID participantId,
      String weight,
      long shareMinor,
      long roundingAdjustmentMinor,
      List<ExplanationLineDto> explanation) {}

  public record ExpenseDto(
      UUID id,
      Long version,
      String title,
      ExpenseCategory category,
      long amountMinor,
      String currency,
      Instant spentAt,
      ExpenseVisibility visibility,
      SplitCalculator.SplitMethod splitMethod,
      UUID payerParticipantId,
      UUID createdByUserId,
      String note,
      List<ExpenseShareDto> shares,
      List<ExpenseItemDto> items,
      Instant createdAt,
      Instant updatedAt,
      fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Impact budgetImpact,
      long commentCount) {
    public ExpenseDto(UUID id, Long version, String title, ExpenseCategory category, long amountMinor,
        String currency, Instant spentAt, ExpenseVisibility visibility, SplitCalculator.SplitMethod splitMethod,
        UUID payerParticipantId, UUID createdByUserId, String note, List<ExpenseShareDto> shares,
        List<ExpenseItemDto> items, Instant createdAt, Instant updatedAt) {
      this(id,version,title,category,amountMinor,currency,spentAt,visibility,splitMethod,payerParticipantId,
          createdByUserId,note,shares,items,createdAt,updatedAt,null,0);
    }
    public ExpenseDto withExtras(fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Impact budget, long count) {
      return new ExpenseDto(id,version,title,category,amountMinor,currency,spentAt,visibility,splitMethod,
          payerParticipantId,createdByUserId,note,shares,items,createdAt,updatedAt,budget,count);
    }
  }

  public record ExpensePageDto(List<ExpenseDto> items, String nextCursor) {}

  public record StatementExpenseLineDto(
      UUID expenseId,
      String title,
      ExpenseCategory category,
      Instant spentAt,
      long totalExpenseMinor,
      UUID payerParticipantId,
      long householdPaidMinor,
      long householdOwedMinor,
      long householdDeltaMinor,
      List<ExplanationLineDto> memberExplanations) {}

  public record HouseholdStatementDto(
      UUID representativeParticipantId,
      List<ParticipantDto> householdMembers,
      String currency,
      long transferRoundingMinor,
      long paidMinor,
      long owedMinor,
      long sentConfirmedMinor,
      long receivedConfirmedMinor,
      long netExactMinor,
      long netRoundedMinor,
      long roundingDeltaMinor,
      List<StatementExpenseLineDto> expenses,
      List<SettlementDto> settlements) {}
}
