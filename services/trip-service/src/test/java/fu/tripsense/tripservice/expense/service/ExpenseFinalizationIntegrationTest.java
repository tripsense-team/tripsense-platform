package fu.tripsense.tripservice.expense.service;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

import fu.tripsense.tripservice.client.UserPublicProfileClient;
import fu.tripsense.tripservice.entity.*;
import fu.tripsense.tripservice.enums.*;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import fu.tripsense.tripservice.expense.domain.SplitCalculator.SplitMethod;
import fu.tripsense.tripservice.expense.dto.ExpenseCollaborationDtos.*;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.*;
import fu.tripsense.tripservice.expense.enums.*;
import fu.tripsense.tripservice.repository.*;
import fu.tripsense.tripservice.support.RealInfrastructureTest;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;
import java.util.concurrent.*;
import org.junit.jupiter.api.*;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.support.TransactionTemplate;

/** Exercises real Flyway constraints and transaction locks against disposable PostgreSQL/Redis. */
@SpringBootTest(properties={"logging.level.root=WARN", "logging.level.org.hibernate.SQL=WARN", "logging.level.org.springframework=WARN"})
class ExpenseFinalizationIntegrationTest extends RealInfrastructureTest {
  @Autowired ExpenseLedgerService ledger;
  @Autowired ExpenseFinalizationService finalization;
  @Autowired ExpenseCommentService comments;
  @Autowired ExpenseBudgetGuard budgetGuard;
  @Autowired TripRepository trips;
  @Autowired TripMemberRepository members;
  @Autowired TransactionTemplate transaction;
  @Autowired JdbcTemplate jdbc;
  @Autowired fu.tripsense.tripservice.service.TripCollaborationService collaboration;
  @MockitoBean UserPublicProfileClient profiles;

  UUID owner, member, tripId, payer, other;

  @BeforeEach void fixture() {
    when(profiles.fetchPublicProfiles(any())).thenReturn(Map.of());
    owner=UUID.randomUUID(); member=UUID.randomUUID();
    Trip trip=trips.saveAndFlush(Trip.builder().ownerUserId(owner).name("Expense integration fixture")
        .destinationName("Da Nang").startDate(LocalDate.of(2026,9,2)).endDate(LocalDate.of(2026,9,4))
        .status(TripStatus.CONFIRMED).budgetAmount(new BigDecimal("100000")).budgetCurrency("VND").build());
    tripId=trip.getId();
    members.saveAndFlush(TripMember.builder().trip(trip).userId(member).role(TripMemberRole.VIEWER).build());
    var overview=ledger.getLedgerOverview(owner,tripId);
    payer=overview.me().participantId();
    other=overview.participants().stream().filter(p->member.equals(p.userId())).findFirst().orElseThrow().id();
  }

  @Test void budgetPreviewsAndCommentsRespectPrivacyOwnershipAndIdempotency() {
    var group=ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),110_000,ExpenseVisibility.GROUP,null));
    ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),900_000,ExpenseVisibility.PERSONAL,null));
    assertThat(ledger.getLedgerOverview(member,tripId).budget().spentMinor()).isEqualTo(110_000);
    assertThat(ledger.getLedgerOverview(owner,tripId).budget().overrunMinor()).isEqualTo(10_000);
    var preview=ledger.previewExpenseUpdate(owner,tripId,group.id(),expense(null,80_000,ExpenseVisibility.GROUP,group.version()));
    assertThat(preview.budgetImpact().projected().spentMinor()).isEqualTo(80_000);
    var request=new CreateCommentRequest(UUID.randomUUID(),"<script>alert('x')</script> Discuss the bill");
    var comment=comments.create(member,tripId,group.id(),request);
    assertThat(comments.create(member,tripId,group.id(),request).id()).isEqualTo(comment.id());
    assertThat(ledger.getExpense(owner,tripId,group.id()).commentCount()).isEqualTo(1);
    assertThat(comments.list(owner,tripId,group.id(),null,20).items().getFirst().content()).contains("<script>");
    assertCode("EXPENSE_FORBIDDEN",()->comments.update(owner,tripId,comment.id(),new UpdateCommentRequest(comment.version(),"Cannot impersonate")));
    assertCode("EXPENSE_HAS_SHARED_COMMENTS",()->ledger.updateExpense(owner,tripId,group.id(),expense(null,110_000,ExpenseVisibility.PERSONAL,group.version())));
    var privateExpense=ledger.listExpenses(owner,tripId,null,null,null,100).items().stream().filter(e->e.visibility()==ExpenseVisibility.PERSONAL).findFirst().orElseThrow();
    assertCode("EXPENSE_NOT_FOUND",()->comments.list(member,tripId,privateExpense.id(),null,20));
    assertCode("TRIP_NOT_FOUND",()->comments.list(UUID.randomUUID(),tripId,null,null,20));
    comments.delete(owner,tripId,comment.id(),comment.version());
    assertThat(comments.list(member,tripId,group.id(),null,20).items().getFirst().content()).isNull();
  }

  @Test void finalizationLocksFinancialEditsButAllowsDiscussionSettlementAndReopening() {
    UUID originalRequestId=UUID.randomUUID();
    var saved=ledger.createExpense(owner,tripId,expense(originalRequestId,110_000,ExpenseVisibility.GROUP,null));
    var overview=ledger.getLedgerOverview(owner,tripId);
    var request=new FinalizeRequest(UUID.randomUUID(),overview.revision());
    var result=finalization.finalizeLedger(owner,tripId,request);
    assertThat(result.replayed()).isFalse();
    assertThat(finalization.finalizeLedger(owner,tripId,request).value().id()).isEqualTo(result.value().id());
    assertThat(ledger.getLedgerOverview(owner,tripId).ledgerState()).isEqualTo("FINALIZED");
    assertThat(ledger.createExpense(owner,tripId,expense(originalRequestId,110_000,ExpenseVisibility.GROUP,null)).id()).isEqualTo(saved.id());
    assertCode("LEDGER_READ_ONLY",()->ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),10_000,ExpenseVisibility.GROUP,null)));
    assertCode("LEDGER_READ_ONLY",()->ledger.deleteExpense(owner,tripId,saved.id(),saved.version()));
    assertCode("EXPENSE_FORBIDDEN",()->finalization.reopen(member,tripId,new ReopenRequest(ledger.getLedgerOverview(owner,tripId).revision(),"test")));
    assertCode("LEDGER_BUDGET_LOCKED",()->transaction.execute(status->{
      budgetGuard.beforeUpdate(trips.findNonDeletedByIdForUpdate(tripId).orElseThrow(),owner,new BigDecimal("200000"),"VND");return null;
    }));
    comments.create(member,tripId,null,new CreateCommentRequest(UUID.randomUUID(),"Agreed, sending my share"));
    ledger.createSettlement(owner,tripId,new CreateSettlementRequest(UUID.randomUUID(),other,payer,55_000L,null));
    var settled=ledger.getLedgerOverview(owner,tripId);
    assertThat(settled.ledgerState()).isEqualTo("SETTLED");
    assertThat(settled.plan().transfers()).isEmpty();
    var reopened=finalization.reopen(owner,tripId,new ReopenRequest(settled.revision(),"Forgot a receipt"));
    assertThat(reopened.editable()).isTrue();
    ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),22_000,ExpenseVisibility.GROUP,null));
    var second=finalization.finalizeLedger(owner,tripId,new FinalizeRequest(UUID.randomUUID(),ledger.getLedgerOverview(owner,tripId).revision()));
    assertThat(second.value().totalGroupSpentMinor()).isEqualTo(132_000);
    assertThat(second.value().plan().transfers()).hasSize(1);
    assertThat(second.value().plan().transfers().getFirst().amountMinor()).isEqualTo(11_000);
    var original=finalization.get(owner,tripId,result.value().id());
    assertThat(original.totalGroupSpentMinor()).isEqualTo(110_000);
    assertThat(original.isCurrent()).isFalse();
    assertThat(finalization.list(owner,tripId,null,20).items()).hasSize(2);
  }

  @Test void pendingTransfersPreventClosingAndCommentRateLimitsDoNotBlockDeletion() {
    ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),110_000,ExpenseVisibility.GROUP,null));
    ledger.createSettlement(member,tripId,new CreateSettlementRequest(UUID.randomUUID(),other,payer,55_000L,null));
    assertCode("LEDGER_PENDING_SETTLEMENTS",()->finalization.finalizeLedger(owner,tripId,
        new FinalizeRequest(UUID.randomUUID(),ledger.getLedgerOverview(owner,tripId).revision())));
    CommentDto first=null;
    for(int i=0;i<10;i++){var c=comments.create(owner,tripId,null,new CreateCommentRequest(UUID.randomUUID(),"Comment "+i));if(i==0)first=c;}
    assertCode("COMMENT_RATE_LIMITED",()->comments.create(owner,tripId,null,new CreateCommentRequest(UUID.randomUUID(),"Over limit")));
    comments.delete(owner,tripId,first.id(),first.version());
  }

  @Test void concurrentFinalizationNeverOmitsACommittedExpense() throws Exception {
    long revision=ledger.getLedgerOverview(owner,tripId).revision();
    CountDownLatch gate=new CountDownLatch(1);
    try(var executor=Executors.newVirtualThreadPerTaskExecutor()) {
      var save=executor.submit(()->{gate.await();try{ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),110_000,ExpenseVisibility.GROUP,null));return true;}catch(TripServiceException e){assertThat(e.code()).isEqualTo("LEDGER_READ_ONLY");return false;}});
      var close=executor.submit(()->{gate.await();try{finalization.finalizeLedger(owner,tripId,new FinalizeRequest(UUID.randomUUID(),revision));return true;}catch(TripServiceException e){assertThat(e.code()).isEqualTo("LEDGER_VERSION_CONFLICT");return false;}});
      gate.countDown(); boolean saved=save.get(15,TimeUnit.SECONDS);boolean closed=close.get(15,TimeUnit.SECONDS);
      assertThat(saved).isNotEqualTo(closed);
      var view=ledger.getLedgerOverview(owner,tripId);
      if(saved) {
        var snapshot=finalization.finalizeLedger(owner,tripId,new FinalizeRequest(UUID.randomUUID(),view.revision()));
        assertThat(snapshot.value().totalGroupSpentMinor()).isEqualTo(110_000);
      } else assertThat(view.totalGroupSpentMinor()).isZero();
    }
  }

  @Test void postgresRejectsNullActiveCommentsAndCrossTripParents() {
    UUID id=UUID.randomUUID();
    assertThatThrownBy(()->jdbc.update("INSERT INTO trip_expense_comments(id,trip_id,author_user_id,client_request_id,request_hash,content) VALUES (?,?,?,?,?,?)",
        id,tripId,owner,UUID.randomUUID(),"hash",null)).isInstanceOf(org.springframework.dao.DataIntegrityViolationException.class);
    assertCode("EXPENSE_NOT_FOUND",()->comments.create(owner,tripId,UUID.randomUUID(),new CreateCommentRequest(UUID.randomUUID(),"Unknown parent")));
  }

  @ParameterizedTest
  @EnumSource(SplitMethod.class)
  void editingAnExpensePreservesPersistedSharesAndCanReplaceParticipants(SplitMethod method) {
    var saved=ledger.createExpense(owner,tripId,editableExpense(method,UUID.randomUUID(),null,110_000,true,"Original"));
    var originalShares=saved.shares().stream().map(ExpenseShareDto::shareMinor).toList();
    var noted=ledger.updateExpense(owner,tripId,saved.id(),editableExpense(method,null,saved.version(),110_000,true,"Only a note changed"));
    assertThat(noted.shares()).hasSize(2);
    assertThat(noted.shares().stream().map(ExpenseShareDto::shareMinor).toList()).isEqualTo(originalShares);
    assertThat(ledger.getExpense(owner,tripId,saved.id()).shares()).hasSize(2);
    var updated=ledger.updateExpense(owner,tripId,saved.id(),editableExpense(method,null,noted.version(),120_000,true,"Amount changed"));
    assertThat(updated.shares().stream().mapToLong(ExpenseShareDto::shareMinor).sum()).isEqualTo(120_000);
    assertThat(ledger.getLedgerOverview(owner,tripId).totalGroupSpentMinor()).isEqualTo(120_000);
    var replaced=ledger.updateExpense(owner,tripId,saved.id(),editableExpense(method,null,updated.version(),120_000,false,"Removed a participant"));
    assertThat(replaced.shares()).hasSize(1);
    assertThat(replaced.shares().getFirst().participantId()).isEqualTo(payer);
    assertThat(replaced.shares().getFirst().shareMinor()).isEqualTo(120_000);
    assertThat(ledger.getExpense(owner,tripId,saved.id()).shares()).hasSize(1);
    assertThat(ledger.getLedgerOverview(owner,tripId).totalGroupSpentMinor()).isEqualTo(120_000);
  }

  @Test void memberCanLeaveAfterPayingRoundedSettlementDespiteExactResidual() {
    ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),100_003,ExpenseVisibility.GROUP,null));
    var before=ledger.getLedgerOverview(owner,tripId);
    finalization.finalizeLedger(owner,tripId,new FinalizeRequest(UUID.randomUUID(),before.revision()));
    for(var transfer:before.plan().transfers()) ledger.createSettlement(owner,tripId,
        new CreateSettlementRequest(UUID.randomUUID(),transfer.fromParticipantId(),transfer.toParticipantId(),transfer.amountMinor(),null));
    var settled=ledger.getLedgerOverview(owner,tripId);
    assertThat(settled.ledgerState()).isEqualTo("SETTLED");
    assertThat(settled.households().stream().anyMatch(h->h.netExactMinor()!=0)).isTrue();
    collaboration.leaveTrip(member,tripId);
    assertThat(members.findByTripIdAndUserId(tripId,member)).isEmpty();
    assertThat(ledger.getLedgerOverview(owner,tripId).ledgerState()).isEqualTo("SETTLED");
  }

  @Test void groupedMemberCanLeaveWhenTheirHouseholdIsBalanced() {
    ledger.updateParticipant(member,tripId,other,new UpdateParticipantRequest(null,null,null,payer,false));
    ledger.createExpense(owner,tripId,expense(UUID.randomUUID(),110_000,ExpenseVisibility.GROUP,null));
    assertThat(ledger.getLedgerOverview(owner,tripId).households().getFirst().netRoundedMinor()).isZero();
    collaboration.leaveTrip(member,tripId);
    assertThat(members.findByTripIdAndUserId(tripId,member)).isEmpty();
    assertThat(ledger.getLedgerOverview(owner,tripId).households().getFirst().netRoundedMinor()).isZero();
  }

  @Test void pendingPaymentStillBlocksLeavingEvenWhenRoundedBalanceIsZero() {
    ledger.createSettlement(member,tripId,new CreateSettlementRequest(UUID.randomUUID(),other,payer,1L,null));
    assertThat(ledger.getLedgerOverview(owner,tripId).households().stream().allMatch(h->h.netRoundedMinor()==0)).isTrue();
    assertCode("MEMBER_HAS_UNSETTLED_BALANCE",()->collaboration.leaveTrip(member,tripId));
    assertThat(members.findByTripIdAndUserId(tripId,member)).isPresent();
  }

  private UpsertExpenseRequest editableExpense(SplitMethod method,UUID requestId,Long version,long amount,boolean includeOther,String note) {
    var shares=includeOther ? List.of(new ShareInputDto(payer,BigDecimal.ONE,amount/2),new ShareInputDto(other,BigDecimal.ONE,amount-amount/2))
        : List.of(new ShareInputDto(payer,BigDecimal.ONE,amount));
    var items=method==SplitMethod.ITEMIZED ? List.of(new ItemInputDto(SplitCalculator.ItemKind.ITEM,"Meal",amount,shares)) : null;
    return new UpsertExpenseRequest(requestId,version,"Breakfast",ExpenseCategory.FOOD,amount,null,ExpenseVisibility.GROUP,payer,method,shares,items,note);
  }

  private UpsertExpenseRequest expense(UUID requestId,long amount,ExpenseVisibility visibility,Long version) {
    List<ShareInputDto> shares=visibility==ExpenseVisibility.GROUP ? List.of(new ShareInputDto(payer,BigDecimal.ONE,null),new ShareInputDto(other,BigDecimal.ONE,null))
        : List.of(new ShareInputDto(payer,BigDecimal.ONE,null));
    return new UpsertExpenseRequest(requestId,version,"Breakfast",ExpenseCategory.FOOD,amount,null,visibility,payer,SplitMethod.SHARES,shares,null,null);
  }
  private static void assertCode(String code, org.assertj.core.api.ThrowableAssert.ThrowingCallable action) {
    assertThatThrownBy(action).isInstanceOf(TripServiceException.class).satisfies(e->assertThat(((TripServiceException)e).code()).isEqualTo(code));
  }
}
