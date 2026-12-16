package fu.tripsense.tripservice.expense.controller;

import fu.tripsense.tripservice.dto.response.ApiResponse;
import fu.tripsense.tripservice.expense.dto.ExpenseCollaborationDtos.*;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseLedgerOverviewDto;
import fu.tripsense.tripservice.expense.service.*;
import fu.tripsense.tripservice.security.CurrentUserProvider;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/trips/{tripId}")
@RequiredArgsConstructor
public class ExpenseCollaborationController {
  private final ExpenseCommentService comments;
  private final ExpenseFinalizationService finalizations;
  private final CurrentUserProvider user;

  @GetMapping("/expense-ledger/comments")
  public ApiResponse<CommentPage> listGeneral(@PathVariable UUID tripId,
      @RequestParam(required=false) String cursor, @RequestParam(defaultValue="20") int limit) {
    return ApiResponse.success(comments.list(user.userId(), tripId, null, cursor, limit));
  }
  @PostMapping("/expense-ledger/comments")
  public ResponseEntity<ApiResponse<CommentDto>> createGeneral(@PathVariable UUID tripId, @Valid @RequestBody CreateCommentRequest request) {
    return ResponseEntity.status(201).body(ApiResponse.success(comments.create(user.userId(), tripId, null, request)));
  }
  @GetMapping("/expenses/{expenseId}/comments")
  public ApiResponse<CommentPage> listExpense(@PathVariable UUID tripId, @PathVariable UUID expenseId,
      @RequestParam(required=false) String cursor, @RequestParam(defaultValue="20") int limit) {
    return ApiResponse.success(comments.list(user.userId(), tripId, expenseId, cursor, limit));
  }
  @PostMapping("/expenses/{expenseId}/comments")
  public ResponseEntity<ApiResponse<CommentDto>> createExpense(@PathVariable UUID tripId, @PathVariable UUID expenseId,
      @Valid @RequestBody CreateCommentRequest request) {
    return ResponseEntity.status(201).body(ApiResponse.success(comments.create(user.userId(), tripId, expenseId, request)));
  }
  @PatchMapping("/expense-comments/{commentId}")
  public ApiResponse<CommentDto> update(@PathVariable UUID tripId, @PathVariable UUID commentId,
      @Valid @RequestBody UpdateCommentRequest request) {
    return ApiResponse.success(comments.update(user.userId(), tripId, commentId, request));
  }
  @DeleteMapping("/expense-comments/{commentId}")
  public ResponseEntity<Void> delete(@PathVariable UUID tripId, @PathVariable UUID commentId, @RequestParam Long version) {
    comments.delete(user.userId(), tripId, commentId, version);
    return ResponseEntity.noContent().build();
  }
  @PostMapping("/expense-ledger/finalizations")
  public ResponseEntity<ApiResponse<FinalizationDto>> finalizeLedger(@PathVariable UUID tripId,
      @Valid @RequestBody FinalizeRequest request) {
    var result = finalizations.finalizeLedger(user.userId(), tripId, request);
    return ResponseEntity.status(result.replayed() ? 200 : 201).body(ApiResponse.success(result.value()));
  }
  @GetMapping("/expense-ledger/finalizations")
  public ApiResponse<FinalizationPage> list(@PathVariable UUID tripId, @RequestParam(required=false) String cursor,
      @RequestParam(defaultValue="20") int limit) {
    return ApiResponse.success(finalizations.list(user.userId(), tripId, cursor, limit));
  }
  @GetMapping("/expense-ledger/finalizations/{finalizationId}")
  public ApiResponse<FinalizationDto> get(@PathVariable UUID tripId, @PathVariable UUID finalizationId) {
    return ApiResponse.success(finalizations.get(user.userId(), tripId, finalizationId));
  }
  @PostMapping("/expense-ledger/reopen")
  public ApiResponse<ExpenseLedgerOverviewDto> reopen(@PathVariable UUID tripId, @Valid @RequestBody ReopenRequest request) {
    return ApiResponse.success(finalizations.reopen(user.userId(), tripId, request));
  }
}
