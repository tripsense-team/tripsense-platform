package fu.tripsense.tripservice.expense.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "trip_expense_ledgers")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripExpenseLedger {

  @Id
  @Column(name = "trip_id", nullable = false)
  private UUID tripId;

  @Column(name = "currency", nullable = false, length = 3)
  private String currency;

  @Column(name = "transfer_rounding_minor", nullable = false)
  private Long transferRoundingMinor;

  @Column(name = "revision", nullable = false)
  @Builder.Default
  private Long revision = 0L;

  @Column(name = "locked_at")
  private Instant lockedAt;

  @Column(name = "current_finalization_id")
  private UUID currentFinalizationId;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  @PrePersist
  void prePersist() {
    Instant now = Instant.now();
    if (revision == null) {
      revision = 0L;
    }
    if (createdAt == null) {
      createdAt = now;
    }
    updatedAt = now;
  }

  @PreUpdate
  void preUpdate() {
    updatedAt = Instant.now();
  }
}
