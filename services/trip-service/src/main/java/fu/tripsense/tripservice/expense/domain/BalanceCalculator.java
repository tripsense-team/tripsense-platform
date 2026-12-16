package fu.tripsense.tripservice.expense.domain;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Pure domain balance calculator for individual participants and grouped households.
 *
 * <p>Accounting identity:
 * {@code netExact = (paid + sentConfirmed) - (owed + receivedConfirmed)}, with {@code Σ netExact == 0}.
 */
public final class BalanceCalculator {

  private BalanceCalculator() {}

  public enum SettlementState {
    PENDING_CONFIRMATION,
    CONFIRMED,
    REJECTED,
    CANCELLED
  }

  public record ParticipantNode(UUID id, int sortOrder, UUID settleViaParticipantId) {
    public UUID representativeId() {
      return settleViaParticipantId != null ? settleViaParticipantId : id;
    }
  }

  public record ExpenseEntry(
      UUID expenseId, UUID payerParticipantId, long amountMinor, Map<UUID, Long> sharesByParticipant) {}

  public record SettlementEntry(
      UUID settlementId,
      UUID fromParticipantId,
      UUID toParticipantId,
      long amountMinor,
      SettlementState state) {}

  public record IndividualBalance(
      UUID participantId,
      UUID representativeParticipantId,
      long paidMinor,
      long owedMinor,
      long sentConfirmedMinor,
      long receivedConfirmedMinor,
      long netExactMinor) {}

  public record HouseholdBalance(
      UUID representativeParticipantId,
      int sortOrder,
      List<UUID> memberParticipantIds,
      long paidMinor,
      long owedMinor,
      long sentConfirmedMinor,
      long receivedConfirmedMinor,
      long pendingNetMinor,
      long netExactMinor,
      long netRoundedMinor,
      long roundingDeltaMinor,
      long effectivePlanRoundedMinor) {}

  public record LedgerBalances(
      long totalGroupSpentMinor,
      Map<UUID, IndividualBalance> individuals,
      List<HouseholdBalance> households) {}

  public static LedgerBalances calculate(
      List<ParticipantNode> participants,
      List<ExpenseEntry> groupExpenses,
      List<SettlementEntry> settlements,
      long transferRoundingMinor) {
    if (participants == null || participants.isEmpty()) {
      return new LedgerBalances(0L, Map.of(), List.of());
    }

    List<ParticipantNode> ordered = new ArrayList<>(participants);
    ordered.sort(
        Comparator.comparingInt(ParticipantNode::sortOrder)
            .thenComparing(p -> p.id().toString()));

    Map<UUID, ParticipantNode> nodeById = new LinkedHashMap<>(ordered.size());
    for (ParticipantNode p : ordered) {
      nodeById.put(p.id(), p);
    }

    // Validate 1-level household hierarchy
    for (ParticipantNode p : ordered) {
      if (p.settleViaParticipantId() != null) {
        ParticipantNode rep = nodeById.get(p.settleViaParticipantId());
        if (rep == null || rep.settleViaParticipantId() != null || rep.id().equals(p.id())) {
          throw ExpenseDomainException.invalidInput(
              "Invalid settleVia target for participant " + p.id());
        }
      }
    }

    Map<UUID, Long> paid = new LinkedHashMap<>();
    Map<UUID, Long> owed = new LinkedHashMap<>();
    Map<UUID, Long> sentConfirmed = new LinkedHashMap<>();
    Map<UUID, Long> receivedConfirmed = new LinkedHashMap<>();
    Map<UUID, Long> sentPending = new LinkedHashMap<>();
    Map<UUID, Long> receivedPending = new LinkedHashMap<>();

    long totalGroupSpent = 0L;
    if (groupExpenses != null) {
      for (ExpenseEntry expense : groupExpenses) {
        totalGroupSpent = Math.addExact(totalGroupSpent, expense.amountMinor());
        paid.merge(expense.payerParticipantId(), expense.amountMinor(), Math::addExact);
        long shareSum = 0L;
        for (var share : expense.sharesByParticipant().entrySet()) {
          owed.merge(share.getKey(), share.getValue(), Math::addExact);
          shareSum = Math.addExact(shareSum, share.getValue());
        }
        if (shareSum != expense.amountMinor()) {
          throw new IllegalStateException(
              "Corrupt expense shares sum for expense " + expense.expenseId());
        }
      }
    }

    if (settlements != null) {
      for (SettlementEntry s : settlements) {
        if (s.state() == SettlementState.CONFIRMED) {
          sentConfirmed.merge(s.fromParticipantId(), s.amountMinor(), Math::addExact);
          receivedConfirmed.merge(s.toParticipantId(), s.amountMinor(), Math::addExact);
        } else if (s.state() == SettlementState.PENDING_CONFIRMATION) {
          sentPending.merge(s.fromParticipantId(), s.amountMinor(), Math::addExact);
          receivedPending.merge(s.toParticipantId(), s.amountMinor(), Math::addExact);
        }
      }
    }

    Map<UUID, IndividualBalance> individuals = new LinkedHashMap<>(ordered.size());
    Map<UUID, List<UUID>> householdMembers = new LinkedHashMap<>();

    for (ParticipantNode p : ordered) {
      UUID repId = p.representativeId();
      householdMembers.computeIfAbsent(repId, ignored -> new ArrayList<>()).add(p.id());

      long pPaid = paid.getOrDefault(p.id(), 0L);
      long pOwed = owed.getOrDefault(p.id(), 0L);
      long pSent = sentConfirmed.getOrDefault(p.id(), 0L);
      long pRecv = receivedConfirmed.getOrDefault(p.id(), 0L);
      long pNet =
          Math.subtractExact(Math.addExact(pPaid, pSent), Math.addExact(pOwed, pRecv));

      individuals.put(
          p.id(), new IndividualBalance(p.id(), repId, pPaid, pOwed, pSent, pRecv, pNet));
    }

    List<LargestRemainderAllocator.ExactBalanceEntry> confirmedExactInputs = new ArrayList<>();
    List<LargestRemainderAllocator.ExactBalanceEntry> effectiveExactInputs = new ArrayList<>();

    record RawHousehold(
        UUID repId,
        int sortOrder,
        List<UUID> members,
        long paidMinor,
        long owedMinor,
        long sentConfirmedMinor,
        long receivedConfirmedMinor,
        long pendingNetMinor,
        long netExactMinor) {}

    List<RawHousehold> rawHouseholds = new ArrayList<>(householdMembers.size());
    for (var entry : householdMembers.entrySet()) {
      UUID repId = entry.getKey();
      ParticipantNode repNode = nodeById.get(repId);
      List<UUID> members = List.copyOf(entry.getValue());

      long hPaid = 0L;
      long hOwed = 0L;
      long hSent = 0L;
      long hRecv = 0L;
      long hPending = 0L;

      for (UUID memberId : members) {
        IndividualBalance ind = individuals.get(memberId);
        hPaid = Math.addExact(hPaid, ind.paidMinor());
        hOwed = Math.addExact(hOwed, ind.owedMinor());
        hSent = Math.addExact(hSent, ind.sentConfirmedMinor());
        hRecv = Math.addExact(hRecv, ind.receivedConfirmedMinor());
        long memberPending =
            Math.subtractExact(
                sentPending.getOrDefault(memberId, 0L),
                receivedPending.getOrDefault(memberId, 0L));
        hPending = Math.addExact(hPending, memberPending);
      }

      long hNetExact =
          Math.subtractExact(Math.addExact(hPaid, hSent), Math.addExact(hOwed, hRecv));
      long hEffectiveExact = Math.addExact(hNetExact, hPending);

      rawHouseholds.add(
          new RawHousehold(
              repId, repNode.sortOrder(), members, hPaid, hOwed, hSent, hRecv, hPending, hNetExact));
      confirmedExactInputs.add(
          new LargestRemainderAllocator.ExactBalanceEntry(repId, repNode.sortOrder(), hNetExact));
      effectiveExactInputs.add(
          new LargestRemainderAllocator.ExactBalanceEntry(
              repId, repNode.sortOrder(), hEffectiveExact));
    }

    rawHouseholds.sort(
        Comparator.comparingInt(RawHousehold::sortOrder)
            .thenComparing(h -> h.repId().toString()));

    Map<UUID, LargestRemainderAllocator.RoundedBalanceEntry> roundedConfirmed =
        LargestRemainderAllocator.roundZeroSumBalances(
            confirmedExactInputs, transferRoundingMinor);
    Map<UUID, LargestRemainderAllocator.RoundedBalanceEntry> roundedEffective =
        LargestRemainderAllocator.roundZeroSumBalances(
            effectiveExactInputs, transferRoundingMinor);

    List<HouseholdBalance> households = new ArrayList<>(rawHouseholds.size());
    for (RawHousehold raw : rawHouseholds) {
      var rc = roundedConfirmed.get(raw.repId());
      var re = roundedEffective.get(raw.repId());
      households.add(
          new HouseholdBalance(
              raw.repId(),
              raw.sortOrder(),
              raw.members(),
              raw.paidMinor(),
              raw.owedMinor(),
              raw.sentConfirmedMinor(),
              raw.receivedConfirmedMinor(),
              raw.pendingNetMinor(),
              raw.netExactMinor(),
              rc.netRoundedMinor(),
              rc.roundingDeltaMinor(),
              re.netRoundedMinor()));
    }

    return new LedgerBalances(totalGroupSpent, individuals, households);
  }
}
