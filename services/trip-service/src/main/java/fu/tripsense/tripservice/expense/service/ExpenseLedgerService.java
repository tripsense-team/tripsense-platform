package fu.tripsense.tripservice.expense.service;

import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.entity.TripMember;
import fu.tripsense.tripservice.enums.TripMemberRole;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.ConflictException;
import fu.tripsense.tripservice.exception.ForbiddenException;
import fu.tripsense.tripservice.exception.NotFoundException;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.expense.domain.BalanceCalculator;
import fu.tripsense.tripservice.expense.domain.CurrencyRoundingPolicy;
import fu.tripsense.tripservice.expense.domain.ExpenseDomainException;
import fu.tripsense.tripservice.expense.domain.SettlementOptimizer;
import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateParticipantRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateSettlementRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseItemDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseItemShareDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseLedgerOverviewDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpensePageDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseShareDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExplanationLineDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.HouseholdDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.HouseholdStatementDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ItemInputDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.MyLedgerSummaryDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ParticipantDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.RejectSettlementRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.SettlementDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.SettlementPlanDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ShareInputDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.StatementExpenseLineDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.SuggestedTransferDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.UpdateParticipantRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.UpsertExpenseRequest;
import fu.tripsense.tripservice.expense.dto.TripExpenseEventDto;
import fu.tripsense.tripservice.expense.entity.TripExpense;
import fu.tripsense.tripservice.expense.entity.TripExpenseAuditEvent;
import fu.tripsense.tripservice.expense.entity.TripExpenseItem;
import fu.tripsense.tripservice.expense.entity.TripExpenseItemShare;
import fu.tripsense.tripservice.expense.entity.TripExpenseLedger;
import fu.tripsense.tripservice.expense.entity.TripExpenseParticipant;
import fu.tripsense.tripservice.expense.entity.TripExpenseShare;
import fu.tripsense.tripservice.expense.entity.TripSettlement;
import fu.tripsense.tripservice.expense.enums.ExpenseCategory;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import fu.tripsense.tripservice.expense.enums.ParticipantKind;
import fu.tripsense.tripservice.expense.enums.ParticipantStatus;
import fu.tripsense.tripservice.expense.enums.SettlementStatus;
import fu.tripsense.tripservice.expense.repository.TripExpenseAuditEventRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseItemRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseItemShareRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseLedgerRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseParticipantRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseRepository;
import fu.tripsense.tripservice.expense.repository.TripExpenseShareRepository;
import fu.tripsense.tripservice.expense.repository.TripSettlementRepository;
import fu.tripsense.tripservice.repository.TripMemberRepository;
import fu.tripsense.tripservice.repository.TripRepository;
import fu.tripsense.tripservice.service.CollaborationRealtime;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.OptimisticLockingFailureException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ExpenseLedgerService {

  private static final int MAX_EXPENSES_PER_TRIP = 2_000;
  private static final int DEFAULT_PAGE_LIMIT = 50;
  private static final int MAX_PAGE_LIMIT = 100;

  private final TripRepository tripRepository;
  private final TripMemberRepository tripMemberRepository;
  private final TripExpenseLedgerRepository ledgerRepository;
  private final TripExpenseParticipantRepository participantRepository;
  private final TripExpenseRepository expenseRepository;
  private final TripExpenseShareRepository shareRepository;
  private final TripExpenseItemRepository itemRepository;
  private final TripExpenseItemShareRepository itemShareRepository;
  private final TripSettlementRepository settlementRepository;
  private final TripExpenseAuditEventRepository auditRepository;
  private final CollaborationRealtime collaborationRealtime;
  private final fu.tripsense.tripservice.expense.repository.TripExpenseCommentRepository commentRepository;
  private final fu.tripsense.tripservice.expense.repository.TripExpenseFinalizationRepository finalizationRepository;

  @Value("${tripsense.expenses.enabled:true}")
  private boolean expensesEnabled = true;

  record TripAccess(Trip trip, boolean isOwner, boolean tripArchived) {}

  @Transactional
  public ExpenseLedgerOverviewDto getLedgerOverview(UUID userId, UUID tripId) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    TripExpenseLedger ledger = ensureLedgerAndMembersInitialized(access.trip());
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);

    BalanceCalculator.LedgerBalances balances =
        computeBalances(tripId, participants, ledger.getTransferRoundingMinor());

    List<SettlementOptimizer.NodeBalance> planInputs =
        balances.households().stream()
            .map(
                h ->
                    new SettlementOptimizer.NodeBalance(
                        h.representativeParticipantId(),
                        h.sortOrder(),
                        h.effectivePlanRoundedMinor()))
            .toList();
    SettlementOptimizer.SettlementPlan plan = SettlementOptimizer.optimize(planInputs);

    List<TripSettlement> settlements =
        settlementRepository.findByTripIdOrderByCreatedAtDescIdDesc(tripId);

    TripExpenseParticipant myParticipant =
        participants.stream()
            .filter(p -> userId.equals(p.getUserId()))
            .findFirst()
            .orElseThrow(() -> new NotFoundException("PARTICIPANT_NOT_FOUND", "Participant not found"));
    UUID myRepId = representativeOf(myParticipant);

    BalanceCalculator.HouseholdBalance myHousehold =
        balances.households().stream()
            .filter(h -> h.representativeParticipantId().equals(myRepId))
            .findFirst()
            .orElse(null);

    boolean editable = !access.tripArchived() && ledger.getLockedAt() == null;

    return new ExpenseLedgerOverviewDto(
        ledger.getRevision(),
        ledger.getCurrency(),
        CurrencyRoundingPolicy.currencyScale(ledger.getCurrency()),
        ledger.getTransferRoundingMinor(),
        editable,
        balances.totalGroupSpentMinor(),
        participants.stream().map(this::toParticipantDto).toList(),
        balances.households().stream().map(this::toHouseholdDto).toList(),
        new SettlementPlanDto(
            plan.algorithm(),
            plan.transfers().stream()
                .map(
                    t ->
                        new SuggestedTransferDto(
                            t.fromParticipantId(), t.toParticipantId(), t.amountMinor()))
                .toList()),
        settlements.stream().map(this::toSettlementDto).toList(),
        new MyLedgerSummaryDto(
            myParticipant.getId(),
            myRepId,
            myHousehold != null ? myHousehold.netRoundedMinor() : 0L,
            myHousehold != null ? myHousehold.netExactMinor() : 0L,
            access.isOwner()),
        budgetSummary(access.trip(), ledger, balances.totalGroupSpentMinor()),
        ledger.getLockedAt() == null ? "OPEN" :
            balances.households().stream().allMatch(h -> h.netRoundedMinor() == 0)
                && settlements.stream().noneMatch(t -> t.getStatus() == SettlementStatus.PENDING_CONFIRMATION)
                    ? "SETTLED" : "FINALIZED",
        ledger.getCurrentFinalizationId() == null ? null : finalizationRepository.findByIdAndTripId(ledger.getCurrentFinalizationId(), tripId)
            .map(f -> new fu.tripsense.tripservice.expense.dto.ExpenseCollaborationDtos.FinalizationSummary(
                f.getId(), f.getRevision(), f.getCreatedAt(), f.getCreatedByUserId(), true)).orElse(null),
        commentRepository.countByTripIdAndExpenseIdIsNullAndDeletedAtIsNull(tripId));
  }

  @Transactional
  public ParticipantDto createGuestParticipant(
      UUID userId, UUID tripId, CreateParticipantRequest request) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockEditableLedger(tripId, access);

    List<TripExpenseParticipant> existing =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    if (existing.size() >= SplitCalculator.MAX_PARTICIPANTS_PER_EXPENSE) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Maximum participants reached for this trip");
    }

    Map<UUID, TripExpenseParticipant> byId =
        existing.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));

    TripExpenseParticipant callerParticipant = requireMemberParticipant(userId, existing);
    UUID defaultRepId = representativeOf(callerParticipant);
    UUID settleViaId =
        request.settleViaParticipantId() != null ? request.settleViaParticipantId() : defaultRepId;

    validateSettleViaTarget(null, settleViaId, byId);
    BigDecimal weight = validateOptionalWeight(request.defaultWeight(), BigDecimal.ONE);
    String displayName = sanitizeRequiredText(request.displayName(), 80, "Display name");

    int nextOrder = participantRepository.findMaxSortOrder(tripId) + 1;
    TripExpenseParticipant guest =
        TripExpenseParticipant.builder()
            .id(UUID.randomUUID())
            .tripId(tripId)
            .kind(ParticipantKind.GUEST)
            .displayName(displayName)
            .ageGroup(request.ageGroup())
            .defaultWeight(weight)
            .settleViaParticipantId(settleViaId)
            .managedByUserId(userId)
            .status(ParticipantStatus.ACTIVE)
            .sortOrder(nextOrder)
            .build();

    TripExpenseParticipant saved = participantRepository.save(guest);
    long rev = bumpRevision(ledger);
    recordAudit(
        tripId,
        userId,
        "PARTICIPANT_CREATED",
        "PARTICIPANT",
        saved.getId(),
        false,
        Map.of("kind", "GUEST"));
    publishLedgerEvent(tripId, rev, userId);
    return toParticipantDto(saved);
  }

  @Transactional
  public ParticipantDto updateParticipant(
      UUID userId, UUID tripId, UUID participantId, UpdateParticipantRequest request) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockEditableLedger(tripId, access);

    List<TripExpenseParticipant> all =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    Map<UUID, TripExpenseParticipant> byId =
        all.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));

    TripExpenseParticipant target = byId.get(participantId);
    if (target == null) {
      throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Participant not found");
    }
    if (target.getStatus() != ParticipantStatus.ACTIVE) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Cannot modify a participant who left the trip");
    }

    if (target.getKind() == ParticipantKind.GUEST) {
      if (!access.isOwner() && !userId.equals(target.getManagedByUserId())) {
        throw new ForbiddenException("EXPENSE_FORBIDDEN", "Not allowed to edit this companion");
      }
      if (request.displayName() != null) {
        target.setDisplayName(sanitizeRequiredText(request.displayName(), 80, "Display name"));
      }
      if (Boolean.TRUE.equals(request.clearSettleVia()) && request.settleViaParticipantId() == null) {
        throw unprocessable(
            "EXPENSE_INVALID_INPUT", "Companion must settle via an active trip member");
      }
    } else {
      if (!access.isOwner() && !userId.equals(target.getUserId())) {
        throw new ForbiddenException("EXPENSE_FORBIDDEN", "Not allowed to edit this participant");
      }
      if (Boolean.TRUE.equals(request.clearSettleVia())) {
        target.setSettleViaParticipantId(null);
      }
    }

    if (request.ageGroup() != null) {
      target.setAgeGroup(request.ageGroup());
    }
    if (request.defaultWeight() != null) {
      target.setDefaultWeight(
          validateOptionalWeight(request.defaultWeight(), target.getDefaultWeight()));
    }
    if (request.settleViaParticipantId() != null) {
      if (participantRepository.existsByTripIdAndSettleViaParticipantId(tripId, target.getId())) {
        throw unprocessable(
            "EXPENSE_INVALID_INPUT",
            "A household representative with dependents cannot settle via another member");
      }
      validateSettleViaTarget(target.getId(), request.settleViaParticipantId(), byId);
      target.setSettleViaParticipantId(request.settleViaParticipantId());
    }

    TripExpenseParticipant saved = participantRepository.save(target);
    long rev = bumpRevision(ledger);
    recordAudit(
        tripId, userId, "PARTICIPANT_UPDATED", "PARTICIPANT", saved.getId(), false, Map.of());
    publishLedgerEvent(tripId, rev, userId);
    return toParticipantDto(saved);
  }

  @Transactional
  public void deleteParticipant(UUID userId, UUID tripId, UUID participantId) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockEditableLedger(tripId, access);

    TripExpenseParticipant target =
        participantRepository
            .findByIdAndTripId(participantId, tripId)
            .orElseThrow(
                () -> new NotFoundException("PARTICIPANT_NOT_FOUND", "Participant not found"));

    if (target.getKind() != ParticipantKind.GUEST) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Only companion participants can be deleted");
    }
    if (!access.isOwner() && !userId.equals(target.getManagedByUserId())) {
      throw new ForbiddenException("EXPENSE_FORBIDDEN", "Not allowed to delete this companion");
    }
    if (isParticipantInUse(tripId, participantId)) {
      throw new ConflictException(
          "PARTICIPANT_IN_USE", "Participant is already referenced by expenses or settlements");
    }

    participantRepository.delete(target);
    long rev = bumpRevision(ledger);
    recordAudit(
        tripId, userId, "PARTICIPANT_DELETED", "PARTICIPANT", participantId, false, Map.of());
    publishLedgerEvent(tripId, rev, userId);
  }

  @Transactional
  public ExpenseDto previewExpense(UUID userId, UUID tripId, UpsertExpenseRequest request) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    TripExpenseLedger ledger = ensureLedgerAndMembersInitialized(access.trip());
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);

    UUID previewSeed =
        UUID.nameUUIDFromBytes(
            (tripId + ":" + request.title() + ":" + request.amountMinor())
                .getBytes(StandardCharsets.UTF_8));
    PreparedExpense prepared =
        validateAndComputeExpense(userId, previewSeed, request, participants, Set.of());

    return buildPreviewDto(userId, ledger.getCurrency(), request, prepared)
        .withExtras(budgetImpact(access.trip(), ledger, 0L, request), 0);
  }

  @Transactional
  public ExpenseDto previewExpenseUpdate(UUID userId, UUID tripId, UUID expenseId, UpsertExpenseRequest request) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    TripExpenseLedger ledger = ensureLedgerAndMembersInitialized(access.trip());
    lockEditableLedger(tripId, access);
    TripExpense existing = requireEditableExpense(userId, access, tripId, expenseId);
    if (!Objects.equals(existing.getVersion(), request.version())) {
      throw new ConflictException("EXPENSE_VERSION_CONFLICT", "Expense was updated by another member");
    }
    List<TripExpenseParticipant> participants = participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    Set<UUID> historical = new LinkedHashSet<>();
    historical.add(existing.getPayerParticipantId());
    shareRepository.findByIdExpenseId(expenseId).forEach(s -> historical.add(s.getId().getParticipantId()));
    PreparedExpense prepared = validateAndComputeExpense(userId, expenseId, request, participants, historical);
    return buildPreviewDto(userId, ledger.getCurrency(), request, prepared).withExtras(
        budgetImpact(access.trip(), ledger, existing.getVisibility() == ExpenseVisibility.GROUP ? existing.getAmountMinor() : 0L, request), 0);
  }

  private fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Summary budgetSummary(
      Trip trip, TripExpenseLedger ledger, long spent) {
    try {
      return fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.calculate(
          trip.getBudgetAmount(), trip.getBudgetCurrency(), ledger.getCurrency(), spent);
    } catch (ArithmeticException invalidBudget) {
      throw unprocessable("BUDGET_INVALID_PRECISION", "Budget is not representable in this currency");
    }
  }

  private fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Impact budgetImpact(
      Trip trip, TripExpenseLedger ledger, long oldGroupAmount, UpsertExpenseRequest request) {
    long spent = expenseRepository.findByTripIdAndVisibilityAndDeletedAtIsNullOrderBySpentAtDescIdDesc(
        trip.getId(), ExpenseVisibility.GROUP).stream().mapToLong(TripExpense::getAmountMinor).reduce(0L, Math::addExact);
    long projected = Math.addExact(Math.subtractExact(spent, oldGroupAmount),
        request.visibility() == ExpenseVisibility.GROUP ? request.amountMinor() : 0L);
    return new fu.tripsense.tripservice.expense.domain.ExpenseBudgetCalculator.Impact(
        budgetSummary(trip, ledger, spent), budgetSummary(trip, ledger, projected), ledger.getRevision());
  }

  @Transactional
  public ExpenseDto createExpense(UUID userId, UUID tripId, UpsertExpenseRequest request) {
    if (request.clientRequestId() == null) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "clientRequestId is required");
    }
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());

    TripExpenseLedger ledger = lockLedgerForSettlement(tripId);

    Optional<TripExpense> duplicate =
        expenseRepository.findByTripIdAndCreatedByUserIdAndClientRequestId(
            tripId, userId, request.clientRequestId());
    if (duplicate.isPresent() && duplicate.get().getDeletedAt() == null) {
      List<TripExpenseParticipant> participants =
          participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
      return hydrateExpenseDtos(List.of(duplicate.get()), participants).get(0);
    }

    if (duplicate.isPresent()) {
      throw new ConflictException("IDEMPOTENCY_KEY_REUSED", "This expense request was already recorded and deleted");
    }
    lockEditableLedger(tripId, access);

    if (expenseRepository.countByTripIdAndDeletedAtIsNull(tripId) >= MAX_EXPENSES_PER_TRIP) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Maximum expenses limit reached for this trip");
    }

    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    UUID expenseId = UUID.randomUUID();
    PreparedExpense prepared =
        validateAndComputeExpense(userId, expenseId, request, participants, Set.of());

    TripExpense entity =
        TripExpense.builder()
            .id(expenseId)
            .tripId(tripId)
            .createdByUserId(userId)
            .clientRequestId(request.clientRequestId())
            .payerParticipantId(prepared.payerId())
            .title(prepared.title())
            .category(request.category())
            .amountMinor(request.amountMinor())
            .currency(ledger.getCurrency())
            .spentAt(request.spentAt() != null ? request.spentAt() : Instant.now())
            .visibility(request.visibility())
            .splitMethod(prepared.effectiveMethod())
            .note(prepared.note())
            .build();

    TripExpense saved = expenseRepository.saveAndFlush(entity);
    persistComputedChildren(saved.getId(), prepared.splitResult());

    boolean isPersonal = saved.getVisibility() == ExpenseVisibility.PERSONAL;
    recordAudit(
        tripId,
        userId,
        "EXPENSE_CREATED",
        "EXPENSE",
        saved.getId(),
        isPersonal,
        Map.of("amountMinor", saved.getAmountMinor(), "splitMethod", saved.getSplitMethod().name()));

    if (!isPersonal) {
      long rev = bumpRevision(ledger);
      publishLedgerEvent(tripId, rev, userId);
    }

    return hydrateExpenseDtos(List.of(saved), participants).get(0);
  }

  @Transactional(readOnly = true)
  public ExpensePageDto listExpenses(
      UUID userId,
      UUID tripId,
      ExpenseCategory category,
      UUID participantId,
      Integer cursor,
      Integer limit) {
    requireTripAccess(userId, tripId);
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    if (participants.isEmpty()) {
      return new ExpensePageDto(List.of(), null);
    }

    List<TripExpense> visible = expenseRepository.findVisibleByTripId(tripId, userId);
    if (category != null) {
      visible = visible.stream().filter(e -> e.getCategory() == category).toList();
    }

    Set<UUID> matchingParticipantExpenseIds;
    if (participantId != null) {
      List<UUID> allIds = visible.stream().map(TripExpense::getId).toList();
      matchingParticipantExpenseIds =
          allIds.isEmpty()
              ? Set.of()
              : shareRepository.findByIdExpenseIdIn(allIds).stream()
                  .filter(
                      s ->
                          participantId.equals(s.getId().getParticipantId())
                              && s.getShareMinor() > 0L)
                  .map(s -> s.getId().getExpenseId())
                  .collect(Collectors.toSet());
      visible =
          visible.stream()
              .filter(
                  e ->
                      participantId.equals(e.getPayerParticipantId())
                          || matchingParticipantExpenseIds.contains(e.getId()))
              .toList();
    }

    int offset = cursor != null && cursor > 0 ? cursor : 0;
    int pageSize =
        limit != null ? Math.min(Math.max(limit, 1), MAX_PAGE_LIMIT) : DEFAULT_PAGE_LIMIT;

    if (offset >= visible.size()) {
      return new ExpensePageDto(List.of(), null);
    }
    int end = Math.min(offset + pageSize, visible.size());
    List<TripExpense> slice = visible.subList(offset, end);
    String nextCursor = end < visible.size() ? Integer.toString(end) : null;

    return new ExpensePageDto(hydrateExpenseDtos(slice, participants), nextCursor);
  }

  @Transactional(readOnly = true)
  public ExpenseDto getExpense(UUID userId, UUID tripId, UUID expenseId) {
    requireTripAccess(userId, tripId);
    TripExpense expense = requireVisibleActiveExpense(userId, tripId, expenseId);
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    return hydrateExpenseDtos(List.of(expense), participants).get(0);
  }

  @Transactional
  public ExpenseDto updateExpense(
      UUID userId, UUID tripId, UUID expenseId, UpsertExpenseRequest request) {
    if (request.version() == null) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "version is required for updating an expense");
    }
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockEditableLedger(tripId, access);

    TripExpense expense = requireEditableExpense(userId, access, tripId, expenseId);
    if (!Objects.equals(expense.getVersion(), request.version())) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Expense was updated by another member");
    }

    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);

    // Allow already-attached historical LEFT participants if preserved during an edit
    Set<UUID> historicalParticipantIds = new LinkedHashSet<>();
    historicalParticipantIds.add(expense.getPayerParticipantId());
    shareRepository
        .findByIdExpenseId(expenseId)
        .forEach(s -> historicalParticipantIds.add(s.getId().getParticipantId()));

    PreparedExpense prepared =
        validateAndComputeExpense(
            userId, expenseId, request, participants, historicalParticipantIds);

    if (expense.getVisibility() == ExpenseVisibility.GROUP && request.visibility() == ExpenseVisibility.PERSONAL
        && commentRepository.existsByTripIdAndExpenseId(tripId, expenseId)) {
      throw new ConflictException("EXPENSE_HAS_SHARED_COMMENTS", "Shared discussion must remain visible to its group");
    }
    boolean wasGroup = expense.getVisibility() == ExpenseVisibility.GROUP;
    long beforeAmount = expense.getAmountMinor();

    expense.setPayerParticipantId(prepared.payerId());
    expense.setTitle(prepared.title());
    expense.setCategory(request.category());
    expense.setAmountMinor(request.amountMinor());
    if (request.spentAt() != null) {
      expense.setSpentAt(request.spentAt());
    }
    expense.setVisibility(request.visibility());
    expense.setSplitMethod(prepared.effectiveMethod());
    expense.setNote(prepared.note());

    try {
      TripExpense saved = expenseRepository.saveAndFlush(expense);
      // Keep shares with the same composite ID managed: bulk-deleting them before merge
      // can either lose unchanged rows or issue updates against rows that no longer exist.
      Set<UUID> retainedParticipantIds = prepared.splitResult().shares().stream()
          .map(SplitCalculator.ComputedParticipantShare::participantId).collect(Collectors.toSet());
      List<TripExpenseShare> removedShares = shareRepository.findByIdExpenseId(expenseId).stream()
          .filter(share -> !retainedParticipantIds.contains(share.getId().getParticipantId())).toList();
      shareRepository.deleteAll(removedShares);
      itemRepository.deleteByExpenseId(expenseId);
      persistComputedChildren(expenseId, prepared.splitResult());

      boolean isNowGroup = saved.getVisibility() == ExpenseVisibility.GROUP;
      recordAudit(
          tripId,
          userId,
          "EXPENSE_UPDATED",
          "EXPENSE",
          expenseId,
          !wasGroup && !isNowGroup,
          Map.of("beforeAmountMinor", beforeAmount, "afterAmountMinor", saved.getAmountMinor()));

      if (wasGroup || isNowGroup) {
        long rev = bumpRevision(ledger);
        publishLedgerEvent(tripId, rev, userId);
      }
      return hydrateExpenseDtos(List.of(saved), participants).get(0);
    } catch (OptimisticLockingFailureException ex) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Expense was updated by another member");
    }
  }

  @Transactional
  public void deleteExpense(UUID userId, UUID tripId, UUID expenseId, Long expectedVersion) {
    if (expectedVersion == null) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "version query parameter is required");
    }
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockEditableLedger(tripId, access);

    TripExpense expense = requireEditableExpense(userId, access, tripId, expenseId);
    if (!Objects.equals(expense.getVersion(), expectedVersion)) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Expense was updated by another member");
    }

    expense.setDeletedAt(Instant.now());
    try {
      expenseRepository.saveAndFlush(expense);
    } catch (OptimisticLockingFailureException ex) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Expense was updated by another member");
    }

    boolean isPersonal = expense.getVisibility() == ExpenseVisibility.PERSONAL;
    recordAudit(
        tripId,
        userId,
        "EXPENSE_DELETED",
        "EXPENSE",
        expenseId,
        isPersonal,
        Map.of("amountMinor", expense.getAmountMinor()));

    if (!isPersonal) {
      long rev = bumpRevision(ledger);
      publishLedgerEvent(tripId, rev, userId);
    }
  }

  @Transactional
  public HouseholdStatementDto getParticipantStatement(
      UUID userId, UUID tripId, UUID participantId) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    TripExpenseLedger ledger = ensureLedgerAndMembersInitialized(access.trip());
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);

    Map<UUID, TripExpenseParticipant> byId =
        participants.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));
    TripExpenseParticipant target = byId.get(participantId);
    if (target == null) {
      throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Participant not found");
    }

    UUID repId = representativeOf(target);
    BalanceCalculator.LedgerBalances balances =
        computeBalances(tripId, participants, ledger.getTransferRoundingMinor());
    BalanceCalculator.HouseholdBalance household =
        balances.households().stream()
            .filter(h -> h.representativeParticipantId().equals(repId))
            .findFirst()
            .orElseThrow(
                () -> new NotFoundException("PARTICIPANT_NOT_FOUND", "Household not found"));

    Set<UUID> householdMemberSet = new LinkedHashSet<>(household.memberParticipantIds());
    List<ParticipantDto> householdMemberDtos =
        household.memberParticipantIds().stream()
            .map(byId::get)
            .filter(Objects::nonNull)
            .map(this::toParticipantDto)
            .toList();

    List<TripExpense> groupExpenses =
        expenseRepository.findByTripIdAndVisibilityAndDeletedAtIsNullOrderBySpentAtDescIdDesc(
            tripId, ExpenseVisibility.GROUP);
    List<ExpenseDto> hydrated = hydrateExpenseDtos(groupExpenses, participants);

    List<StatementExpenseLineDto> statementLines = new ArrayList<>();
    for (ExpenseDto exp : hydrated) {
      long hPaid = householdMemberSet.contains(exp.payerParticipantId()) ? exp.amountMinor() : 0L;
      long hOwed = 0L;
      List<ExplanationLineDto> memberExplanations = new ArrayList<>();
      for (ExpenseShareDto share : exp.shares()) {
        if (householdMemberSet.contains(share.participantId())) {
          hOwed = Math.addExact(hOwed, share.shareMinor());
          memberExplanations.addAll(share.explanation());
        }
      }
      if (hPaid > 0L || hOwed > 0L) {
        statementLines.add(
            new StatementExpenseLineDto(
                exp.id(),
                exp.title(),
                exp.category(),
                exp.spentAt(),
                exp.amountMinor(),
                exp.payerParticipantId(),
                hPaid,
                hOwed,
                Math.subtractExact(hPaid, hOwed),
                memberExplanations));
      }
    }

    List<SettlementDto> relatedSettlements =
        settlementRepository.findByTripIdOrderByCreatedAtDescIdDesc(tripId).stream()
            .filter(
                s ->
                    householdMemberSet.contains(s.getFromParticipantId())
                        || householdMemberSet.contains(s.getToParticipantId()))
            .map(this::toSettlementDto)
            .toList();

    return new HouseholdStatementDto(
        repId,
        householdMemberDtos,
        ledger.getCurrency(),
        ledger.getTransferRoundingMinor(),
        household.paidMinor(),
        household.owedMinor(),
        household.sentConfirmedMinor(),
        household.receivedConfirmedMinor(),
        household.netExactMinor(),
        household.netRoundedMinor(),
        household.roundingDeltaMinor(),
        statementLines,
        relatedSettlements);
  }

  @Transactional
  public SettlementDto createSettlement(
      UUID userId, UUID tripId, CreateSettlementRequest request) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());

    Optional<TripSettlement> duplicate =
        settlementRepository.findByTripIdAndRecordedByUserIdAndClientRequestId(
            tripId, userId, request.clientRequestId());
    if (duplicate.isPresent()) {
      return toSettlementDto(duplicate.get());
    }

    // Note: settlements ARE permitted even when trip is ARCHIVED or ledger is locked
    TripExpenseLedger ledger = lockLedgerForSettlement(tripId);
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    Map<UUID, TripExpenseParticipant> byId =
        participants.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));

    TripExpenseParticipant from = byId.get(request.fromParticipantId());
    TripExpenseParticipant to = byId.get(request.toParticipantId());
    if (from == null || to == null) {
      throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Participant not found");
    }
    if (from.getId().equals(to.getId())) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Sender and recipient must be different");
    }
    if (from.getSettleViaParticipantId() != null || to.getSettleViaParticipantId() != null) {
      throw unprocessable(
          "EXPENSE_INVALID_INPUT",
          "Settlements must be recorded between household representatives");
    }

    TripExpenseParticipant callerParticipant = requireMemberParticipant(userId, participants);
    UUID myRepId = representativeOf(callerParticipant);

    boolean callerIsSender = myRepId.equals(from.getId());
    boolean callerIsRecipient = myRepId.equals(to.getId());
    boolean ownerHandlingLeft =
        access.isOwner()
            && (from.getStatus() == ParticipantStatus.LEFT
                || to.getStatus() == ParticipantStatus.LEFT);

    if (!callerIsSender && !callerIsRecipient && !ownerHandlingLeft) {
      throw new ForbiddenException(
          "EXPENSE_FORBIDDEN", "Only involved households can record this settlement");
    }

    boolean autoConfirmed =
        callerIsRecipient || (access.isOwner() && to.getStatus() == ParticipantStatus.LEFT);

    Instant now = Instant.now();
    TripSettlement settlement =
        TripSettlement.builder()
            .id(UUID.randomUUID())
            .tripId(tripId)
            .clientRequestId(request.clientRequestId())
            .fromParticipantId(from.getId())
            .toParticipantId(to.getId())
            .amountMinor(request.amountMinor())
            .status(
                autoConfirmed ? SettlementStatus.CONFIRMED : SettlementStatus.PENDING_CONFIRMATION)
            .note(sanitizeOptionalText(request.note(), 300))
            .recordedByUserId(userId)
            .resolvedByUserId(autoConfirmed ? userId : null)
            .resolvedAt(autoConfirmed ? now : null)
            .createdAt(now)
            .build();

    TripSettlement saved = settlementRepository.save(settlement);
    long rev = bumpRevision(ledger);
    recordAudit(
        tripId,
        userId,
        autoConfirmed ? "SETTLEMENT_RECORDED_CONFIRMED" : "SETTLEMENT_RECORDED_PENDING",
        "SETTLEMENT",
        saved.getId(),
        false,
        Map.of("amountMinor", saved.getAmountMinor(), "status", saved.getStatus().name()));
    publishLedgerEvent(tripId, rev, userId);
    return toSettlementDto(saved);
  }

  @Transactional
  public SettlementDto confirmSettlement(UUID userId, UUID tripId, UUID settlementId) {
    return resolveSettlement(userId, tripId, settlementId, SettlementStatus.CONFIRMED, null);
  }

  @Transactional
  public SettlementDto rejectSettlement(
      UUID userId, UUID tripId, UUID settlementId, RejectSettlementRequest request) {
    String reason = request != null ? sanitizeOptionalText(request.note(), 300) : null;
    return resolveSettlement(userId, tripId, settlementId, SettlementStatus.REJECTED, reason);
  }

  @Transactional
  public SettlementDto cancelSettlement(UUID userId, UUID tripId, UUID settlementId) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockLedgerForSettlement(tripId);

    TripSettlement settlement =
        settlementRepository
            .findByIdAndTripId(settlementId, tripId)
            .orElseThrow(
                () -> new NotFoundException("SETTLEMENT_NOT_FOUND", "Settlement not found"));

    if (!userId.equals(settlement.getRecordedByUserId())) {
      throw new ForbiddenException(
          "EXPENSE_FORBIDDEN", "Only the user who recorded the settlement can cancel it");
    }
    if (settlement.getStatus() != SettlementStatus.PENDING_CONFIRMATION) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Only pending settlements can be cancelled");
    }

    settlement.setStatus(SettlementStatus.CANCELLED);
    settlement.setResolvedByUserId(userId);
    settlement.setResolvedAt(Instant.now());
    TripSettlement saved = settlementRepository.save(settlement);

    long rev = bumpRevision(ledger);
    recordAudit(
        tripId, userId, "SETTLEMENT_CANCELLED", "SETTLEMENT", saved.getId(), false, Map.of());
    publishLedgerEvent(tripId, rev, userId);
    return toSettlementDto(saved);
  }

  /**
   * Called inside {@code TripCollaborationServiceImpl.leaveTrip} before deleting {@code TripMember}.
   * Soft-blocks leaving when the member's household still has an unsettled balance or pending
   * settlement.
   */
  @Transactional
  public void onBeforeMemberLeave(UUID tripId, UUID leavingUserId) {
    if (!expensesEnabled) {
      return;
    }
    Optional<TripExpenseLedger> ledgerOpt = ledgerRepository.findById(tripId);
    if (ledgerOpt.isEmpty()) {
      return;
    }
    Optional<TripExpenseParticipant> participantOpt =
        participantRepository.findByTripIdAndUserId(tripId, leavingUserId);
    if (participantOpt.isEmpty()) {
      return;
    }

    TripExpenseLedger ledger =
        ledgerRepository.findByTripIdForUpdate(tripId).orElse(ledgerOpt.get());
    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    TripExpenseParticipant leaving = participantOpt.get();
    UUID repId = representativeOf(leaving);

    BalanceCalculator.LedgerBalances balances =
        computeBalances(tripId, participants, ledger.getTransferRoundingMinor());
    BalanceCalculator.HouseholdBalance household =
        balances.households().stream()
            .filter(h -> h.representativeParticipantId().equals(repId))
            .findFirst()
            .orElse(null);

    boolean hasPendingSettlement =
        settlementRepository.findByTripIdOrderByCreatedAtDescIdDesc(tripId).stream()
            .anyMatch(
                s ->
                    s.getStatus() == SettlementStatus.PENDING_CONFIRMATION
                        && (repId.equals(s.getFromParticipantId())
                            || repId.equals(s.getToParticipantId())));

    // Payments settle households at the configured rounding unit, including members
    // whose representative paid on their behalf. Residual rounding is not a new debt.
    boolean unsettled = household != null && household.netRoundedMinor() != 0L;

    if (unsettled || hasPendingSettlement) {
      throw new ConflictException(
          "MEMBER_HAS_UNSETTLED_BALANCE",
          "Please settle your remaining trip expenses before leaving the trip");
    }

    transitionParticipantOnExit(tripId, leaving, ledger, leavingUserId);
  }

  /**
   * Called inside {@code TripCollaborationServiceImpl.removeMember} when the trip owner removes a
   * member. Preserves historical balances by marking referenced participants as {@code LEFT}.
   */
  @Transactional
  public void onMemberRemoved(UUID tripId, UUID removedUserId, UUID actorOwnerUserId) {
    if (!expensesEnabled) {
      return;
    }
    Optional<TripExpenseLedger> ledgerOpt = ledgerRepository.findById(tripId);
    if (ledgerOpt.isEmpty()) {
      return;
    }
    Optional<TripExpenseParticipant> participantOpt =
        participantRepository.findByTripIdAndUserId(tripId, removedUserId);
    if (participantOpt.isEmpty()) {
      return;
    }

    TripExpenseLedger ledger =
        ledgerRepository.findByTripIdForUpdate(tripId).orElse(ledgerOpt.get());
    transitionParticipantOnExit(tripId, participantOpt.get(), ledger, actorOwnerUserId);
  }

  // --- Internal Helpers ---

  private void transitionParticipantOnExit(
      UUID tripId,
      TripExpenseParticipant exitingMember,
      TripExpenseLedger ledger,
      UUID actorUserId) {
    List<TripExpenseParticipant> all =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);

    List<TripExpenseParticipant> managedGuests =
        all.stream()
            .filter(
                p ->
                    p.getKind() == ParticipantKind.GUEST
                        && (Objects.equals(exitingMember.getUserId(), p.getManagedByUserId())
                            || Objects.equals(
                                exitingMember.getId(), p.getSettleViaParticipantId())))
            .toList();

    // Detach any remaining ACTIVE MEMBER that previously settled via the exiting member
    for (TripExpenseParticipant p : all) {
      if (p.getKind() == ParticipantKind.MEMBER
          && p.getStatus() == ParticipantStatus.ACTIVE
          && !p.getId().equals(exitingMember.getId())
          && Objects.equals(exitingMember.getId(), p.getSettleViaParticipantId())) {
        p.setSettleViaParticipantId(null);
        participantRepository.save(p);
      }
    }

    boolean memberUsed = isParticipantHistoryReferenced(exitingMember.getId());
    boolean anyGuestUsed = false;
    for (TripExpenseParticipant guest : managedGuests) {
      if (isParticipantHistoryReferenced(guest.getId())) {
        anyGuestUsed = true;
        guest.setStatus(ParticipantStatus.LEFT);
        guest.setSettleViaParticipantId(exitingMember.getId());
        participantRepository.save(guest);
      } else {
        participantRepository.delete(guest);
      }
    }

    if (memberUsed || anyGuestUsed) {
      exitingMember.setStatus(ParticipantStatus.LEFT);
      if (anyGuestUsed) {
        exitingMember.setSettleViaParticipantId(null);
      }
      participantRepository.save(exitingMember);
    } else {
      participantRepository.delete(exitingMember);
    }

    long rev = bumpRevision(ledger);
    publishLedgerEvent(tripId, rev, actorUserId);
  }

  private SettlementDto resolveSettlement(
      UUID userId,
      UUID tripId,
      UUID settlementId,
      SettlementStatus targetStatus,
      String reasonNote) {
    TripAccess access = requireTripWriteAccess(userId, tripId);
    ensureLedgerAndMembersInitialized(access.trip());
    TripExpenseLedger ledger = lockLedgerForSettlement(tripId);

    TripSettlement settlement =
        settlementRepository
            .findByIdAndTripId(settlementId, tripId)
            .orElseThrow(
                () -> new NotFoundException("SETTLEMENT_NOT_FOUND", "Settlement not found"));

    if (settlement.getStatus() != SettlementStatus.PENDING_CONFIRMATION) {
      throw new ConflictException(
          "EXPENSE_VERSION_CONFLICT", "Settlement has already been resolved");
    }

    List<TripExpenseParticipant> participants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    Map<UUID, TripExpenseParticipant> byId =
        participants.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));

    TripExpenseParticipant callerParticipant = requireMemberParticipant(userId, participants);
    UUID myRepId = representativeOf(callerParticipant);
    TripExpenseParticipant toParticipant = byId.get(settlement.getToParticipantId());

    boolean isRecipientHousehold = myRepId.equals(settlement.getToParticipantId());
    boolean ownerForLeftRecipient =
        access.isOwner()
            && toParticipant != null
            && toParticipant.getStatus() == ParticipantStatus.LEFT;

    if (!isRecipientHousehold && !ownerForLeftRecipient) {
      throw new ForbiddenException(
          "EXPENSE_FORBIDDEN", "Only the recipient household can confirm or reject this payment");
    }

    settlement.setStatus(targetStatus);
    settlement.setResolvedByUserId(userId);
    settlement.setResolvedAt(Instant.now());
    if (reasonNote != null && !reasonNote.isBlank()) {
      settlement.setNote(reasonNote);
    }

    TripSettlement saved = settlementRepository.save(settlement);
    long rev = bumpRevision(ledger);
    recordAudit(
        tripId,
        userId,
        targetStatus == SettlementStatus.CONFIRMED ? "SETTLEMENT_CONFIRMED" : "SETTLEMENT_REJECTED",
        "SETTLEMENT",
        saved.getId(),
        false,
        Map.of("amountMinor", saved.getAmountMinor()));
    publishLedgerEvent(tripId, rev, userId);
    return toSettlementDto(saved);
  }

  private record PreparedExpense(
      String title,
      String note,
      UUID payerId,
      SplitCalculator.SplitMethod effectiveMethod,
      SplitCalculator.SplitResult splitResult) {}

  private PreparedExpense validateAndComputeExpense(
      UUID callerUserId,
      UUID seedId,
      UpsertExpenseRequest request,
      List<TripExpenseParticipant> participants,
      Set<UUID> allowedHistoricalLeftIds) {
    String title = sanitizeRequiredText(request.title(), 120, "Title");
    String note = sanitizeOptionalText(request.note(), 500);

    Map<UUID, TripExpenseParticipant> byId =
        participants.stream().collect(Collectors.toMap(TripExpenseParticipant::getId, p -> p));
    TripExpenseParticipant callerParticipant = requireMemberParticipant(callerUserId, participants);

    TripExpenseParticipant payer = byId.get(request.payerParticipantId());
    if (payer == null) {
      throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Payer participant not found");
    }
    ensureParticipantAssignable(payer, allowedHistoricalLeftIds);

    SplitCalculator.SplitMethod effectiveMethod = request.splitMethod();
    List<ShareInputDto> effectiveShares = request.shares();
    List<ItemInputDto> effectiveItems = request.items();

    if (request.visibility() == ExpenseVisibility.PERSONAL) {
      if (!payer.getId().equals(callerParticipant.getId())) {
        throw unprocessable(
            "EXPENSE_INVALID_INPUT",
            "Personal expenses must be paid by and assigned solely to yourself");
      }
      effectiveMethod = SplitCalculator.SplitMethod.SHARES;
      if (effectiveShares != null && !effectiveShares.isEmpty()) {
        if (effectiveShares.size() != 1
            || !callerParticipant.getId().equals(effectiveShares.get(0).participantId())) {
          throw unprocessable(
              "EXPENSE_INVALID_INPUT", "Personal expenses can only include yourself");
        }
      }
      effectiveShares =
          List.of(new ShareInputDto(callerParticipant.getId(), BigDecimal.ONE, null));
      effectiveItems = List.of();
    }

    // Validate all referenced share participants belong to this trip and are assignable
    Map<UUID, SplitCalculator.ParticipantSpec> specs = new LinkedHashMap<>(participants.size());
    for (TripExpenseParticipant p : participants) {
      specs.put(
          p.getId(),
          new SplitCalculator.ParticipantSpec(p.getId(), p.getSortOrder(), p.getDefaultWeight()));
    }

    List<SplitCalculator.ShareInput> domainShares = new ArrayList<>();
    if (effectiveMethod != SplitCalculator.SplitMethod.ITEMIZED) {
      if (effectiveShares == null || effectiveShares.isEmpty()) {
        throw unprocessable("EXPENSE_INVALID_INPUT", "At least one share participant is required");
      }
      for (ShareInputDto s : effectiveShares) {
        TripExpenseParticipant p = byId.get(s.participantId());
        if (p == null) {
          throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Share participant not found");
        }
        ensureParticipantAssignable(p, allowedHistoricalLeftIds);
        domainShares.add(
            new SplitCalculator.ShareInput(s.participantId(), s.weight(), s.amountMinor()));
      }
    }

    List<SplitCalculator.ItemInput> domainItems = new ArrayList<>();
    if (effectiveMethod == SplitCalculator.SplitMethod.ITEMIZED) {
      if (effectiveItems == null || effectiveItems.isEmpty()) {
        throw unprocessable("EXPENSE_INVALID_INPUT", "Itemized expense requires item lines");
      }
      for (ItemInputDto item : effectiveItems) {
        List<SplitCalculator.ShareInput> lineShares = new ArrayList<>();
        if (item.kind() == SplitCalculator.ItemKind.ITEM) {
          if (item.shares() == null || item.shares().isEmpty()) {
            throw unprocessable(
                "EXPENSE_INVALID_INPUT", "Each ITEM line must have at least one participant");
          }
          for (ShareInputDto ls : item.shares()) {
            TripExpenseParticipant p = byId.get(ls.participantId());
            if (p == null) {
              throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Item participant not found");
            }
            ensureParticipantAssignable(p, allowedHistoricalLeftIds);
            lineShares.add(
                new SplitCalculator.ShareInput(ls.participantId(), ls.weight(), ls.amountMinor()));
          }
        }
        domainItems.add(
            new SplitCalculator.ItemInput(
                item.kind(),
                sanitizeRequiredText(item.label(), 120, "Item label"),
                item.amountMinor(),
                lineShares));
      }
    }

    try {
      SplitCalculator.SplitResult splitResult =
          SplitCalculator.calculate(
              new SplitCalculator.SplitRequest(
                  seedId,
                  title,
                  request.amountMinor(),
                  effectiveMethod,
                  domainShares,
                  domainItems,
                  specs));
      return new PreparedExpense(title, note, payer.getId(), effectiveMethod, splitResult);
    } catch (ExpenseDomainException ex) {
      if (ExpenseDomainException.CODE_SPLIT_MISMATCH.equals(ex.code())
          && ex.differenceMinor() != null) {
        throw new TripServiceException(
            ex.code(),
            ex.getMessage(),
            HttpStatus.UNPROCESSABLE_ENTITY,
            Map.of("differenceMinor", ex.differenceMinor()));
      }
      throw unprocessable(ex.code(), ex.getMessage());
    }
  }

  private void ensureParticipantAssignable(
      TripExpenseParticipant participant, Set<UUID> allowedHistoricalLeftIds) {
    if (participant.getStatus() == ParticipantStatus.LEFT
        && !allowedHistoricalLeftIds.contains(participant.getId())) {
      throw unprocessable(
          "EXPENSE_INVALID_INPUT",
          "Cannot assign new expenses to a participant who already left the trip");
    }
  }

  private void persistComputedChildren(UUID expenseId, SplitCalculator.SplitResult splitResult) {
    List<TripExpenseShare> shareEntities = new ArrayList<>(splitResult.shares().size());
    for (SplitCalculator.ComputedParticipantShare cs : splitResult.shares()) {
      shareEntities.add(
          TripExpenseShare.builder()
              .id(new TripExpenseShare.Id(expenseId, cs.participantId()))
              .weight(cs.weight())
              .shareMinor(cs.shareMinor())
              .roundingAdjustmentMinor(cs.roundingAdjustmentMinor())
              .build());
    }
    shareRepository.saveAll(shareEntities);

    if (!splitResult.computedItems().isEmpty()) {
      List<TripExpenseItemShare> itemShareEntities = new ArrayList<>();
      for (SplitCalculator.ComputedItem ci : splitResult.computedItems()) {
        UUID itemId = UUID.randomUUID();
        TripExpenseItem savedItem =
            itemRepository.save(
                TripExpenseItem.builder()
                    .id(itemId)
                    .expenseId(expenseId)
                    .kind(ci.kind())
                    .label(ci.label())
                    .amountMinor(ci.amountMinor())
                    .sortOrder(ci.sortOrder())
                    .build());
        for (SplitCalculator.ComputedItemShare cis : ci.shares()) {
          itemShareEntities.add(
              TripExpenseItemShare.builder()
                  .id(new TripExpenseItemShare.Id(savedItem.getId(), cis.participantId()))
                  .weight(cis.weight())
                  .itemShareMinor(cis.itemShareMinor())
                  .build());
        }
      }
      if (!itemShareEntities.isEmpty()) {
        itemShareRepository.saveAll(itemShareEntities);
      }
    }
  }

  private BalanceCalculator.LedgerBalances computeBalances(
      UUID tripId, List<TripExpenseParticipant> participants, long transferRoundingMinor) {
    List<BalanceCalculator.ParticipantNode> nodes =
        participants.stream()
            .map(
                p ->
                    new BalanceCalculator.ParticipantNode(
                        p.getId(), p.getSortOrder(), p.getSettleViaParticipantId()))
            .toList();

    List<TripExpense> activeGroupExpenses =
        expenseRepository.findByTripIdAndVisibilityAndDeletedAtIsNullOrderBySpentAtDescIdDesc(
            tripId, ExpenseVisibility.GROUP);

    List<BalanceCalculator.ExpenseEntry> expenseEntries = new ArrayList<>(activeGroupExpenses.size());
    if (!activeGroupExpenses.isEmpty()) {
      List<UUID> expenseIds = activeGroupExpenses.stream().map(TripExpense::getId).toList();
      Map<UUID, Map<UUID, Long>> sharesByExpense = new HashMap<>();
      for (TripExpenseShare share : shareRepository.findByIdExpenseIdIn(expenseIds)) {
        sharesByExpense
            .computeIfAbsent(share.getId().getExpenseId(), ignored -> new LinkedHashMap<>())
            .put(share.getId().getParticipantId(), share.getShareMinor());
      }
      for (TripExpense exp : activeGroupExpenses) {
        expenseEntries.add(
            new BalanceCalculator.ExpenseEntry(
                exp.getId(),
                exp.getPayerParticipantId(),
                exp.getAmountMinor(),
                sharesByExpense.getOrDefault(exp.getId(), Map.of())));
      }
    }

    List<BalanceCalculator.SettlementEntry> settlementEntries =
        settlementRepository.findByTripIdOrderByCreatedAtDescIdDesc(tripId).stream()
            .map(
                s ->
                    new BalanceCalculator.SettlementEntry(
                        s.getId(),
                        s.getFromParticipantId(),
                        s.getToParticipantId(),
                        s.getAmountMinor(),
                        BalanceCalculator.SettlementState.valueOf(s.getStatus().name())))
            .toList();

    return BalanceCalculator.calculate(
        nodes, expenseEntries, settlementEntries, transferRoundingMinor);
  }

  private List<ExpenseDto> hydrateExpenseDtos(
      List<TripExpense> expenses, List<TripExpenseParticipant> participants) {
    if (expenses.isEmpty()) {
      return List.of();
    }
    Map<UUID, Integer> sortOrderById =
        participants.stream()
            .collect(
                Collectors.toMap(
                    TripExpenseParticipant::getId, TripExpenseParticipant::getSortOrder));

    List<UUID> expenseIds = expenses.stream().map(TripExpense::getId).toList();
    Map<UUID, List<TripExpenseShare>> sharesByExp =
        shareRepository.findByIdExpenseIdIn(expenseIds).stream()
            .collect(Collectors.groupingBy(s -> s.getId().getExpenseId()));

    Map<UUID, List<TripExpenseItem>> itemsByExp = new HashMap<>();
    List<UUID> allItemIds = new ArrayList<>();
    for (TripExpense exp : expenses) {
      if (exp.getSplitMethod() == SplitCalculator.SplitMethod.ITEMIZED) {
        List<TripExpenseItem> items =
            itemRepository.findByExpenseIdOrderBySortOrderAsc(exp.getId());
        itemsByExp.put(exp.getId(), items);
        items.forEach(i -> allItemIds.add(i.getId()));
      }
    }

    Map<UUID, List<TripExpenseItemShare>> itemSharesByItem =
        allItemIds.isEmpty()
            ? Map.of()
            : itemShareRepository.findByIdItemIdIn(allItemIds).stream()
                .collect(Collectors.groupingBy(s -> s.getId().getItemId()));

    List<ExpenseDto> result = new ArrayList<>(expenses.size());
    for (TripExpense exp : expenses) {
      List<TripExpenseShare> expShares =
          new ArrayList<>(sharesByExp.getOrDefault(exp.getId(), List.of()));
      expShares.sort(
          Comparator.comparingInt(
                  (TripExpenseShare s) ->
                      sortOrderById.getOrDefault(s.getId().getParticipantId(), Integer.MAX_VALUE))
              .thenComparing(s -> s.getId().getParticipantId().toString()));

      List<TripExpenseItem> expItems = itemsByExp.getOrDefault(exp.getId(), List.of());
      List<ExpenseItemDto> itemDtos = new ArrayList<>(expItems.size());
      Map<UUID, List<ExplanationLineDto>> itemizedExplanations = new HashMap<>();
      Map<UUID, Long> itemSubtotalByParticipant = new HashMap<>();
      long itemTotalMinor = 0L;
      List<String> adjLabels = new ArrayList<>();

      for (TripExpenseItem item : expItems) {
        List<TripExpenseItemShare> iShares =
            new ArrayList<>(itemSharesByItem.getOrDefault(item.getId(), List.of()));
        iShares.sort(
            Comparator.comparingInt(
                    (TripExpenseItemShare s) ->
                        sortOrderById.getOrDefault(
                            s.getId().getParticipantId(), Integer.MAX_VALUE))
                .thenComparing(s -> s.getId().getParticipantId().toString()));

        BigDecimal lineTotalWeight =
            iShares.stream()
                .map(TripExpenseItemShare::getWeight)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        String lineTotalStr = plainDecimal(lineTotalWeight);

        List<ExpenseItemShareDto> iShareDtos = new ArrayList<>(iShares.size());
        for (TripExpenseItemShare is : iShares) {
          UUID pid = is.getId().getParticipantId();
          iShareDtos.add(
              new ExpenseItemShareDto(pid, plainDecimal(is.getWeight()), is.getItemShareMinor()));
          itemSubtotalByParticipant.merge(pid, is.getItemShareMinor(), Math::addExact);
          itemizedExplanations
              .computeIfAbsent(pid, ignored -> new ArrayList<>())
              .add(
                  new ExplanationLineDto(
                      item.getLabel(),
                      plainDecimal(is.getWeight()),
                      lineTotalStr,
                      is.getItemShareMinor()));
        }

        if (item.getKind() == SplitCalculator.ItemKind.ITEM) {
          itemTotalMinor = Math.addExact(itemTotalMinor, item.getAmountMinor());
        } else if (item.getAmountMinor() > 0L) {
          adjLabels.add(
              (item.getKind() == SplitCalculator.ItemKind.DISCOUNT ? "-" : "+") + item.getLabel());
        }

        itemDtos.add(
            new ExpenseItemDto(
                item.getId(),
                item.getKind(),
                item.getLabel(),
                item.getAmountMinor(),
                item.getSortOrder(),
                iShareDtos));
      }

      BigDecimal totalShareWeight =
          expShares.stream()
              .map(TripExpenseShare::getWeight)
              .filter(Objects::nonNull)
              .reduce(BigDecimal.ZERO, BigDecimal::add);
      String totalShareWeightStr =
          totalShareWeight.compareTo(BigDecimal.ZERO) > 0 ? plainDecimal(totalShareWeight) : null;
      String adjLabel = adjLabels.isEmpty() ? "FEE/DISCOUNT" : String.join(", ", adjLabels);

      List<ExpenseShareDto> shareDtos = new ArrayList<>(expShares.size());
      for (TripExpenseShare s : expShares) {
        UUID pid = s.getId().getParticipantId();
        List<ExplanationLineDto> lines;
        if (exp.getSplitMethod() == SplitCalculator.SplitMethod.ITEMIZED) {
          lines = new ArrayList<>(itemizedExplanations.getOrDefault(pid, List.of()));
          long sub = itemSubtotalByParticipant.getOrDefault(pid, 0L);
          long adjDiff = Math.subtractExact(s.getShareMinor(), sub);
          if (adjDiff != 0L) {
            lines.add(
                new ExplanationLineDto(
                    adjLabel, Long.toString(sub), Long.toString(itemTotalMinor), adjDiff));
          }
        } else if (exp.getSplitMethod() == SplitCalculator.SplitMethod.SHARES) {
          lines =
              List.of(
                  new ExplanationLineDto(
                      exp.getTitle(),
                      s.getWeight() != null ? plainDecimal(s.getWeight()) : "1",
                      totalShareWeightStr != null ? totalShareWeightStr : "1",
                      s.getShareMinor()));
        } else {
          lines = List.of(new ExplanationLineDto(exp.getTitle(), null, null, s.getShareMinor()));
        }

        shareDtos.add(
            new ExpenseShareDto(
                pid,
                s.getWeight() != null ? plainDecimal(s.getWeight()) : null,
                s.getShareMinor(),
                s.getRoundingAdjustmentMinor(),
                lines));
      }

      result.add(
          new ExpenseDto(
              exp.getId(),
              exp.getVersion(),
              exp.getTitle(),
              exp.getCategory(),
              exp.getAmountMinor(),
              exp.getCurrency(),
              exp.getSpentAt(),
              exp.getVisibility(),
              exp.getSplitMethod(),
              exp.getPayerParticipantId(),
              exp.getCreatedByUserId(),
              exp.getNote(),
              shareDtos,
              itemDtos,
              exp.getCreatedAt(),
              exp.getUpdatedAt()));
    }
    Map<UUID, Long> counts = commentRepository.counts(expenseIds).stream()
        .collect(Collectors.toMap(fu.tripsense.tripservice.expense.repository.TripExpenseCommentRepository.Count::getExpenseId,
            fu.tripsense.tripservice.expense.repository.TripExpenseCommentRepository.Count::getTotal));
    return result.stream().map(dto -> dto.withExtras(null,
        dto.visibility() == ExpenseVisibility.GROUP ? counts.getOrDefault(dto.id(), 0L) : 0L)).toList();
  }

  private ExpenseDto buildPreviewDto(
      UUID callerUserId,
      String currency,
      UpsertExpenseRequest request,
      PreparedExpense prepared) {
    List<ExpenseShareDto> shareDtos =
        prepared.splitResult().shares().stream()
            .map(
                s ->
                    new ExpenseShareDto(
                        s.participantId(),
                        s.weight() != null ? plainDecimal(s.weight()) : null,
                        s.shareMinor(),
                        s.roundingAdjustmentMinor(),
                        s.explanation().stream()
                            .map(
                                e ->
                                    new ExplanationLineDto(
                                        e.label(), e.weight(), e.totalWeight(), e.amountMinor()))
                            .toList()))
            .toList();

    List<ExpenseItemDto> itemDtos =
        prepared.splitResult().computedItems().stream()
            .map(
                i ->
                    new ExpenseItemDto(
                        null,
                        i.kind(),
                        i.label(),
                        i.amountMinor(),
                        i.sortOrder(),
                        i.shares().stream()
                            .map(
                                is ->
                                    new ExpenseItemShareDto(
                                        is.participantId(),
                                        plainDecimal(is.weight()),
                                        is.itemShareMinor()))
                            .toList()))
            .toList();

    Instant now = Instant.now();
    return new ExpenseDto(
        null,
        null,
        prepared.title(),
        request.category(),
        request.amountMinor(),
        currency,
        request.spentAt() != null ? request.spentAt() : now,
        request.visibility(),
        prepared.effectiveMethod(),
        prepared.payerId(),
        callerUserId,
        prepared.note(),
        shareDtos,
        itemDtos,
        now,
        now);
  }

  TripExpenseLedger ensureLedgerAndMembersInitialized(Trip trip) {
    UUID tripId = trip.getId();
    Optional<TripExpenseLedger> existingLedger = ledgerRepository.findById(tripId);
    if (existingLedger.isEmpty()) {
      String currency = CurrencyRoundingPolicy.normalizeCurrency(trip.getBudgetCurrency());
      long rounding = CurrencyRoundingPolicy.defaultTransferRoundingMinor(currency);
      ledgerRepository.insertIgnore(tripId, currency, rounding);
    }

    List<TripExpenseParticipant> existingParticipants =
        participantRepository.findByTripIdOrderBySortOrderAscIdAsc(tripId);
    Map<UUID, TripExpenseParticipant> memberParticipantsByUser = new HashMap<>();
    int maxOrder = 0;
    for (TripExpenseParticipant p : existingParticipants) {
      if (p.getSortOrder() != null && p.getSortOrder() > maxOrder) {
        maxOrder = p.getSortOrder();
      }
      if (p.getUserId() != null) {
        memberParticipantsByUser.put(p.getUserId(), p);
      }
    }

    Set<UUID> expectedActiveUserIds = new LinkedHashSet<>();
    expectedActiveUserIds.add(trip.getOwnerUserId());
    List<TripMember> members = new ArrayList<>(tripMemberRepository.findByTripId(tripId));
    members.sort(
        Comparator.comparing(
                TripMember::getJoinedAt, Comparator.nullsLast(Comparator.naturalOrder()))
            .thenComparing(m -> m.getUserId().toString()));
    for (TripMember member : members) {
      expectedActiveUserIds.add(member.getUserId());
    }

    for (UUID activeUserId : expectedActiveUserIds) {
      TripExpenseParticipant current = memberParticipantsByUser.get(activeUserId);
      if (current == null || current.getStatus() != ParticipantStatus.ACTIVE) {
        maxOrder++;
        participantRepository.upsertActiveMember(UUID.randomUUID(), tripId, activeUserId, maxOrder);
      }
    }

    return ledgerRepository
        .findById(tripId)
        .orElseThrow(() -> new IllegalStateException("Failed to initialize trip expense ledger"));
  }

  private TripExpenseLedger lockEditableLedger(UUID tripId, TripAccess access) {
    if (access.tripArchived()) {
      throw new ConflictException(
          "LEDGER_READ_ONLY", "Archived trip ledger only accepts settlements");
    }
    TripExpenseLedger ledger = lockLedgerForSettlement(tripId);
    if (ledger.getLockedAt() != null) {
      throw new ConflictException(
          "LEDGER_READ_ONLY", "Expense ledger is locked; only settlements can be recorded");
    }
    return ledger;
  }

  private TripExpenseLedger lockLedgerForSettlement(UUID tripId) {
    return ledgerRepository
        .findByTripIdForUpdate(tripId)
        .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Trip ledger not found"));
  }

  long bumpRevision(TripExpenseLedger ledger) {
    long next = (ledger.getRevision() == null ? 0L : ledger.getRevision()) + 1L;
    ledger.setRevision(next);
    ledgerRepository.save(ledger);
    return next;
  }

  void publishLedgerEvent(UUID tripId, long revision, UUID actorUserId) {
    collaborationRealtime.publishExpenseAfterCommit(
        TripExpenseEventDto.ledgerChanged(tripId, revision, actorUserId));
  }

  void recordAudit(
      UUID tripId,
      UUID actorUserId,
      String action,
      String entityType,
      UUID entityId,
      boolean personal,
      Map<String, Object> diff) {
    auditRepository.save(
        TripExpenseAuditEvent.builder()
            .tripId(tripId)
            .actorUserId(actorUserId)
            .action(action)
            .entityType(entityType)
            .entityId(entityId)
            .personal(personal)
            .diff(diff == null || diff.isEmpty() ? null : diff)
            .build());
  }

  TripAccess requireTripWriteAccess(UUID userId, UUID tripId) {
    tripRepository.findNonDeletedByIdForUpdate(tripId)
        .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Trip not found"));
    return requireTripAccess(userId, tripId);
  }

  TripAccess requireTripAccess(UUID userId, UUID tripId) {
    if (!expensesEnabled || userId == null || tripId == null) {
      throw new NotFoundException("TRIP_NOT_FOUND", "Trip not found");
    }
    Trip trip =
        tripRepository
            .findById(tripId)
            .filter(t -> t.getDeletedAt() == null)
            .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Trip not found"));

    boolean archived = trip.getStatus() == TripStatus.ARCHIVED || trip.getArchivedAt() != null;
    if (trip.getOwnerUserId().equals(userId)) {
      return new TripAccess(trip, true, archived);
    }
    TripMember member =
        tripMemberRepository
            .findByTripIdAndUserId(tripId, userId)
            .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Trip not found"));
    return new TripAccess(trip, member.getRole() == TripMemberRole.OWNER, archived);
  }

  private TripExpense requireVisibleActiveExpense(UUID userId, UUID tripId, UUID expenseId) {
    TripExpense expense =
        expenseRepository
            .findByIdAndTripId(expenseId, tripId)
            .filter(e -> e.getDeletedAt() == null)
            .orElseThrow(() -> new NotFoundException("EXPENSE_NOT_FOUND", "Expense not found"));

    if (expense.getVisibility() == ExpenseVisibility.PERSONAL
        && !userId.equals(expense.getCreatedByUserId())) {
      throw new NotFoundException("EXPENSE_NOT_FOUND", "Expense not found");
    }
    return expense;
  }

  private TripExpense requireEditableExpense(
      UUID userId, TripAccess access, UUID tripId, UUID expenseId) {
    TripExpense expense = requireVisibleActiveExpense(userId, tripId, expenseId);
    if (expense.getVisibility() == ExpenseVisibility.PERSONAL) {
      if (!userId.equals(expense.getCreatedByUserId())) {
        throw new NotFoundException("EXPENSE_NOT_FOUND", "Expense not found");
      }
      return expense;
    }
    if (!access.isOwner() && !userId.equals(expense.getCreatedByUserId())) {
      throw new ForbiddenException(
          "EXPENSE_FORBIDDEN", "Only the creator or trip owner can modify this expense");
    }
    return expense;
  }

  private TripExpenseParticipant requireMemberParticipant(
      UUID userId, Collection<TripExpenseParticipant> participants) {
    return participants.stream()
        .filter(p -> userId.equals(p.getUserId()))
        .findFirst()
        .orElseThrow(
            () -> new NotFoundException("PARTICIPANT_NOT_FOUND", "Member participant not found"));
  }

  private static UUID representativeOf(TripExpenseParticipant participant) {
    return participant.getSettleViaParticipantId() != null
        ? participant.getSettleViaParticipantId()
        : participant.getId();
  }

  private void validateSettleViaTarget(
      UUID selfId, UUID settleViaId, Map<UUID, TripExpenseParticipant> byId) {
    if (selfId != null && selfId.equals(settleViaId)) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Participant cannot settle via themselves");
    }
    TripExpenseParticipant rep = byId.get(settleViaId);
    if (rep == null) {
      throw new NotFoundException("PARTICIPANT_NOT_FOUND", "Settle-via participant not found");
    }
    if (rep.getKind() != ParticipantKind.MEMBER
        || rep.getStatus() != ParticipantStatus.ACTIVE
        || rep.getSettleViaParticipantId() != null) {
      throw unprocessable(
          "EXPENSE_INVALID_INPUT",
          "Settle-via target must be an active household-representative trip member");
    }
  }

  private boolean isParticipantInUse(UUID tripId, UUID participantId) {
    return isParticipantHistoryReferenced(participantId)
        || participantRepository.existsByTripIdAndSettleViaParticipantId(tripId, participantId);
  }

  private boolean isParticipantHistoryReferenced(UUID participantId) {
    return expenseRepository.existsByPayerParticipantId(participantId)
        || shareRepository.existsByIdParticipantId(participantId)
        || itemShareRepository.existsByIdParticipantId(participantId)
        || settlementRepository.existsByFromParticipantIdOrToParticipantId(
            participantId, participantId);
  }

  private static BigDecimal validateOptionalWeight(BigDecimal input, BigDecimal fallback) {
    if (input == null) {
      return fallback;
    }
    BigDecimal stripped = input.stripTrailingZeros();
    if (Math.max(0, stripped.scale()) > 3
        || input.compareTo(BigDecimal.ZERO) <= 0
        || input.compareTo(SplitCalculator.MAX_WEIGHT) > 0) {
      throw unprocessable(
          "EXPENSE_INVALID_INPUT",
          "Default weight must be in (0, 100] with at most 3 decimal places");
    }
    return input;
  }

  private static String sanitizeRequiredText(String raw, int maxLen, String fieldLabel) {
    if (raw == null || raw.isBlank()) {
      throw unprocessable("EXPENSE_INVALID_INPUT", fieldLabel + " must not be blank");
    }
    String trimmed = raw.trim();
    if (trimmed.length() > maxLen) {
      throw unprocessable("EXPENSE_INVALID_INPUT", fieldLabel + " exceeds maximum length");
    }
    return trimmed;
  }

  private static String sanitizeOptionalText(String raw, int maxLen) {
    if (raw == null || raw.isBlank()) {
      return null;
    }
    String trimmed = raw.trim();
    if (trimmed.length() > maxLen) {
      throw unprocessable("EXPENSE_INVALID_INPUT", "Text field exceeds maximum length");
    }
    return trimmed;
  }

  private static TripServiceException unprocessable(String code, String message) {
    return new TripServiceException(code, message, HttpStatus.UNPROCESSABLE_ENTITY);
  }

  private static String plainDecimal(BigDecimal value) {
    return value.stripTrailingZeros().toPlainString();
  }

  private ParticipantDto toParticipantDto(TripExpenseParticipant p) {
    return new ParticipantDto(
        p.getId(),
        p.getKind(),
        p.getUserId(),
        p.getDisplayName(),
        p.getAgeGroup(),
        plainDecimal(p.getDefaultWeight()),
        p.getSettleViaParticipantId(),
        p.getManagedByUserId(),
        p.getStatus(),
        p.getSortOrder());
  }

  private HouseholdDto toHouseholdDto(BalanceCalculator.HouseholdBalance h) {
    return new HouseholdDto(
        h.representativeParticipantId(),
        h.memberParticipantIds(),
        h.paidMinor(),
        h.owedMinor(),
        h.sentConfirmedMinor(),
        h.receivedConfirmedMinor(),
        h.pendingNetMinor(),
        h.netExactMinor(),
        h.netRoundedMinor(),
        h.roundingDeltaMinor());
  }

  private SettlementDto toSettlementDto(TripSettlement s) {
    return new SettlementDto(
        s.getId(),
        s.getFromParticipantId(),
        s.getToParticipantId(),
        s.getAmountMinor(),
        s.getStatus(),
        s.getNote(),
        s.getRecordedByUserId(),
        s.getResolvedByUserId(),
        s.getResolvedAt(),
        s.getVersion() != null ? s.getVersion() : 0L,
        s.getCreatedAt());
  }
}
