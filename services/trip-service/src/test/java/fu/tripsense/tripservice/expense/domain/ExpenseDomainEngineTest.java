package fu.tripsense.tripservice.expense.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.UUID;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class ExpenseDomainEngineTest {

  private static final UUID AN = UUID.fromString("00000000-0000-0000-0000-000000000001");
  private static final UUID BINH = UUID.fromString("00000000-0000-0000-0000-000000000002");
  private static final UUID CHI = UUID.fromString("00000000-0000-0000-0000-000000000003");
  private static final UUID BA_NAM = UUID.fromString("00000000-0000-0000-0000-000000000004");
  private static final UUID BE_TI = UUID.fromString("00000000-0000-0000-0000-000000000005");

  @Test
  @DisplayName("Golden Test §1.6: matches exact individual balances, household grouping, and 2 optimal transfers")
  void goldenTestSection1_6() {
    Map<UUID, SplitCalculator.ParticipantSpec> specs = new LinkedHashMap<>();
    specs.put(AN, new SplitCalculator.ParticipantSpec(AN, 1, BigDecimal.ONE));
    specs.put(BINH, new SplitCalculator.ParticipantSpec(BINH, 2, BigDecimal.ONE));
    specs.put(CHI, new SplitCalculator.ParticipantSpec(CHI, 3, BigDecimal.ONE));
    specs.put(BA_NAM, new SplitCalculator.ParticipantSpec(BA_NAM, 4, new BigDecimal("0.5")));
    specs.put(BE_TI, new SplitCalculator.ParticipantSpec(BE_TI, 5, new BigDecimal("0.5")));

    List<SplitCalculator.ShareInput> allDefaultWeights =
        List.of(
            new SplitCalculator.ShareInput(AN, null, null),
            new SplitCalculator.ShareInput(BINH, null, null),
            new SplitCalculator.ShareInput(CHI, null, null),
            new SplitCalculator.ShareInput(BA_NAM, null, null),
            new SplitCalculator.ShareInput(BE_TI, null, null));

    // 1. Hotel 3,000,000 paid by An, SHARES all
    var exp1 =
        SplitCalculator.calculate(
            new SplitCalculator.SplitRequest(
                UUID.nameUUIDFromBytes("exp1".getBytes()),
                "Khách sạn",
                3_000_000L,
                SplitCalculator.SplitMethod.SHARES,
                allDefaultWeights,
                List.of(),
                specs));

    // 2. Seafood 1,700,000 paid by Binh: Lau 1,400,000 (all) + Bia 300,000 (An, Binh)
    var exp2 =
        SplitCalculator.calculate(
            new SplitCalculator.SplitRequest(
                UUID.nameUUIDFromBytes("exp2".getBytes()),
                "Hải sản",
                1_700_000L,
                SplitCalculator.SplitMethod.ITEMIZED,
                List.of(),
                List.of(
                    new SplitCalculator.ItemInput(
                        SplitCalculator.ItemKind.ITEM, "Lẩu", 1_400_000L, allDefaultWeights),
                    new SplitCalculator.ItemInput(
                        SplitCalculator.ItemKind.ITEM,
                        "Bia",
                        300_000L,
                        List.of(
                            new SplitCalculator.ShareInput(AN, BigDecimal.ONE, null),
                            new SplitCalculator.ShareInput(BINH, BigDecimal.ONE, null)))),
                specs));

    // 3. Medicine for Ba Nam 600,000 paid by Chi
    var exp3 =
        SplitCalculator.calculate(
            new SplitCalculator.SplitRequest(
                UUID.nameUUIDFromBytes("exp3".getBytes()),
                "Thuốc cho bà",
                600_000L,
                SplitCalculator.SplitMethod.SHARES,
                List.of(new SplitCalculator.ShareInput(BA_NAM, BigDecimal.ONE, null)),
                List.of(),
                specs));

    // 4. Grab 400,000 paid by Chi, SHARES all
    var exp4 =
        SplitCalculator.calculate(
            new SplitCalculator.SplitRequest(
                UUID.nameUUIDFromBytes("exp4".getBytes()),
                "Grab",
                400_000L,
                SplitCalculator.SplitMethod.SHARES,
                allDefaultWeights,
                List.of(),
                specs));

    // Note: Expense #5 (Personal 500,000 by Binh) is excluded from group ledger calculation

    List<BalanceCalculator.ExpenseEntry> groupExpenses =
        List.of(
            toEntry("e1", AN, 3_000_000L, exp1),
            toEntry("e2", BINH, 1_700_000L, exp2),
            toEntry("e3", CHI, 600_000L, exp3),
            toEntry("e4", CHI, 400_000L, exp4));

    List<BalanceCalculator.ParticipantNode> withHouseholds =
        List.of(
            new BalanceCalculator.ParticipantNode(AN, 1, null),
            new BalanceCalculator.ParticipantNode(BINH, 2, null),
            new BalanceCalculator.ParticipantNode(CHI, 3, null),
            new BalanceCalculator.ParticipantNode(BA_NAM, 4, CHI),
            new BalanceCalculator.ParticipantNode(BE_TI, 5, AN));

    var ledger = BalanceCalculator.calculate(withHouseholds, groupExpenses, List.of(), 1_000L);

    assertThat(ledger.totalGroupSpentMinor()).isEqualTo(5_700_000L);
    assertThat(ledger.individuals().get(AN).netExactMinor()).isEqualTo(1_650_000L);
    assertThat(ledger.individuals().get(BINH).netExactMinor()).isEqualTo(350_000L);
    assertThat(ledger.individuals().get(CHI).netExactMinor()).isEqualTo(-200_000L);
    assertThat(ledger.individuals().get(BA_NAM).netExactMinor()).isEqualTo(-1_200_000L);
    assertThat(ledger.individuals().get(BE_TI).netExactMinor()).isEqualTo(-600_000L);

    assertThat(ledger.households()).hasSize(3);
    var planInputs =
        ledger.households().stream()
            .map(
                h ->
                    new SettlementOptimizer.NodeBalance(
                        h.representativeParticipantId(),
                        h.sortOrder(),
                        h.effectivePlanRoundedMinor()))
            .toList();

    var plan = SettlementOptimizer.optimize(planInputs);
    assertThat(plan.algorithm()).isEqualTo(SettlementOptimizer.Algorithm.EXACT_DP);
    assertThat(plan.transfers())
        .containsExactly(
            new SettlementOptimizer.SuggestedTransfer(CHI, AN, 1_050_000L),
            new SettlementOptimizer.SuggestedTransfer(CHI, BINH, 350_000L));

    // Without household grouping -> 4 transfers
    List<BalanceCalculator.ParticipantNode> ungrouped =
        List.of(
            new BalanceCalculator.ParticipantNode(AN, 1, null),
            new BalanceCalculator.ParticipantNode(BINH, 2, null),
            new BalanceCalculator.ParticipantNode(CHI, 3, null),
            new BalanceCalculator.ParticipantNode(BA_NAM, 4, null),
            new BalanceCalculator.ParticipantNode(BE_TI, 5, null));
    var ungroupedLedger = BalanceCalculator.calculate(ungrouped, groupExpenses, List.of(), 1_000L);
    var ungroupedPlan =
        SettlementOptimizer.optimize(
            ungroupedLedger.households().stream()
                .map(
                    h ->
                        new SettlementOptimizer.NodeBalance(
                            h.representativeParticipantId(),
                            h.sortOrder(),
                            h.effectivePlanRoundedMinor()))
                .toList());
    assertThat(ungroupedPlan.transfers()).hasSize(4);
  }

  @Test
  @DisplayName("SettlementOptimizer beats naive greedy on counterexample [+9, +8, -6, -5, -4, -2] (4 vs 5 transfers)")
  void beatsNaiveGreedyOnCounterexample() {
    List<SettlementOptimizer.NodeBalance> nodes =
        List.of(
            new SettlementOptimizer.NodeBalance(uuid(1), 1, 9_000L),
            new SettlementOptimizer.NodeBalance(uuid(2), 2, 8_000L),
            new SettlementOptimizer.NodeBalance(uuid(3), 3, -6_000L),
            new SettlementOptimizer.NodeBalance(uuid(4), 4, -5_000L),
            new SettlementOptimizer.NodeBalance(uuid(5), 5, -4_000L),
            new SettlementOptimizer.NodeBalance(uuid(6), 6, -2_000L));

    var plan = SettlementOptimizer.optimize(nodes);
    assertThat(plan.algorithm()).isEqualTo(SettlementOptimizer.Algorithm.EXACT_DP);
    assertThat(plan.transfers()).hasSize(4);
    assertTransfersSettleExact(nodes, plan.transfers());
  }

  @Test
  @DisplayName("Validation errors: EXACT and ITEMIZED mismatches return exact differenceMinor; discount > items rejected")
  void validationAndMismatchErrors() {
    Map<UUID, SplitCalculator.ParticipantSpec> specs =
        Map.of(
            AN, new SplitCalculator.ParticipantSpec(AN, 1, BigDecimal.ONE),
            BINH, new SplitCalculator.ParticipantSpec(BINH, 2, BigDecimal.ONE));

    assertThatThrownBy(
            () ->
                SplitCalculator.calculate(
                    new SplitCalculator.SplitRequest(
                        UUID.randomUUID(),
                        "Exact mismatch",
                        200_000L,
                        SplitCalculator.SplitMethod.EXACT,
                        List.of(
                            new SplitCalculator.ShareInput(AN, null, 100_000L),
                            new SplitCalculator.ShareInput(BINH, null, 50_000L)),
                        List.of(),
                        specs)))
        .isInstanceOfSatisfying(
            ExpenseDomainException.class,
            ex -> {
              assertThat(ex.code()).isEqualTo(ExpenseDomainException.CODE_SPLIT_MISMATCH);
              assertThat(ex.differenceMinor()).isEqualTo(50_000L);
            });

    assertThatThrownBy(
            () ->
                SplitCalculator.calculate(
                    new SplitCalculator.SplitRequest(
                        UUID.randomUUID(),
                        "Discount exceeds items",
                        50_000L,
                        SplitCalculator.SplitMethod.ITEMIZED,
                        List.of(),
                        List.of(
                            new SplitCalculator.ItemInput(
                                SplitCalculator.ItemKind.ITEM,
                                "Food",
                                100_000L,
                                List.of(new SplitCalculator.ShareInput(AN, BigDecimal.ONE, null))),
                            new SplitCalculator.ItemInput(
                                SplitCalculator.ItemKind.DISCOUNT, "Voucher", 150_000L, List.of()),
                            new SplitCalculator.ItemInput(
                                SplitCalculator.ItemKind.FEE, "Fee", 100_000L, List.of())),
                        specs)))
        .isInstanceOfSatisfying(
            ExpenseDomainException.class,
            ex -> assertThat(ex.code()).isEqualTo(ExpenseDomainException.CODE_INVALID_INPUT));
  }

  @Test
  @DisplayName("CurrencyRoundingPolicy assigns 1000 minor for VND and 1 minor for USD/EUR/JPY")
  void currencyRoundingPolicyDefaults() {
    assertThat(CurrencyRoundingPolicy.defaultTransferRoundingMinor("VND")).isEqualTo(1_000L);
    assertThat(CurrencyRoundingPolicy.currencyScale("VND")).isEqualTo(0);
    assertThat(CurrencyRoundingPolicy.defaultTransferRoundingMinor("USD")).isEqualTo(1L);
    assertThat(CurrencyRoundingPolicy.currencyScale("USD")).isEqualTo(2);
    assertThat(CurrencyRoundingPolicy.defaultTransferRoundingMinor("EUR")).isEqualTo(1L);
    assertThat(CurrencyRoundingPolicy.defaultTransferRoundingMinor("JPY")).isEqualTo(1L);
    assertThat(CurrencyRoundingPolicy.currencyScale("JPY")).isEqualTo(0);
  }

  @Test
  @DisplayName("Property Test (10,000 random expenses): Σ share == amount, non-negative shares, exact explanation sum")
  void propertyTestTenThousandRandomSplits() {
    Random rng = new Random(20261213L);
    List<UUID> pool = new ArrayList<>();
    Map<UUID, SplitCalculator.ParticipantSpec> specs = new LinkedHashMap<>();
    for (int i = 1; i <= 10; i++) {
      UUID id = uuid(i);
      pool.add(id);
      BigDecimal defW =
          new BigDecimal(1 + rng.nextInt(4))
              .divide(BigDecimal.valueOf(2)); // 0.5, 1.0, 1.5, 2.0
      specs.put(id, new SplitCalculator.ParticipantSpec(id, i, defW));
    }

    for (int iter = 0; iter < 10_000; iter++) {
      UUID seed = new UUID(rng.nextLong(), rng.nextLong());
      int mode = iter % 3;
      SplitCalculator.SplitResult res;
      long expectedTotal;

      if (mode == 0) {
        // SHARES (including tricky small amounts like 1..7 minor units)
        expectedTotal = (iter % 10 == 0) ? (1 + rng.nextInt(7)) : (1 + rng.nextInt(5_000_000));
        int count = 1 + rng.nextInt(pool.size());
        List<SplitCalculator.ShareInput> shares = new ArrayList<>(count);
        for (int i = 0; i < count; i++) {
          BigDecimal w =
              rng.nextBoolean()
                  ? null
                  : BigDecimal.valueOf(1 + rng.nextInt(20_000), 3);
          shares.add(new SplitCalculator.ShareInput(pool.get(i), w, null));
        }
        res =
            SplitCalculator.calculate(
                new SplitCalculator.SplitRequest(
                    seed,
                    "Random shares",
                    expectedTotal,
                    SplitCalculator.SplitMethod.SHARES,
                    shares,
                    List.of(),
                    specs));
      } else if (mode == 1) {
        // EXACT
        int count = 1 + rng.nextInt(pool.size());
        List<SplitCalculator.ShareInput> shares = new ArrayList<>(count);
        long sum = 0L;
        for (int i = 0; i < count; i++) {
          long part = (i == 0) ? (1 + rng.nextInt(500_000)) : rng.nextInt(500_000);
          sum += part;
          shares.add(new SplitCalculator.ShareInput(pool.get(i), null, part));
        }
        expectedTotal = sum;
        res =
            SplitCalculator.calculate(
                new SplitCalculator.SplitRequest(
                    seed,
                    "Random exact",
                    expectedTotal,
                    SplitCalculator.SplitMethod.EXACT,
                    shares,
                    List.of(),
                    specs));
      } else {
        // ITEMIZED with random FEE and DISCOUNT (both positive & negative netAdjustment)
        int itemCount = 1 + rng.nextInt(5);
        List<SplitCalculator.ItemInput> items = new ArrayList<>();
        long itemSum = 0L;
        for (int l = 0; l < itemCount; l++) {
          long lineAmt = 10 + rng.nextInt(400_000);
          itemSum += lineAmt;
          int pCount = 1 + rng.nextInt(6);
          List<SplitCalculator.ShareInput> lineShares = new ArrayList<>(pCount);
          for (int p = 0; p < pCount; p++) {
            lineShares.add(new SplitCalculator.ShareInput(pool.get(p), null, null));
          }
          items.add(
              new SplitCalculator.ItemInput(
                  SplitCalculator.ItemKind.ITEM, "Item " + l, lineAmt, lineShares));
        }
        long fee = rng.nextBoolean() ? rng.nextInt(100_000) : 0L;
        long maxDiscount = Math.max(0L, itemSum - 1L);
        long discount =
            (maxDiscount > 0 && rng.nextBoolean()) ? rng.nextLong(maxDiscount + 1) : 0L;
        if (fee > 0) {
          items.add(
              new SplitCalculator.ItemInput(
                  SplitCalculator.ItemKind.FEE, "VAT", fee, List.of()));
        }
        if (discount > 0) {
          items.add(
              new SplitCalculator.ItemInput(
                  SplitCalculator.ItemKind.DISCOUNT, "Voucher", discount, List.of()));
        }
        expectedTotal = itemSum + fee - discount;
        res =
            SplitCalculator.calculate(
                new SplitCalculator.SplitRequest(
                    seed,
                    "Random itemized",
                    expectedTotal,
                    SplitCalculator.SplitMethod.ITEMIZED,
                    List.of(),
                    items,
                    specs));
      }

      long actualSum = 0L;
      for (var s : res.shares()) {
        assertThat(s.shareMinor()).isGreaterThanOrEqualTo(0L);
        actualSum += s.shareMinor();
        long expLineSum =
            s.explanation().stream().mapToLong(SplitCalculator.ExplanationLine::amountMinor).sum();
        assertThat(expLineSum).isEqualTo(s.shareMinor());
      }
      assertThat(actualSum).isEqualTo(expectedTotal);
    }
  }

  @Test
  @DisplayName("Property Test: rounded VND settlements converge in 1 pass with 0 loops & match brute-force optimal for n <= 7")
  void propertyTestRoundedConvergenceAndBruteForceOptimality() {
    Random rng = new Random(99887766L);

    // 1. Verify exact optimality against brute-force set-partition solver for 300 random zero-sum vectors (n <= 7)
    for (int trial = 0; trial < 300; trial++) {
      int n = 2 + rng.nextInt(6); // 2..7
      long[] vals = new long[n];
      long sum = 0L;
      for (int i = 0; i < n - 1; i++) {
        vals[i] = (rng.nextInt(19) - 9) * 1_000L;
        sum += vals[i];
      }
      vals[n - 1] = -sum;

      List<SettlementOptimizer.NodeBalance> nodes = new ArrayList<>(n);
      int nonZeroCount = 0;
      for (int i = 0; i < n; i++) {
        nodes.add(new SettlementOptimizer.NodeBalance(uuid(i + 1), i + 1, vals[i]));
        if (vals[i] != 0L) {
          nonZeroCount++;
        }
      }

      var plan = SettlementOptimizer.optimize(nodes);
      var planRepeat = SettlementOptimizer.optimize(nodes);
      assertThat(plan).isEqualTo(planRepeat); // 100% deterministic
      assertTransfersSettleExact(nodes, plan.transfers());

      if (nonZeroCount > 0) {
        int expectedMinTransfers = nonZeroCount - bruteForceMaxZeroSubsets(vals);
        assertThat(plan.transfers()).hasSize(expectedMinTransfers);
        assertThat(plan.transfers().size()).isLessThanOrEqualTo(nonZeroCount - 1);
      } else {
        assertThat(plan.transfers()).isEmpty();
      }
    }

    // 2. Verify 1,000 random ledgers with VND 1,000 rounding converge to 0 rounded transfers after executing plan
    for (int trial = 0; trial < 1_000; trial++) {
      int n = 3 + rng.nextInt(7);
      List<BalanceCalculator.ParticipantNode> participants = new ArrayList<>(n);
      Map<UUID, SplitCalculator.ParticipantSpec> specs = new LinkedHashMap<>();
      for (int i = 1; i <= n; i++) {
        UUID id = uuid(i);
        UUID via = (i > 3 && rng.nextBoolean()) ? uuid(1 + rng.nextInt(3)) : null;
        participants.add(new BalanceCalculator.ParticipantNode(id, i, via));
        specs.put(id, new SplitCalculator.ParticipantSpec(id, i, BigDecimal.ONE));
      }

      int expCount = 1 + rng.nextInt(8);
      List<BalanceCalculator.ExpenseEntry> expenses = new ArrayList<>(expCount);
      for (int e = 0; e < expCount; e++) {
        long amt = 1 + rng.nextInt(999_999); // deliberately unrounded exact VND amounts
        UUID payer = uuid(1 + rng.nextInt(n));
        List<SplitCalculator.ShareInput> shareInputs = new ArrayList<>();
        for (int i = 1; i <= n; i++) {
          if (rng.nextBoolean() || shareInputs.isEmpty()) {
            shareInputs.add(new SplitCalculator.ShareInput(uuid(i), BigDecimal.ONE, null));
          }
        }
        var split =
            SplitCalculator.calculate(
                new SplitCalculator.SplitRequest(
                    new UUID(trial, e),
                    "Exp " + e,
                    amt,
                    SplitCalculator.SplitMethod.SHARES,
                    shareInputs,
                    List.of(),
                    specs));
        expenses.add(toEntry("e" + e, payer, amt, split));
      }

      var ledger1 = BalanceCalculator.calculate(participants, expenses, List.of(), 1_000L);
      long exactSum =
          ledger1.households().stream()
              .mapToLong(BalanceCalculator.HouseholdBalance::netExactMinor)
              .sum();
      long roundedSum =
          ledger1.households().stream()
              .mapToLong(BalanceCalculator.HouseholdBalance::netRoundedMinor)
              .sum();
      assertThat(exactSum).isZero();
      assertThat(roundedSum).isZero();
      for (var h : ledger1.households()) {
        assertThat(Math.abs(h.roundingDeltaMinor())).isLessThan(1_000L);
      }

      var plan1 =
          SettlementOptimizer.optimize(
              ledger1.households().stream()
                  .map(
                      h ->
                          new SettlementOptimizer.NodeBalance(
                              h.representativeParticipantId(),
                              h.sortOrder(),
                              h.effectivePlanRoundedMinor()))
                  .toList());

      List<BalanceCalculator.SettlementEntry> confirmedSettlements = new ArrayList<>();
      for (var t : plan1.transfers()) {
        assertThat(t.amountMinor() % 1_000L).isZero();
        confirmedSettlements.add(
            new BalanceCalculator.SettlementEntry(
                UUID.randomUUID(),
                t.fromParticipantId(),
                t.toParticipantId(),
                t.amountMinor(),
                BalanceCalculator.SettlementState.CONFIRMED));
      }

      // Re-calculate after executing all suggested rounded settlements -> must be 100% settled (0 transfers!)
      var ledger2 =
          BalanceCalculator.calculate(participants, expenses, confirmedSettlements, 1_000L);
      for (var h : ledger2.households()) {
        assertThat(h.netRoundedMinor()).isZero();
        assertThat(Math.abs(h.netExactMinor())).isLessThan(1_000L);
      }
      var plan2 =
          SettlementOptimizer.optimize(
              ledger2.households().stream()
                  .map(
                      h ->
                          new SettlementOptimizer.NodeBalance(
                              h.representativeParticipantId(),
                              h.sortOrder(),
                              h.effectivePlanRoundedMinor()))
                  .toList());
      assertThat(plan2.transfers()).isEmpty();
    }
  }

  private static int bruteForceMaxZeroSubsets(long[] vals) {
    int nonZeroMask = 0;
    for (int i = 0; i < vals.length; i++) {
      if (vals[i] != 0L) {
        nonZeroMask |= (1 << i);
      }
    }
    return solveMaskBruteForce(nonZeroMask, vals);
  }

  private static int solveMaskBruteForce(int mask, long[] vals) {
    if (mask == 0) {
      return 0;
    }
    int anchorBit = mask & -mask;
    int best = 0;
    for (int sub = mask; sub > 0; sub = (sub - 1) & mask) {
      if ((sub & anchorBit) == 0) {
        continue;
      }
      long sum = 0L;
      for (int i = 0; i < vals.length; i++) {
        if ((sub & (1 << i)) != 0) {
          sum += vals[i];
        }
      }
      if (sum == 0L) {
        best = Math.max(best, 1 + solveMaskBruteForce(mask ^ sub, vals));
      }
    }
    return best;
  }

  private static void assertTransfersSettleExact(
      List<SettlementOptimizer.NodeBalance> nodes,
      List<SettlementOptimizer.SuggestedTransfer> transfers) {
    Map<UUID, Long> after = new LinkedHashMap<>();
    for (var n : nodes) {
      after.put(n.participantId(), n.netMinor());
    }
    for (var t : transfers) {
      assertThat(t.amountMinor()).isPositive();
      after.merge(t.fromParticipantId(), t.amountMinor(), Math::addExact);
      after.merge(t.toParticipantId(), -t.amountMinor(), Math::addExact);
    }
    for (long val : after.values()) {
      assertThat(val).isZero();
    }
  }

  private static BalanceCalculator.ExpenseEntry toEntry(
      String idSeed, UUID payer, long amount, SplitCalculator.SplitResult split) {
    Map<UUID, Long> map = new LinkedHashMap<>();
    for (var s : split.shares()) {
      map.put(s.participantId(), s.shareMinor());
    }
    return new BalanceCalculator.ExpenseEntry(
        UUID.nameUUIDFromBytes(idSeed.getBytes()), payer, amount, map);
  }

  private static UUID uuid(int index) {
    return new UUID(0L, index);
  }
}
