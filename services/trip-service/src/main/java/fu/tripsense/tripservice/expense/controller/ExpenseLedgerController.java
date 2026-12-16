package fu.tripsense.tripservice.expense.controller;

import fu.tripsense.tripservice.dto.response.ApiResponse;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateParticipantRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateSettlementRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseLedgerOverviewDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpensePageDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.HouseholdStatementDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ParticipantDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.RejectSettlementRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.SettlementDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.UpdateParticipantRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.UpsertExpenseRequest;
import fu.tripsense.tripservice.expense.enums.ExpenseCategory;
import fu.tripsense.tripservice.expense.service.ExpenseLedgerService;
import fu.tripsense.tripservice.security.CurrentUserProvider;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/trips/{tripId}")
@RequiredArgsConstructor
public class ExpenseLedgerController {

  private final ExpenseLedgerService expenseLedgerService;
  private final CurrentUserProvider currentUserProvider;

  @GetMapping("/expense-ledger")
  public ApiResponse<ExpenseLedgerOverviewDto> getLedgerOverview(@PathVariable UUID tripId) {
    return ApiResponse.success(
        expenseLedgerService.getLedgerOverview(currentUserProvider.userId(), tripId));
  }

  @PostMapping("/expense-participants")
  public ResponseEntity<ApiResponse<ParticipantDto>> createParticipant(
      @PathVariable UUID tripId, @Valid @RequestBody CreateParticipantRequest request) {
    ParticipantDto created =
        expenseLedgerService.createGuestParticipant(
            currentUserProvider.userId(), tripId, request);
    return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.success(created));
  }

  @PatchMapping("/expense-participants/{participantId}")
  public ApiResponse<ParticipantDto> updateParticipant(
      @PathVariable UUID tripId,
      @PathVariable UUID participantId,
      @Valid @RequestBody UpdateParticipantRequest request) {
    return ApiResponse.success(
        expenseLedgerService.updateParticipant(
            currentUserProvider.userId(), tripId, participantId, request));
  }

  @DeleteMapping("/expense-participants/{participantId}")
  public ApiResponse<Void> deleteParticipant(
      @PathVariable UUID tripId, @PathVariable UUID participantId) {
    expenseLedgerService.deleteParticipant(currentUserProvider.userId(), tripId, participantId);
    return ApiResponse.success(null);
  }

  @PostMapping("/expenses/preview")
  public ApiResponse<ExpenseDto> previewExpense(
      @PathVariable UUID tripId, @Valid @RequestBody UpsertExpenseRequest request) {
    return ApiResponse.success(
        expenseLedgerService.previewExpense(currentUserProvider.userId(), tripId, request));
  }

  @PostMapping("/expenses")
  public ResponseEntity<ApiResponse<ExpenseDto>> createExpense(
      @PathVariable UUID tripId, @Valid @RequestBody UpsertExpenseRequest request) {
    ExpenseDto created =
        expenseLedgerService.createExpense(currentUserProvider.userId(), tripId, request);
    return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.success(created));
  }

  @PostMapping("/expenses/{expenseId}/preview")
  public ApiResponse<ExpenseDto> previewExpenseUpdate(@PathVariable UUID tripId,
      @PathVariable UUID expenseId, @Valid @RequestBody UpsertExpenseRequest request) {
    return ApiResponse.success(expenseLedgerService.previewExpenseUpdate(
        currentUserProvider.userId(), tripId, expenseId, request));
  }

  @GetMapping("/expenses")
  public ApiResponse<ExpensePageDto> listExpenses(
      @PathVariable UUID tripId,
      @RequestParam(required = false) ExpenseCategory category,
      @RequestParam(required = false) UUID participantId,
      @RequestParam(required = false) Integer cursor,
      @RequestParam(required = false) Integer limit) {
    return ApiResponse.success(
        expenseLedgerService.listExpenses(
            currentUserProvider.userId(), tripId, category, participantId, cursor, limit));
  }

  @GetMapping("/expenses/{expenseId}")
  public ApiResponse<ExpenseDto> getExpense(
      @PathVariable UUID tripId, @PathVariable UUID expenseId) {
    return ApiResponse.success(
        expenseLedgerService.getExpense(currentUserProvider.userId(), tripId, expenseId));
  }

  @PatchMapping("/expenses/{expenseId}")
  public ApiResponse<ExpenseDto> updateExpense(
      @PathVariable UUID tripId,
      @PathVariable UUID expenseId,
      @Valid @RequestBody UpsertExpenseRequest request) {
    return ApiResponse.success(
        expenseLedgerService.updateExpense(
            currentUserProvider.userId(), tripId, expenseId, request));
  }

  @DeleteMapping("/expenses/{expenseId}")
  public ApiResponse<Void> deleteExpense(
      @PathVariable UUID tripId,
      @PathVariable UUID expenseId,
      @RequestParam(required = false) Long version) {
    expenseLedgerService.deleteExpense(currentUserProvider.userId(), tripId, expenseId, version);
    return ApiResponse.success(null);
  }

  @GetMapping("/expense-participants/{participantId}/statement")
  public ApiResponse<HouseholdStatementDto> getParticipantStatement(
      @PathVariable UUID tripId, @PathVariable UUID participantId) {
    return ApiResponse.success(
        expenseLedgerService.getParticipantStatement(
            currentUserProvider.userId(), tripId, participantId));
  }

  @PostMapping("/settlements")
  public ResponseEntity<ApiResponse<SettlementDto>> createSettlement(
      @PathVariable UUID tripId, @Valid @RequestBody CreateSettlementRequest request) {
    SettlementDto created =
        expenseLedgerService.createSettlement(currentUserProvider.userId(), tripId, request);
    return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.success(created));
  }

  @PostMapping("/settlements/{settlementId}/confirm")
  public ApiResponse<SettlementDto> confirmSettlement(
      @PathVariable UUID tripId, @PathVariable UUID settlementId) {
    return ApiResponse.success(
        expenseLedgerService.confirmSettlement(
            currentUserProvider.userId(), tripId, settlementId));
  }

  @PostMapping("/settlements/{settlementId}/reject")
  public ApiResponse<SettlementDto> rejectSettlement(
      @PathVariable UUID tripId,
      @PathVariable UUID settlementId,
      @Valid @RequestBody(required = false) RejectSettlementRequest request) {
    return ApiResponse.success(
        expenseLedgerService.rejectSettlement(
            currentUserProvider.userId(), tripId, settlementId, request));
  }

  @PostMapping("/settlements/{settlementId}/cancel")
  public ApiResponse<SettlementDto> cancelSettlement(
      @PathVariable UUID tripId, @PathVariable UUID settlementId) {
    return ApiResponse.success(
        expenseLedgerService.cancelSettlement(
            currentUserProvider.userId(), tripId, settlementId));
  }
}
