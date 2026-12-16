package fu.tripsense.tripservice.expense.entity;

import fu.tripsense.tripservice.expense.domain.SplitCalculator;
import fu.tripsense.tripservice.expense.enums.ExpenseCategory;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.time.Instant;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "trip_expenses")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripExpense {

  @Id
  @Column(name = "id", nullable = false)
  private UUID id;

  @Column(name = "trip_id", nullable = false)
  private UUID tripId;

  @Column(name = "created_by_user_id", nullable = false)
  private UUID createdByUserId;

  @Column(name = "client_request_id", nullable = false)
  private UUID clientRequestId;

  @Column(name = "payer_participant_id", nullable = false)
  private UUID payerParticipantId;

  @Column(name = "title", nullable = false, length = 120)
  private String title;

  @Enumerated(EnumType.STRING)
  @Column(name = "category", nullable = false, length = 16)
  private ExpenseCategory category;

  @Column(name = "amount_minor", nullable = false)
  private Long amountMinor;

  @Column(name = "currency", nullable = false, length = 3)
  private String currency;

  @Column(name = "spent_at", nullable = false)
  private Instant spentAt;

  @Enumerated(EnumType.STRING)
  @Column(name = "visibility", nullable = false, length = 8)
  private ExpenseVisibility visibility;

  @Enumerated(EnumType.STRING)
  @Column(name = "split_method", nullable = false, length = 10)
  private SplitCalculator.SplitMethod splitMethod;

  @Column(name = "note", length = 500)
  private String note;

  @Version
  @Column(name = "version", nullable = false)
  private Long version;

  @Column(name = "deleted_at")
  private Instant deletedAt;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  @PrePersist
  void prePersist() {
    if (id == null) {
      id = UUID.randomUUID();
    }
    Instant now = Instant.now();
    if (spentAt == null) {
      spentAt = now;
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
