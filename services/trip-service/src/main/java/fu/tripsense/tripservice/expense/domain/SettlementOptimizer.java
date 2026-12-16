package fu.tripsense.tripservice.expense.domain;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.Deque;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Minimum-transaction settlement optimizer.
 *
 * <ol>
 *   <li>Extracts exact opposite pairs {@code (+X, -X)} in {@code O(n log n)} (proven optimal).
 *   <li>For remaining non-zero households {@code m <= 16}, solves maximum disjoint zero-sum subsets
 *       via exact bitmask DP {@code O(2^m * m)}, yielding the exact global minimum {@code n - k}
 *       transfers.
 *   <li>Falls back to deterministic greedy matching when {@code m > 16} (always {@code <= n - 1}).
 * </ol>
 */
public final class SettlementOptimizer {

  public static final int EXACT_DP_MAX_NODES = 16;

  private SettlementOptimizer() {}

  public enum Algorithm {
    EXACT_DP,
    GREEDY
  }

  public record NodeBalance(UUID participantId, int sortOrder, long netMinor) {}

  public record SuggestedTransfer(
      UUID fromParticipantId, UUID toParticipantId, long amountMinor) {}

  public record SettlementPlan(Algorithm algorithm, List<SuggestedTransfer> transfers) {}

  private static final Comparator<NodeBalance> CANONICAL_NODE_ORDER =
      Comparator.comparingInt(NodeBalance::sortOrder)
          .thenComparing(n -> n.participantId().toString());

  public static SettlementPlan optimize(List<NodeBalance> balances) {
    if (balances == null || balances.isEmpty()) {
      return new SettlementPlan(Algorithm.EXACT_DP, List.of());
    }

    long sum = 0L;
    List<NodeBalance> nonZero = new ArrayList<>();
    for (NodeBalance node : balances) {
      sum = Math.addExact(sum, node.netMinor());
      if (node.netMinor() != 0L) {
        nonZero.add(node);
      }
    }
    if (sum != 0L) {
      throw new IllegalStateException("SettlementOptimizer requires zero-sum balances, got " + sum);
    }
    if (nonZero.isEmpty()) {
      return new SettlementPlan(Algorithm.EXACT_DP, List.of());
    }

    nonZero.sort(CANONICAL_NODE_ORDER);
    Map<UUID, Integer> sortOrderMap = new LinkedHashMap<>(nonZero.size());
    for (NodeBalance node : nonZero) {
      sortOrderMap.put(node.participantId(), node.sortOrder());
    }

    // Step 1: Extract exact opposite pairs (+X, -X) deterministically
    List<SuggestedTransfer> transfers = new ArrayList<>();
    Map<Long, Deque<NodeBalance>> unmatchedByAmount = new LinkedHashMap<>();

    for (NodeBalance node : nonZero) {
      long opposite = Math.negateExact(node.netMinor());
      Deque<NodeBalance> oppositeQueue = unmatchedByAmount.get(opposite);
      if (oppositeQueue != null && !oppositeQueue.isEmpty()) {
        NodeBalance partner = oppositeQueue.pollFirst();
        if (node.netMinor() < 0L) {
          transfers.add(
              new SuggestedTransfer(
                  node.participantId(), partner.participantId(), partner.netMinor()));
        } else {
          transfers.add(
              new SuggestedTransfer(
                  partner.participantId(), node.participantId(), node.netMinor()));
        }
      } else {
        unmatchedByAmount.computeIfAbsent(node.netMinor(), ignored -> new ArrayDeque<>()).addLast(node);
      }
    }

    List<NodeBalance> remaining = new ArrayList<>();
    for (Deque<NodeBalance> queue : unmatchedByAmount.values()) {
      remaining.addAll(queue);
    }
    remaining.sort(CANONICAL_NODE_ORDER);

    Algorithm algorithm = Algorithm.EXACT_DP;
    int m = remaining.size();
    if (m > 0) {
      if (m <= EXACT_DP_MAX_NODES) {
        List<List<NodeBalance>> zeroSumSubsets = partitionMaximumZeroSumSubsets(remaining);
        for (List<NodeBalance> subset : zeroSumSubsets) {
          transfers.addAll(greedyMatchZeroSumSubset(subset));
        }
      } else {
        algorithm = Algorithm.GREEDY;
        transfers.addAll(greedyMatchZeroSumSubset(remaining));
      }
    }

    transfers.sort(
        (a, b) -> {
          int amtCmp = Long.compare(b.amountMinor(), a.amountMinor());
          if (amtCmp != 0) {
            return amtCmp;
          }
          int fromCmp =
              Integer.compare(
                  sortOrderMap.getOrDefault(a.fromParticipantId(), 0),
                  sortOrderMap.getOrDefault(b.fromParticipantId(), 0));
          if (fromCmp != 0) {
            return fromCmp;
          }
          return Integer.compare(
              sortOrderMap.getOrDefault(a.toParticipantId(), 0),
              sortOrderMap.getOrDefault(b.toParticipantId(), 0));
        });

    return new SettlementPlan(algorithm, List.copyOf(transfers));
  }

  private static List<List<NodeBalance>> partitionMaximumZeroSumSubsets(List<NodeBalance> nodes) {
    int m = nodes.size();
    int totalMasks = 1 << m;
    int fullMask = totalMasks - 1;

    long[] sum = new long[totalMasks];
    for (int mask = 1; mask <= fullMask; mask++) {
      int lsb = mask & -mask;
      int idx = Integer.numberOfTrailingZeros(lsb);
      sum[mask] = Math.addExact(sum[mask ^ lsb], nodes.get(idx).netMinor());
    }

    int[] dp = new int[totalMasks];
    int[] choice = new int[totalMasks];
    Arrays.fill(dp, -1);
    Arrays.fill(choice, -1);
    dp[0] = 0;

    for (int mask = 1; mask <= fullMask; mask++) {
      int best = -1;
      int bestIdx = -1;
      int bits = mask;
      while (bits != 0) {
        int lsb = bits & -bits;
        int idx = Integer.numberOfTrailingZeros(lsb);
        int prev = dp[mask ^ lsb];
        if (prev > best) {
          best = prev;
          bestIdx = idx;
        }
        bits ^= lsb;
      }
      dp[mask] = best + (sum[mask] == 0L ? 1 : 0);
      choice[mask] = bestIdx;
    }

    List<List<NodeBalance>> subsets = new ArrayList<>(dp[fullMask]);
    int cur = fullMask;
    while (cur != 0) {
      List<NodeBalance> group = new ArrayList<>();
      do {
        int idx = choice[cur];
        group.add(nodes.get(idx));
        cur ^= (1 << idx);
      } while (cur != 0 && sum[cur] != 0L);
      group.sort(CANONICAL_NODE_ORDER);
      subsets.add(group);
    }
    return subsets;
  }

  private static List<SuggestedTransfer> greedyMatchZeroSumSubset(List<NodeBalance> subset) {
    final class MutableNode {
      final UUID id;
      final int sortOrder;
      long amount;

      MutableNode(UUID id, int sortOrder, long amount) {
        this.id = id;
        this.sortOrder = sortOrder;
        this.amount = amount;
      }
    }

    List<MutableNode> creditors = new ArrayList<>();
    List<MutableNode> debtors = new ArrayList<>();

    for (NodeBalance node : subset) {
      if (node.netMinor() > 0L) {
        creditors.add(new MutableNode(node.participantId(), node.sortOrder(), node.netMinor()));
      } else if (node.netMinor() < 0L) {
        debtors.add(
            new MutableNode(
                node.participantId(), node.sortOrder(), Math.negateExact(node.netMinor())));
      }
    }

    Comparator<MutableNode> pickOrder =
        (a, b) -> {
          int cmp = Long.compare(b.amount, a.amount);
          if (cmp != 0) {
            return cmp;
          }
          int sortCmp = Integer.compare(a.sortOrder, b.sortOrder);
          return sortCmp != 0 ? sortCmp : a.id.toString().compareTo(b.id.toString());
        };

    List<SuggestedTransfer> result = new ArrayList<>();
    while (!creditors.isEmpty() && !debtors.isEmpty()) {
      creditors.sort(pickOrder);
      debtors.sort(pickOrder);

      MutableNode creditor = creditors.get(0);
      MutableNode debtor = debtors.get(0);
      long payment = Math.min(creditor.amount, debtor.amount);

      result.add(new SuggestedTransfer(debtor.id, creditor.id, payment));
      creditor.amount -= payment;
      debtor.amount -= payment;

      if (creditor.amount == 0L) {
        creditors.remove(0);
      }
      if (debtor.amount == 0L) {
        debtors.remove(0);
      }
    }
    return result;
  }
}
