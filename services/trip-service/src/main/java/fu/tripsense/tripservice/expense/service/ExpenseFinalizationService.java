package fu.tripsense.tripservice.expense.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import fu.tripsense.tripservice.exception.*;
import fu.tripsense.tripservice.expense.dto.ExpenseCollaborationDtos.*;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseLedgerOverviewDto;
import fu.tripsense.tripservice.expense.entity.*;
import fu.tripsense.tripservice.expense.enums.SettlementStatus;
import fu.tripsense.tripservice.expense.repository.*;
import java.time.Instant;
import java.util.*;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.*;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ExpenseFinalizationService {
  private final ExpenseLedgerService ledgerService;
  private final TripExpenseLedgerRepository ledgers;
  private final TripExpenseFinalizationRepository finalizations;
  private final ObjectMapper mapper;

  public record Result(FinalizationDto value, boolean replayed) {}

  @Transactional
  public Result finalizeLedger(UUID userId, UUID tripId, FinalizeRequest request) {
    var access = ledgerService.requireTripWriteAccess(userId, tripId);
    requireOwner(access.isOwner());
    TripExpenseLedger ledger = ledgerService.ensureLedgerAndMembersInitialized(access.trip());
    ledger = ledgers.findByTripIdForUpdate(tripId).orElseThrow();
    String hash = ExpenseRequestSupport.hash(request.expectedRevision().toString());
    var previous = finalizations.findByTripIdAndClientRequestId(tripId, request.clientRequestId());
    if (previous.isPresent()) {
      if (!hash.equals(previous.get().getRequestHash())) throw new ConflictException("IDEMPOTENCY_KEY_REUSED", "Request key was already used");
      return new Result(toDto(previous.get(), ledger.getCurrentFinalizationId()), true);
    }
    if (access.tripArchived()) throw new ConflictException("LEDGER_READ_ONLY", "Archived trip cannot be finalized");
    if (ledger.getLockedAt() != null) throw new ConflictException("LEDGER_ALREADY_FINALIZED", "Ledger was already finalized");
    requireRevision(ledger, request.expectedRevision());
    var overview = ledgerService.getLedgerOverview(userId, tripId);
    if (overview.settlements().stream().anyMatch(s -> s.status() == SettlementStatus.PENDING_CONFIRMATION)) {
      throw new ConflictException("LEDGER_PENDING_SETTLEMENTS", "Resolve pending settlements before finalizing");
    }
    Snapshot snapshot = new Snapshot(overview.budget(), overview.totalGroupSpentMinor(), overview.currency(),
        overview.currencyScale(), overview.transferRoundingMinor(), overview.households(), overview.plan());
    Instant now = Instant.now();
    long revision = ledgerService.bumpRevision(ledger);
    TripExpenseFinalization finalized = finalizations.saveAndFlush(TripExpenseFinalization.builder()
        .id(UUID.randomUUID()).tripId(tripId).clientRequestId(request.clientRequestId()).requestHash(hash)
        .revision(revision).createdByUserId(userId).snapshotVersion((short)1)
        .snapshot(mapper.convertValue(snapshot, new TypeReference<Map<String, Object>>() {})).createdAt(now).build());
    ledger.setCurrentFinalizationId(finalized.getId());
    ledger.setLockedAt(now);
    ledgers.save(ledger);
    ledgerService.recordAudit(tripId, userId, "LEDGER_FINALIZED", "LEDGER", tripId, false,
        Map.of("finalizationId", finalized.getId().toString(), "revision", revision));
    ledgerService.publishLedgerEvent(tripId, revision, userId);
    return new Result(toDto(finalized, finalized.getId()), false);
  }

  @Transactional
  public ExpenseLedgerOverviewDto reopen(UUID userId, UUID tripId, ReopenRequest request) {
    var access = ledgerService.requireTripWriteAccess(userId, tripId);
    requireOwner(access.isOwner());
    if (access.tripArchived()) throw new ConflictException("LEDGER_READ_ONLY", "Archived ledger cannot be reopened");
    TripExpenseLedger ledger = ledgers.findByTripIdForUpdate(tripId)
        .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Ledger not found"));
    requireRevision(ledger, request.expectedRevision());
    if (ledger.getLockedAt() == null) throw new ConflictException("LEDGER_VERSION_CONFLICT", "Ledger is already open");
    String reason = request.reason().strip();
    if (reason.isEmpty() || reason.length() > 300) throw new ValidationException("VALIDATION_FAILED", "A reopening reason is required");
    UUID old = ledger.getCurrentFinalizationId();
    ledger.setLockedAt(null);
    ledger.setCurrentFinalizationId(null);
    long revision = ledgerService.bumpRevision(ledger);
    ledgerService.recordAudit(tripId, userId, "LEDGER_REOPENED", "LEDGER", tripId, false,
        Map.of("reason", reason, "finalizationId", old == null ? "" : old.toString(), "revision", revision));
    ledgerService.publishLedgerEvent(tripId, revision, userId);
    return ledgerService.getLedgerOverview(userId, tripId);
  }

  @Transactional(readOnly = true)
  public FinalizationDto get(UUID userId, UUID tripId, UUID id) {
    ledgerService.requireTripAccess(userId, tripId);
    TripExpenseFinalization finalization = finalizations.findByIdAndTripId(id, tripId)
        .orElseThrow(() -> new NotFoundException("FINALIZATION_NOT_FOUND", "Finalization not found"));
    UUID current = ledgers.findById(tripId).map(TripExpenseLedger::getCurrentFinalizationId).orElse(null);
    return toDto(finalization, current);
  }

  @Transactional(readOnly = true)
  public FinalizationPage list(UUID userId, UUID tripId, String cursor, int limit) {
    ledgerService.requireTripAccess(userId, tripId);
    var after = ExpenseRequestSupport.parse(cursor);
    int size = Math.min(Math.max(limit, 1), 50);
    Specification<TripExpenseFinalization> spec = (root, query, cb) -> {
      var predicate = cb.equal(root.get("tripId"), tripId);
      if (after != null) predicate = cb.and(predicate, cb.or(cb.lessThan(root.get("createdAt"), after.time()),
          cb.and(cb.equal(root.get("createdAt"), after.time()), cb.lessThan(root.get("id"), after.id()))));
      return predicate;
    };
    List<TripExpenseFinalization> rows = finalizations.findAll(spec,
        PageRequest.of(0, size + 1, Sort.by(Sort.Direction.DESC, "createdAt", "id"))).getContent();
    List<TripExpenseFinalization> page = rows.subList(0, Math.min(size, rows.size()));
    UUID current = ledgers.findById(tripId).map(TripExpenseLedger::getCurrentFinalizationId).orElse(null);
    return new FinalizationPage(page.stream().map(f -> new FinalizationSummary(f.getId(), f.getRevision(),
        f.getCreatedAt(), f.getCreatedByUserId(), f.getId().equals(current))).toList(), rows.size() > size
            ? ExpenseRequestSupport.cursor(page.getLast().getCreatedAt(), page.getLast().getId()) : null);
  }

  private FinalizationDto toDto(TripExpenseFinalization entity, UUID current) {
    Snapshot s = mapper.convertValue(entity.getSnapshot(), Snapshot.class);
    return new FinalizationDto(entity.getId(), entity.getTripId(), entity.getRevision(), entity.getCreatedAt(),
        entity.getCreatedByUserId(), entity.getId().equals(current), s.budget(), s.totalGroupSpentMinor(),
        s.currency(), s.currencyScale(), s.transferRoundingMinor(), s.households(), s.plan());
  }
  private static void requireOwner(boolean owner) {
    if (!owner) throw new ForbiddenException("EXPENSE_FORBIDDEN", "Only the trip owner may finalize or reopen the ledger");
  }
  private static void requireRevision(TripExpenseLedger ledger, Long expected) {
    if (!Objects.equals(ledger.getRevision(), expected)) throw new ConflictException("LEDGER_VERSION_CONFLICT", "Ledger changed; refresh before continuing");
  }
}
