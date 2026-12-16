package fu.tripsense.tripservice.expense.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.entity.TripMember;
import fu.tripsense.tripservice.enums.TripMemberRole;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.ConflictException;
import fu.tripsense.tripservice.exception.ForbiddenException;
import fu.tripsense.tripservice.exception.NotFoundException;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateParticipantRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.CreateSettlementRequest;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ShareInputDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.UpsertExpenseRequest;
import fu.tripsense.tripservice.expense.entity.TripExpense;
import fu.tripsense.tripservice.expense.entity.TripExpenseAuditEvent;
import fu.tripsense.tripservice.expense.entity.TripExpenseLedger;
import fu.tripsense.tripservice.expense.entity.TripExpenseParticipant;
import fu.tripsense.tripservice.expense.entity.TripExpenseShare;
import fu.tripsense.tripservice.expense.entity.TripSettlement;
import fu.tripsense.tripservice.expense.enums.ExpenseCategory;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import fu.tripsense.tripservice.expense.enums.ParticipantAgeGroup;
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
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class ExpenseLedgerServiceTest {

  private static final UUID TRIP_ID = UUID.fromString("11111111-1111-1111-1111-111111111111");
  private static final UUID OWNER_USER = UUID.fromString("aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa");
  private static final UUID MEMBER_BINH = UUID.fromString("bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb");
  private static final UUID OUTSIDER_USER = UUID.fromString("cccccccc-cccc-cccc-cccc-cccccccccccc");

  private static final UUID P_OWNER = UUID.fromString("00000000-0000-0000-0000-000000000001");
  private static final UUID P_BINH = UUID.fromString("00000000-0000-0000-0000-000000000002");

  @Mock private TripRepository tripRepository;
  @Mock private TripMemberRepository tripMemberRepository;
  @Mock private TripExpenseLedgerRepository ledgerRepository;
  @Mock private TripExpenseParticipantRepository participantRepository;
  @Mock private TripExpenseRepository expenseRepository;
  @Mock private TripExpenseShareRepository shareRepository;
  @Mock private TripExpenseItemRepository itemRepository;
  @Mock private TripExpenseItemShareRepository itemShareRepository;
  @Mock private TripSettlementRepository settlementRepository;
  @Mock private TripExpenseAuditEventRepository auditRepository;
  @Mock private CollaborationRealtime collaborationRealtime;
  @Mock private fu.tripsense.tripservice.expense.repository.TripExpenseCommentRepository commentRepository;
  @Mock private fu.tripsense.tripservice.expense.repository.TripExpenseFinalizationRepository finalizationRepository;

  private ExpenseLedgerService service;
  private Trip trip;
  private TripExpenseLedger ledger;
  private Map<UUID, TripExpenseParticipant> participantStore;
  private Map<UUID, TripExpense> expenseStore;
  private List<TripExpenseShare> shareStore;
  private Map<UUID, TripSettlement> settlementStore;

  @BeforeEach
  void setUp() {
    service =
        new ExpenseLedgerService(
            tripRepository,
            tripMemberRepository,
            ledgerRepository,
            participantRepository,
            expenseRepository,
            shareRepository,
            itemRepository,
            itemShareRepository,
            settlementRepository,
            auditRepository,
            collaborationRealtime, commentRepository, finalizationRepository);

    trip = new Trip();
    trip.setId(TRIP_ID);
    trip.setOwnerUserId(OWNER_USER);
    trip.setBudgetCurrency("VND");
    trip.setStatus(TripStatus.CONFIRMED);

    ledger =
        TripExpenseLedger.builder()
            .tripId(TRIP_ID)
            .currency("VND")
            .transferRoundingMinor(1_000L)
            .revision(1L)
            .build();

    participantStore = new LinkedHashMap<>();
    participantStore.put(
        P_OWNER,
        TripExpenseParticipant.builder()
            .id(P_OWNER)
            .tripId(TRIP_ID)
            .kind(ParticipantKind.MEMBER)
            .userId(OWNER_USER)
            .defaultWeight(BigDecimal.ONE)
            .status(ParticipantStatus.ACTIVE)
            .sortOrder(1)
            .build());
    participantStore.put(
        P_BINH,
        TripExpenseParticipant.builder()
            .id(P_BINH)
            .tripId(TRIP_ID)
            .kind(ParticipantKind.MEMBER)
            .userId(MEMBER_BINH)
            .defaultWeight(BigDecimal.ONE)
            .status(ParticipantStatus.ACTIVE)
            .sortOrder(2)
            .build());

    expenseStore = new LinkedHashMap<>();
    shareStore = new ArrayList<>();
    settlementStore = new LinkedHashMap<>();

    TripMember binhMember =
        TripMember.builder()
            .id(UUID.randomUUID())
            .trip(trip)
            .userId(MEMBER_BINH)
            .role(TripMemberRole.VIEWER) // AC: VIEWER can also record expenses
            .joinedAt(Instant.now())
            .build();

    when(tripRepository.findNonDeletedByIdForUpdate(TRIP_ID)).thenReturn(Optional.of(trip));
    when(tripRepository.findById(TRIP_ID)).thenReturn(Optional.of(trip));
    when(tripMemberRepository.findByTripId(TRIP_ID)).thenReturn(List.of(binhMember));
    when(tripMemberRepository.findByTripIdAndUserId(TRIP_ID, MEMBER_BINH))
        .thenReturn(Optional.of(binhMember));
    when(tripMemberRepository.findByTripIdAndUserId(TRIP_ID, OUTSIDER_USER))
        .thenReturn(Optional.empty());

    when(ledgerRepository.findById(TRIP_ID)).thenReturn(Optional.of(ledger));
    when(ledgerRepository.findByTripIdForUpdate(TRIP_ID)).thenReturn(Optional.of(ledger));
    when(ledgerRepository.save(any())).thenAnswer(inv -> inv.getArgument(0));

    when(participantRepository.findByTripIdOrderBySortOrderAscIdAsc(TRIP_ID))
        .thenAnswer(inv -> new ArrayList<>(participantStore.values()));
    when(participantRepository.findByIdAndTripId(any(), any()))
        .thenAnswer(
            inv -> {
              UUID id = inv.getArgument(0);
              UUID tid = inv.getArgument(1);
              TripExpenseParticipant p = participantStore.get(id);
              return (p != null && tid.equals(p.getTripId())) ? Optional.of(p) : Optional.empty();
            });
    when(participantRepository.findByTripIdAndUserId(any(), any()))
        .thenAnswer(
            inv -> {
              UUID tid = inv.getArgument(0);
              UUID uid = inv.getArgument(1);
              return participantStore.values().stream()
                  .filter(p -> tid.equals(p.getTripId()) && uid.equals(p.getUserId()))
                  .findFirst();
            });
    when(participantRepository.findMaxSortOrder(TRIP_ID))
        .thenAnswer(inv -> participantStore.size());
    when(participantRepository.save(any()))
        .thenAnswer(
            inv -> {
              TripExpenseParticipant p = inv.getArgument(0);
              participantStore.put(p.getId(), p);
              return p;
            });

    when(expenseRepository.saveAndFlush(any()))
        .thenAnswer(
            inv -> {
              TripExpense e = inv.getArgument(0);
              if (e.getVersion() == null) {
                e.setVersion(0L);
              } else {
                e.setVersion(e.getVersion() + 1L);
              }
              expenseStore.put(e.getId(), e);
              return e;
            });
    when(expenseRepository.findByIdAndTripId(any(), any()))
        .thenAnswer(
            inv -> {
              UUID id = inv.getArgument(0);
              UUID tid = inv.getArgument(1);
              TripExpense e = expenseStore.get(id);
              return (e != null && tid.equals(e.getTripId())) ? Optional.of(e) : Optional.empty();
            });
    when(expenseRepository.findByTripIdAndCreatedByUserIdAndClientRequestId(any(), any(), any()))
        .thenAnswer(
            inv -> {
              UUID tid = inv.getArgument(0);
              UUID uid = inv.getArgument(1);
              UUID cid = inv.getArgument(2);
              return expenseStore.values().stream()
                  .filter(
                      e ->
                          tid.equals(e.getTripId())
                              && uid.equals(e.getCreatedByUserId())
                              && cid.equals(e.getClientRequestId()))
                  .findFirst();
            });
    when(expenseRepository.findByTripIdAndVisibilityAndDeletedAtIsNullOrderBySpentAtDescIdDesc(
            TRIP_ID, ExpenseVisibility.GROUP))
        .thenAnswer(
            inv ->
                expenseStore.values().stream()
                    .filter(
                        e ->
                            e.getDeletedAt() == null
                                && e.getVisibility() == ExpenseVisibility.GROUP)
                    .toList());
    when(expenseRepository.findVisibleByTripId(any(), any()))
        .thenAnswer(
            inv -> {
              UUID uid = inv.getArgument(1);
              return expenseStore.values().stream()
                  .filter(
                      e ->
                          e.getDeletedAt() == null
                              && (e.getVisibility() == ExpenseVisibility.GROUP
                                  || uid.equals(e.getCreatedByUserId())))
                  .toList();
            });

    when(shareRepository.saveAll(any()))
        .thenAnswer(
            inv -> {
              List<TripExpenseShare> list = inv.getArgument(0);
              shareStore.addAll(list);
              return list;
            });
    when(shareRepository.findByIdExpenseIdIn(any()))
        .thenAnswer(
            inv -> {
              List<UUID> ids = new ArrayList<>(inv.getArgument(0));
              return shareStore.stream()
                  .filter(s -> ids.contains(s.getId().getExpenseId()))
                  .toList();
            });
    when(shareRepository.findByIdExpenseId(any()))
        .thenAnswer(
            inv -> {
              UUID id = inv.getArgument(0);
              return shareStore.stream()
                  .filter(s -> id.equals(s.getId().getExpenseId()))
                  .toList();
            });

    when(settlementRepository.save(any()))
        .thenAnswer(
            inv -> {
              TripSettlement s = inv.getArgument(0);
              if (s.getVersion() == null) s.setVersion(0L);
              settlementStore.put(s.getId(), s);
              return s;
            });
    when(settlementRepository.findByTripIdOrderByCreatedAtDescIdDesc(TRIP_ID))
        .thenAnswer(inv -> new ArrayList<>(settlementStore.values()));
    when(settlementRepository.findByIdAndTripId(any(), any()))
        .thenAnswer(
            inv -> {
              UUID id = inv.getArgument(0);
              UUID tid = inv.getArgument(1);
              TripSettlement s = settlementStore.get(id);
              return (s != null && tid.equals(s.getTripId())) ? Optional.of(s) : Optional.empty();
            });
  }

  @Test
  @DisplayName("AC-5 & AC-7: Outsider gets 404; PERSONAL expense is hidden from OWNER (404), excluded from group totals, and emits 0 SSE")
  void personalExpenseIsolationAndAntiIdor() {
    assertThatThrownBy(() -> service.getLedgerOverview(OUTSIDER_USER, TRIP_ID))
        .isInstanceOfSatisfying(
            NotFoundException.class, ex -> assertThat(ex.code()).isEqualTo("TRIP_NOT_FOUND"));

    var personalCreated =
        service.createExpense(
            MEMBER_BINH,
            TRIP_ID,
            new UpsertExpenseRequest(
                UUID.randomUUID(),
                null,
                "Quà riêng của Bình",
                ExpenseCategory.SHOPPING,
                500_000L,
                Instant.now(),
                ExpenseVisibility.PERSONAL,
                P_BINH,
                SplitCalculator.SplitMethod.SHARES,
                List.of(),
                List.of(),
                null));

    verify(collaborationRealtime, never()).publishExpenseAfterCommit(any());

    ArgumentCaptor<TripExpenseAuditEvent> auditCaptor =
        ArgumentCaptor.forClass(TripExpenseAuditEvent.class);
    verify(auditRepository).save(auditCaptor.capture());
    assertThat(auditCaptor.getValue().isPersonal()).isTrue();

    // Owner cannot read, edit, or see Binh's PERSONAL expense
    assertThatThrownBy(() -> service.getExpense(OWNER_USER, TRIP_ID, personalCreated.id()))
        .isInstanceOfSatisfying(
            NotFoundException.class, ex -> assertThat(ex.code()).isEqualTo("EXPENSE_NOT_FOUND"));
    assertThat(service.listExpenses(OWNER_USER, TRIP_ID, null, null, null, null).items()).isEmpty();
    assertThat(service.listExpenses(MEMBER_BINH, TRIP_ID, null, null, null, null).items())
        .hasSize(1);

    var overview = service.getLedgerOverview(OWNER_USER, TRIP_ID);
    assertThat(overview.totalGroupSpentMinor()).isZero();
  }

  @Test
  @DisplayName("AC-8: Idempotency returns existing expense without duplicate; stale version throws 409 EXPENSE_VERSION_CONFLICT")
  void idempotencyAndOptimisticVersionCheck() {
    UUID reqId = UUID.randomUUID();
    UpsertExpenseRequest req =
        new UpsertExpenseRequest(
            reqId,
            null,
            "Ăn trưa",
            ExpenseCategory.FOOD,
            200_000L,
            Instant.now(),
            ExpenseVisibility.GROUP,
            P_OWNER,
            SplitCalculator.SplitMethod.SHARES,
            List.of(
                new ShareInputDto(P_OWNER, BigDecimal.ONE, null),
                new ShareInputDto(P_BINH, BigDecimal.ONE, null)),
            List.of(),
            null);

    var first = service.createExpense(OWNER_USER, TRIP_ID, req);
    var second = service.createExpense(OWNER_USER, TRIP_ID, req);
    assertThat(second.id()).isEqualTo(first.id());
    assertThat(expenseStore).hasSize(1);

    // Stale version 99 -> 409
    assertThatThrownBy(
            () ->
                service.updateExpense(
                    OWNER_USER,
                    TRIP_ID,
                    first.id(),
                    new UpsertExpenseRequest(
                        null,
                        99L,
                        "Ăn trưa sửa",
                        ExpenseCategory.FOOD,
                        300_000L,
                        Instant.now(),
                        ExpenseVisibility.GROUP,
                        P_OWNER,
                        SplitCalculator.SplitMethod.SHARES,
                        List.of(new ShareInputDto(P_OWNER, BigDecimal.ONE, null)),
                        List.of(),
                        null)))
        .isInstanceOfSatisfying(
            ConflictException.class,
            ex -> assertThat(ex.code()).isEqualTo("EXPENSE_VERSION_CONFLICT"));
  }

  @Test
  @DisplayName("AC-9: Companion household grouping, leaveTrip unsettled block, removeMember LEFT transition, and ARCHIVED settlement support")
  void householdExitAndArchivedSettlementLifecycle() {
    // Binh adds elderly mother "Bà Năm" settling via Binh
    var baNam =
        service.createGuestParticipant(
            MEMBER_BINH,
            TRIP_ID,
            new CreateParticipantRequest("Bà Năm", ParticipantAgeGroup.SENIOR, null, null));
    assertThat(baNam.settleViaParticipantId()).isEqualTo(P_BINH);

    // Owner pays 300,000 split equally among Owner, Binh, Bà Năm (100k each -> Binh household owes 200k)
    service.createExpense(
        OWNER_USER,
        TRIP_ID,
        new UpsertExpenseRequest(
            UUID.randomUUID(),
            null,
            "Vé tham quan",
            ExpenseCategory.TICKET,
            300_000L,
            Instant.now(),
            ExpenseVisibility.GROUP,
            P_OWNER,
            SplitCalculator.SplitMethod.SHARES,
            List.of(
                new ShareInputDto(P_OWNER, null, null),
                new ShareInputDto(P_BINH, null, null),
                new ShareInputDto(baNam.id(), null, null)),
            List.of(),
            null));

    // Binh tries to leave trip while household owes 200,000 -> blocked with 409 MEMBER_HAS_UNSETTLED_BALANCE
    assertThatThrownBy(() -> service.onBeforeMemberLeave(TRIP_ID, MEMBER_BINH))
        .isInstanceOfSatisfying(
            ConflictException.class,
            ex -> assertThat(ex.code()).isEqualTo("MEMBER_HAS_UNSETTLED_BALANCE"));

    // Suppose Owner removes Binh -> Binh & Bà Năm transition to LEFT; new expenses cannot target Binh
    when(shareRepository.existsByIdParticipantId(P_BINH)).thenReturn(true);
    when(shareRepository.existsByIdParticipantId(baNam.id())).thenReturn(true);
    service.onMemberRemoved(TRIP_ID, MEMBER_BINH, OWNER_USER);

    assertThat(participantStore.get(P_BINH).getStatus()).isEqualTo(ParticipantStatus.LEFT);
    assertThat(participantStore.get(baNam.id()).getStatus()).isEqualTo(ParticipantStatus.LEFT);

    assertThatThrownBy(
            () ->
                service.createExpense(
                    OWNER_USER,
                    TRIP_ID,
                    new UpsertExpenseRequest(
                        UUID.randomUUID(),
                        null,
                        "Khoản mới",
                        ExpenseCategory.FOOD,
                        100_000L,
                        Instant.now(),
                        ExpenseVisibility.GROUP,
                        P_OWNER,
                        SplitCalculator.SplitMethod.SHARES,
                        List.of(new ShareInputDto(P_BINH, null, null)),
                        List.of(),
                        null)))
        .isInstanceOfSatisfying(
            TripServiceException.class,
            ex -> assertThat(ex.code()).isEqualTo("EXPENSE_INVALID_INPUT"));

    // Trip becomes ARCHIVED -> expenses become read-only (409 LEDGER_READ_ONLY), but Owner can still settle the 200,000!
    trip.setStatus(TripStatus.ARCHIVED);

    assertThatThrownBy(
            () ->
                service.createGuestParticipant(
                    OWNER_USER,
                    TRIP_ID,
                    new CreateParticipantRequest("Khách mới", null, null, null)))
        .isInstanceOfSatisfying(
            ConflictException.class, ex -> assertThat(ex.code()).isEqualTo("LEDGER_READ_ONLY"));

    // Owner records receiving 200,000 from LEFT Binh household -> auto-CONFIRMED, ledger reaches 0 transfers!
    var settlement =
        service.createSettlement(
            OWNER_USER,
            TRIP_ID,
            new CreateSettlementRequest(UUID.randomUUID(), P_BINH, P_OWNER, 200_000L, "Tiền mặt"));
    assertThat(settlement.status()).isEqualTo(SettlementStatus.CONFIRMED);

    var afterSettle = service.getLedgerOverview(OWNER_USER, TRIP_ID);
    assertThat(afterSettle.editable()).isFalse();
    assertThat(afterSettle.plan().transfers()).isEmpty();
  }

  @Test
  @DisplayName("Settlement confirmation: sender cannot self-confirm recipient's settlement (403 EXPENSE_FORBIDDEN)")
  void senderCannotSelfConfirmSettlement() {
    var created =
        service.createSettlement(
            MEMBER_BINH,
            TRIP_ID,
            new CreateSettlementRequest(UUID.randomUUID(), P_BINH, P_OWNER, 100_000L, "CK"));
    assertThat(created.status()).isEqualTo(SettlementStatus.PENDING_CONFIRMATION);

    assertThatThrownBy(() -> service.confirmSettlement(MEMBER_BINH, TRIP_ID, created.id()))
        .isInstanceOfSatisfying(
            ForbiddenException.class, ex -> assertThat(ex.code()).isEqualTo("EXPENSE_FORBIDDEN"));

    var confirmed = service.confirmSettlement(OWNER_USER, TRIP_ID, created.id());
    assertThat(confirmed.status()).isEqualTo(SettlementStatus.CONFIRMED);
  }
}
