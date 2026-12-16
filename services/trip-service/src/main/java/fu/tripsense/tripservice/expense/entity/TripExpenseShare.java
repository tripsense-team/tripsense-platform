package fu.tripsense.tripservice.expense.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.io.Serializable;
import java.math.BigDecimal;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.EqualsAndHashCode;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "trip_expense_shares")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripExpenseShare {

  @Embeddable
  @Getter
  @Setter
  @NoArgsConstructor
  @AllArgsConstructor
  @EqualsAndHashCode
  public static class Id implements Serializable {
    @Column(name = "expense_id", nullable = false)
    private UUID expenseId;

    @Column(name = "participant_id", nullable = false)
    private UUID participantId;
  }

  @EmbeddedId private Id id;

  @Column(name = "weight", precision = 6, scale = 3)
  private BigDecimal weight;

  @Column(name = "share_minor", nullable = false)
  private Long shareMinor;

  @Column(name = "rounding_adjustment_minor", nullable = false)
  @Builder.Default
  private Long roundingAdjustmentMinor = 0L;
}
