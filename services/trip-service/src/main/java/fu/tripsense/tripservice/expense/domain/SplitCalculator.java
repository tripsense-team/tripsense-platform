package fu.tripsense.tripservice.expense.domain;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/**
 * Deterministic split calculator supporting {@code SHARES}, {@code EXACT}, and {@code ITEMIZED}.
 */
public final class SplitCalculator {

  public static final int MAX_PARTICIPANTS_PER_EXPENSE = 50;
  public static final int MAX_ITEMS_PER_EXPENSE = 100;
  public static final BigDecimal MAX_WEIGHT = new BigDecimal("100");

  private SplitCalculator() {}

  public enum SplitMethod {
    SHARES,
    EXACT,
    ITEMIZED
  }

  public enum ItemKind {
    ITEM,
    FEE,
    DISCOUNT
  }

  public record ParticipantSpec(UUID id, int sortOrder, BigDecimal defaultWeight) {}

  public record ShareInput(UUID participantId, BigDecimal weight, Long amountMinor) {}

  public record ItemInput(
      ItemKind kind, String label, long amountMinor, List<ShareInput> shares) {}

  public record SplitRequest(
      UUID seedId,
      String title,
      long amountMinor,
      SplitMethod splitMethod,
      List<ShareInput> shares,
      List<ItemInput> items,
      Map<UUID, ParticipantSpec> participants) {}

  public record ExplanationLine(
      String label, String weight, String totalWeight, long amountMinor) {}

  public record ComputedItemShare(UUID participantId, BigDecimal weight, long itemShareMinor) {}

  public record ComputedItem(
      ItemKind kind,
      String label,
      long amountMinor,
      int sortOrder,
      List<ComputedItemShare> shares) {}

  public record ComputedParticipantShare(
      UUID participantId,
      BigDecimal weight,
      long shareMinor,
      long roundingAdjustmentMinor,
      List<ExplanationLine> explanation) {}

  public record SplitResult(
      List<ComputedParticipantShare> shares, List<ComputedItem> computedItems) {}

  public static SplitResult calculate(SplitRequest request) {
    if (request == null) {
      throw ExpenseDomainException.invalidInput("Split request is required");
    }
    if (request.amountMinor() <= 0 || request.amountMinor() > CurrencyRoundingPolicy.MAX_AMOUNT_MINOR) {
      throw ExpenseDomainException.invalidInput("Amount is out of allowed range");
    }
    if (request.splitMethod() == null) {
      throw ExpenseDomainException.invalidInput("Split method is required");
    }
    if (request.participants() == null || request.participants().isEmpty()) {
      throw ExpenseDomainException.invalidInput("Participants registry is required");
    }

    return switch (request.splitMethod()) {
      case SHARES -> calculateShares(request);
      case EXACT -> calculateExact(request);
      case ITEMIZED -> calculateItemized(request);
    };
  }

  private static SplitResult calculateShares(SplitRequest request) {
    List<ShareInput> inputs = request.shares();
    validateShareCount(inputs);

    Set<UUID> seen = new HashSet<>();
    List<LargestRemainderAllocator.WeightedCandidate> candidates = new ArrayList<>(inputs.size());
    Map<UUID, BigDecimal> effectiveWeights = new LinkedHashMap<>(inputs.size());
    BigDecimal totalWeight = BigDecimal.ZERO;

    for (ShareInput input : inputs) {
      ParticipantSpec spec = requireParticipant(input.participantId(), request.participants());
      if (!seen.add(spec.id())) {
        throw ExpenseDomainException.invalidInput("Duplicate participant in shares");
      }
      BigDecimal weight = resolveWeight(input.weight(), spec.defaultWeight());
      candidates.add(new LargestRemainderAllocator.WeightedCandidate(spec.id(), spec.sortOrder(), weight));
      effectiveWeights.put(spec.id(), weight);
      totalWeight = totalWeight.add(weight);
    }

    long seed = LargestRemainderAllocator.seedFromUuidAndLine(request.seedId(), 0);
    Map<UUID, LargestRemainderAllocator.AllocatedShare> allocated =
        LargestRemainderAllocator.allocateProportional(request.amountMinor(), candidates, seed);

    String totalWeightStr = plainDecimal(totalWeight);
    String label = safeLabel(request.title(), "Total");

    List<ComputedParticipantShare> result = new ArrayList<>(allocated.size());
    for (var entry : allocated.values()) {
      BigDecimal w = effectiveWeights.get(entry.participantId());
      result.add(
          new ComputedParticipantShare(
              entry.participantId(),
              w,
              entry.amountMinor(),
              entry.roundingAdjustmentMinor(),
              List.of(
                  new ExplanationLine(
                      label, plainDecimal(w), totalWeightStr, entry.amountMinor()))));
    }
    return new SplitResult(result, List.of());
  }

  private static SplitResult calculateExact(SplitRequest request) {
    List<ShareInput> inputs = request.shares();
    validateShareCount(inputs);

    Set<UUID> seen = new HashSet<>();
    List<ParticipantSpec> orderedSpecs = new ArrayList<>(inputs.size());
    Map<UUID, Long> exactMap = new LinkedHashMap<>(inputs.size());
    long sum = 0L;

    for (ShareInput input : inputs) {
      ParticipantSpec spec = requireParticipant(input.participantId(), request.participants());
      if (!seen.add(spec.id())) {
        throw ExpenseDomainException.invalidInput("Duplicate participant in exact shares");
      }
      if (input.amountMinor() == null || input.amountMinor() < 0) {
        throw ExpenseDomainException.invalidInput("Exact share amount must be >= 0");
      }
      if (input.amountMinor() > CurrencyRoundingPolicy.MAX_AMOUNT_MINOR) {
        throw ExpenseDomainException.invalidInput("Exact share amount exceeds limit");
      }
      orderedSpecs.add(spec);
      exactMap.put(spec.id(), input.amountMinor());
      sum = Math.addExact(sum, input.amountMinor());
    }

    long diff = Math.subtractExact(request.amountMinor(), sum);
    if (diff != 0L) {
      throw ExpenseDomainException.splitMismatch(
          diff, "Sum of exact shares does not equal total expense amount");
    }

    orderedSpecs.sort(
        Comparator.comparingInt(ParticipantSpec::sortOrder).thenComparing(s -> s.id().toString()));
    String label = safeLabel(request.title(), "Exact");
    List<ComputedParticipantShare> result = new ArrayList<>(orderedSpecs.size());
    for (ParticipantSpec spec : orderedSpecs) {
      long share = exactMap.get(spec.id());
      result.add(
          new ComputedParticipantShare(
              spec.id(),
              null,
              share,
              0L,
              List.of(new ExplanationLine(label, null, null, share))));
    }
    return new SplitResult(result, List.of());
  }

  private static SplitResult calculateItemized(SplitRequest request) {
    List<ItemInput> items = request.items();
    if (items == null || items.isEmpty() || items.size() > MAX_ITEMS_PER_EXPENSE) {
      throw ExpenseDomainException.invalidInput("Itemized expense must contain 1..100 lines");
    }

    long itemTotal = 0L;
    long feeTotal = 0L;
    long discountTotal = 0L;
    int itemLineCount = 0;

    for (ItemInput item : items) {
      if (item == null || item.kind() == null) {
        throw ExpenseDomainException.invalidInput("Item kind is required");
      }
      if (item.amountMinor() < 0 || item.amountMinor() > CurrencyRoundingPolicy.MAX_AMOUNT_MINOR) {
        throw ExpenseDomainException.invalidInput("Item amount is out of range");
      }
      switch (item.kind()) {
        case ITEM -> {
          itemLineCount++;
          itemTotal = Math.addExact(itemTotal, item.amountMinor());
        }
        case FEE -> feeTotal = Math.addExact(feeTotal, item.amountMinor());
        case DISCOUNT -> discountTotal = Math.addExact(discountTotal, item.amountMinor());
      }
    }

    if (itemLineCount == 0 || itemTotal <= 0L) {
      throw ExpenseDomainException.invalidInput(
          "Itemized expense must have at least one ITEM with positive total");
    }
    if (discountTotal > itemTotal) {
      throw ExpenseDomainException.invalidInput("Total discount cannot exceed item subtotal");
    }

    long computedTotal = Math.subtractExact(Math.addExact(itemTotal, feeTotal), discountTotal);
    long diff = Math.subtractExact(request.amountMinor(), computedTotal);
    if (diff != 0L) {
      throw ExpenseDomainException.splitMismatch(
          diff, "Itemized lines do not sum up to total expense amount");
    }

    Map<UUID, Long> itemSubtotals = new LinkedHashMap<>();
    Map<UUID, Long> roundingTotals = new LinkedHashMap<>();
    Map<UUID, List<ExplanationLine>> explanations = new LinkedHashMap<>();
    List<ComputedItem> computedItems = new ArrayList<>(items.size());
    List<String> adjustmentLabels = new ArrayList<>();

    int sortOrder = 0;
    for (ItemInput item : items) {
      String label = safeLabel(item.label(), item.kind().name());
      if (item.kind() == ItemKind.ITEM) {
        List<ShareInput> lineShares = item.shares();
        validateShareCount(lineShares);

        Set<UUID> seen = new HashSet<>();
        List<LargestRemainderAllocator.WeightedCandidate> candidates =
            new ArrayList<>(lineShares.size());
        Map<UUID, BigDecimal> lineWeights = new LinkedHashMap<>(lineShares.size());
        BigDecimal lineTotalWeight = BigDecimal.ZERO;

        for (ShareInput shareInput : lineShares) {
          ParticipantSpec spec =
              requireParticipant(shareInput.participantId(), request.participants());
          if (!seen.add(spec.id())) {
            throw ExpenseDomainException.invalidInput("Duplicate participant in item line");
          }
          BigDecimal w = resolveWeight(shareInput.weight(), spec.defaultWeight());
          candidates.add(
              new LargestRemainderAllocator.WeightedCandidate(spec.id(), spec.sortOrder(), w));
          lineWeights.put(spec.id(), w);
          lineTotalWeight = lineTotalWeight.add(w);
        }

        long seed = LargestRemainderAllocator.seedFromUuidAndLine(request.seedId(), sortOrder + 1);
        Map<UUID, LargestRemainderAllocator.AllocatedShare> allocated =
            LargestRemainderAllocator.allocateProportional(item.amountMinor(), candidates, seed);

        String totalW = plainDecimal(lineTotalWeight);
        List<ComputedItemShare> itemShareList = new ArrayList<>(allocated.size());
        for (var alloc : allocated.values()) {
          UUID pid = alloc.participantId();
          BigDecimal w = lineWeights.get(pid);
          itemShareList.add(new ComputedItemShare(pid, w, alloc.amountMinor()));
          itemSubtotals.merge(pid, alloc.amountMinor(), Math::addExact);
          roundingTotals.merge(pid, alloc.roundingAdjustmentMinor(), Math::addExact);
          explanations
              .computeIfAbsent(pid, ignored -> new ArrayList<>())
              .add(new ExplanationLine(label, plainDecimal(w), totalW, alloc.amountMinor()));
        }
        computedItems.add(
            new ComputedItem(item.kind(), label, item.amountMinor(), sortOrder, itemShareList));
      } else {
        if (item.amountMinor() > 0L) {
          adjustmentLabels.add(
              item.kind() == ItemKind.DISCOUNT ? ("-" + label) : ("+" + label));
        }
        computedItems.add(
            new ComputedItem(item.kind(), label, item.amountMinor(), sortOrder, List.of()));
      }
      sortOrder++;
    }

    // Single proportional allocation of netAdjustment = feeTotal - discountTotal
    long netAdjustment = Math.subtractExact(feeTotal, discountTotal);
    Map<UUID, Long> adjustmentPerParticipant = new LinkedHashMap<>();

    if (netAdjustment != 0L) {
      List<LargestRemainderAllocator.WeightedCandidate> adjCandidates = new ArrayList<>();
      for (var sub : itemSubtotals.entrySet()) {
        if (sub.getValue() > 0L) {
          ParticipantSpec spec = request.participants().get(sub.getKey());
          adjCandidates.add(
              new LargestRemainderAllocator.WeightedCandidate(
                  spec.id(), spec.sortOrder(), BigDecimal.valueOf(sub.getValue())));
        }
      }
      long adjSeed =
          LargestRemainderAllocator.seedFromUuidAndLine(request.seedId(), sortOrder + 997);
      long absAdjustment = Math.abs(netAdjustment);
      long sign = netAdjustment > 0 ? 1L : -1L;

      Map<UUID, LargestRemainderAllocator.AllocatedShare> allocatedAdj =
          LargestRemainderAllocator.allocateProportional(absAdjustment, adjCandidates, adjSeed);

      String adjLabel =
          adjustmentLabels.isEmpty() ? "FEE/DISCOUNT" : String.join(", ", adjustmentLabels);
      String itemTotalStr = Long.toString(itemTotal);

      for (var alloc : allocatedAdj.values()) {
        UUID pid = alloc.participantId();
        long signedAdj = Math.multiplyExact(sign, alloc.amountMinor());
        long signedRound = Math.multiplyExact(sign, alloc.roundingAdjustmentMinor());
        adjustmentPerParticipant.put(pid, signedAdj);
        roundingTotals.merge(pid, signedRound, Math::addExact);
        if (signedAdj != 0L) {
          explanations
              .computeIfAbsent(pid, ignored -> new ArrayList<>())
              .add(
                  new ExplanationLine(
                      adjLabel,
                      Long.toString(itemSubtotals.getOrDefault(pid, 0L)),
                      itemTotalStr,
                      signedAdj));
        }
      }
    }

    List<ParticipantSpec> involved = new ArrayList<>();
    for (UUID pid : itemSubtotals.keySet()) {
      involved.add(request.participants().get(pid));
    }
    involved.sort(
        Comparator.comparingInt(ParticipantSpec::sortOrder).thenComparing(s -> s.id().toString()));

    List<ComputedParticipantShare> finalShares = new ArrayList<>(involved.size());
    for (ParticipantSpec spec : involved) {
      long subtotal = itemSubtotals.getOrDefault(spec.id(), 0L);
      long adj = adjustmentPerParticipant.getOrDefault(spec.id(), 0L);
      long finalShare = Math.addExact(subtotal, adj);
      if (finalShare < 0L) {
        throw new IllegalStateException("Negative itemized share computed for " + spec.id());
      }
      finalShares.add(
          new ComputedParticipantShare(
              spec.id(),
              null,
              finalShare,
              roundingTotals.getOrDefault(spec.id(), 0L),
              List.copyOf(explanations.getOrDefault(spec.id(), List.of()))));
    }

    return new SplitResult(finalShares, computedItems);
  }

  private static void validateShareCount(List<ShareInput> shares) {
    if (shares == null || shares.isEmpty() || shares.size() > MAX_PARTICIPANTS_PER_EXPENSE) {
      throw ExpenseDomainException.invalidInput("Shares must contain 1..50 participants");
    }
  }

  private static ParticipantSpec requireParticipant(
      UUID participantId, Map<UUID, ParticipantSpec> registry) {
    if (participantId == null) {
      throw ExpenseDomainException.invalidInput("Participant ID is required");
    }
    ParticipantSpec spec = registry.get(participantId);
    if (spec == null) {
      throw ExpenseDomainException.invalidInput("Unknown participant in split: " + participantId);
    }
    return spec;
  }

  private static BigDecimal resolveWeight(BigDecimal inputWeight, BigDecimal defaultWeight) {
    BigDecimal weight = inputWeight != null ? inputWeight : defaultWeight;
    if (weight == null) {
      weight = BigDecimal.ONE;
    }
    BigDecimal stripped = weight.stripTrailingZeros();
    if (Math.max(0, stripped.scale()) > 3) {
      throw ExpenseDomainException.invalidInput("Share weight supports at most 3 decimal places");
    }
    if (weight.compareTo(BigDecimal.ZERO) <= 0 || weight.compareTo(MAX_WEIGHT) > 0) {
      throw ExpenseDomainException.invalidInput("Share weight must be in (0, 100]");
    }
    return weight;
  }

  private static String plainDecimal(BigDecimal value) {
    return value.stripTrailingZeros().toPlainString();
  }

  private static String safeLabel(String raw, String fallback) {
    if (raw == null || raw.isBlank()) {
      return fallback;
    }
    return raw.trim();
  }
}
