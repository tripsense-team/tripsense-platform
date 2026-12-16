package fu.tripsense.tripservice.expense.entity;

import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "trip_expense_items")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripExpenseItem {

  @Id
  @Column(name = "id", nullable = false)
  private UUID id;

  @Column(name = "expense_id", nullable = false)
  private UUID expenseId;

  @Enumerated(EnumType.STRING)
  @Column(name = "kind", nullable = false, length = 8)
  private SplitCalculator.ItemKind kind;

  @Column(name = "label", nullable = false, length = 120)
  private String label;

  @Column(name = "amount_minor", nullable = false)
  private Long amountMinor;

  @Column(name = "sort_order", nullable = false)
  private Integer sortOrder;

  @PrePersist
  void prePersist() {
    if (id == null) {
      id = UUID.randomUUID();
    }
  }
}
