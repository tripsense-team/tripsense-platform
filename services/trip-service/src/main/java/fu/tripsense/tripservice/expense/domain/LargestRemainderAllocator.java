package fu.tripsense.tripservice.expense.domain;

import java.math.BigDecimal;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Deterministic Largest Remainder (Hamilton) allocator for proportional expense splits and
 * zero-sum household rounding.
 *
 * <p>Household balance rounding uses Euclidean {@link Math#floorDiv} and {@link Math#floorMod}
 * with fixed canonical tie-break so rounding is translation-equivariant under multiples of the
 * rounding unit (guaranteeing single-pass settlement convergence with zero oscillation loops).
 */
public final class LargestRemainderAllocator {

  private LargestRemainderAllocator() {}

  public record WeightedCandidate(UUID participantId, int sortOrder, BigDecimal weight) {}

  public record AllocatedShare(
      UUID participantId, long amountMinor, long roundingAdjustmentMinor) {}

  public record ExactBalanceEntry(UUID representativeId, int sortOrder, long netExactMinor) {}

  public record RoundedBalanceEntry(
      UUID representativeId, long netExactMinor, long netRoundedMinor, long roundingDeltaMinor) {}

  private static final Comparator<WeightedCandidate> CANONICAL_CANDIDATE_ORDER =
      Comparator.comparingInt(WeightedCandidate::sortOrder)
          .thenComparing(c -> c.participantId().toString());

  private static final Comparator<ExactBalanceEntry> CANONICAL_BALANCE_ORDER =
      Comparator.comparingInt(ExactBalanceEntry::sortOrder)
          .thenComparing(e -> e.representativeId().toString());

  public static long seedFromUuidAndLine(UUID id, int lineIndex) {
    long base = id == null ? 0x9E3779B97F4A7C15L : (id.getMostSignificantBits() ^ id.getLeastSignificantBits());
    long mixed = base + ((long) lineIndex * 0x517CC1B727220A95L);
    mixed = (mixed ^ (mixed >>> 30)) * 0xBF58476D1CE4E5B9L;
    mixed = (mixed ^ (mixed >>> 27)) * 0x94D049BB133111EBL;
    return mixed ^ (mixed >>> 31);
  }

  public static Map<UUID, AllocatedShare> allocateProportional(
      long totalMinor, List<WeightedCandidate> candidates, long tieBreakSeed) {
    if (totalMinor < 0) {
      throw ExpenseDomainException.invalidInput("Allocation amount must be non-negative");
    }
    if (candidates == null || candidates.isEmpty()) {
      throw ExpenseDomainException.invalidInput("At least one participant is required");
    }

    List<WeightedCandidate> sorted = new ArrayList<>(candidates);
    sorted.sort(CANONICAL_CANDIDATE_ORDER);

    int maxScale = 0;
    for (WeightedCandidate candidate : sorted) {
      if (candidate.weight() == null || candidate.weight().compareTo(BigDecimal.ZERO) <= 0) {
        throw ExpenseDomainException.invalidInput("Share weight must be greater than zero");
      }
      BigDecimal stripped = candidate.weight().stripTrailingZeros();
      maxScale = Math.max(maxScale, Math.max(0, stripped.scale()));
    }

    int n = sorted.size();
    BigInteger[] scaledWeights = new BigInteger[n];
    BigInteger totalWeight = BigInteger.ZERO;
    for (int i = 0; i < n; i++) {
      BigInteger w = sorted.get(i).weight().movePointRight(maxScale).toBigIntegerExact();
      scaledWeights[i] = w;
      totalWeight = totalWeight.add(w);
    }

    if (totalWeight.compareTo(BigInteger.ZERO) <= 0) {
      throw ExpenseDomainException.invalidInput("Total share weight must be positive");
    }

    Map<UUID, AllocatedShare> result = new LinkedHashMap<>(n);
    if (totalMinor == 0L) {
      for (WeightedCandidate candidate : sorted) {
        result.put(
            candidate.participantId(), new AllocatedShare(candidate.participantId(), 0L, 0L));
      }
      return result;
    }

    BigInteger total = BigInteger.valueOf(totalMinor);
    long[] floors = new long[n];
    BigInteger[] remainders = new BigInteger[n];
    long floorSum = 0L;

    for (int i = 0; i < n; i++) {
      BigInteger numerator = total.multiply(scaledWeights[i]);
      BigInteger[] divRem = numerator.divideAndRemainder(totalWeight);
      floors[i] = divRem[0].longValueExact();
      remainders[i] = divRem[1];
      floorSum = Math.addExact(floorSum, floors[i]);
    }

    int extraUnits = Math.toIntExact(Math.subtractExact(totalMinor, floorSum));
    int rotationOffset = Math.floorMod(tieBreakSeed, n);

    List<Integer> indices = new ArrayList<>(n);
    for (int i = 0; i < n; i++) {
      indices.add(i);
    }

    indices.sort(
        (a, b) -> {
          int remCmp = remainders[b].compareTo(remainders[a]);
          if (remCmp != 0) {
            return remCmp;
          }
          int rankA = Math.floorMod(a - rotationOffset, n);
          int rankB = Math.floorMod(b - rotationOffset, n);
          return Integer.compare(rankA, rankB);
        });

    long[] bonus = new long[n];
    for (int k = 0; k < extraUnits; k++) {
      bonus[indices.get(k)] = 1L;
    }

    for (int i = 0; i < n; i++) {
      UUID pid = sorted.get(i).participantId();
      long share = Math.addExact(floors[i], bonus[i]);
      result.put(pid, new AllocatedShare(pid, share, bonus[i]));
    }
    return result;
  }

  /**
   * Rounds a zero-sum vector of household balances to multiples of {@code unitMinor} while
   * preserving exact zero sum and minimizing per-household delta (strictly {@code < unitMinor}).
   */
  public static Map<UUID, RoundedBalanceEntry> roundZeroSumBalances(
      List<ExactBalanceEntry> entries, long unitMinor) {
    if (unitMinor < 1L) {
      throw ExpenseDomainException.invalidInput("Transfer rounding unit must be >= 1");
    }
    if (entries == null || entries.isEmpty()) {
      return Map.of();
    }

    List<ExactBalanceEntry> sorted = new ArrayList<>(entries);
    sorted.sort(CANONICAL_BALANCE_ORDER);

    long exactSum = 0L;
    for (ExactBalanceEntry entry : sorted) {
      exactSum = Math.addExact(exactSum, entry.netExactMinor());
    }
    if (exactSum != 0L) {
      throw new IllegalStateException("Expected zero-sum exact balances, got sum=" + exactSum);
    }

    Map<UUID, RoundedBalanceEntry> result = new LinkedHashMap<>(sorted.size());
    if (unitMinor == 1L) {
      for (ExactBalanceEntry entry : sorted) {
        result.put(
            entry.representativeId(),
            new RoundedBalanceEntry(
                entry.representativeId(), entry.netExactMinor(), entry.netExactMinor(), 0L));
      }
      return result;
    }

    int n = sorted.size();
    long[] base = new long[n];
    long[] rem = new long[n];
    long quotientSum = 0L;

    for (int i = 0; i < n; i++) {
      long net = sorted.get(i).netExactMinor();
      long q = Math.floorDiv(net, unitMinor);
      long r = Math.floorMod(net, unitMinor);
      base[i] = Math.multiplyExact(q, unitMinor);
      rem[i] = r;
      quotientSum = Math.addExact(quotientSum, q);
    }

    int unitsToAdd = Math.toIntExact(Math.negateExact(quotientSum));
    List<Integer> indices = new ArrayList<>(n);
    for (int i = 0; i < n; i++) {
      indices.add(i);
    }

    indices.sort(
        (a, b) -> {
          int cmp = Long.compare(rem[b], rem[a]);
          return cmp != 0 ? cmp : Integer.compare(a, b);
        });

    boolean[] addUnit = new boolean[n];
    for (int k = 0; k < unitsToAdd; k++) {
      addUnit[indices.get(k)] = true;
    }

    for (int i = 0; i < n; i++) {
      ExactBalanceEntry entry = sorted.get(i);
      long rounded = addUnit[i] ? Math.addExact(base[i], unitMinor) : base[i];
      long delta = Math.subtractExact(rounded, entry.netExactMinor());
      result.put(
          entry.representativeId(),
          new RoundedBalanceEntry(entry.representativeId(), entry.netExactMinor(), rounded, delta));
    }
    return result;
  }
}
