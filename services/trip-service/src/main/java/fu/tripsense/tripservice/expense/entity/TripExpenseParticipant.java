package fu.tripsense.tripservice.expense.entity;

import fu.tripsense.tripservice.expense.enums.ParticipantAgeGroup;
import fu.tripsense.tripservice.expense.enums.ParticipantKind;
import fu.tripsense.tripservice.expense.enums.ParticipantStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "trip_expense_participants")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripExpenseParticipant {

  @Id
  @Column(name = "id", nullable = false)
  private UUID id;

  @Column(name = "trip_id", nullable = false)
  private UUID tripId;

  @Enumerated(EnumType.STRING)
  @Column(name = "kind", nullable = false, length = 8)
  private ParticipantKind kind;

  @Column(name = "user_id")
  private UUID userId;

  @Column(name = "display_name", length = 80)
  private String displayName;

  @Enumerated(EnumType.STRING)
  @Column(name = "age_group", length = 8)
  private ParticipantAgeGroup ageGroup;

  @Column(name = "default_weight", nullable = false, precision = 6, scale = 3)
  @Builder.Default
  private BigDecimal defaultWeight = BigDecimal.ONE;

  @Column(name = "settle_via_participant_id")
  private UUID settleViaParticipantId;

  @Column(name = "managed_by_user_id")
  private UUID managedByUserId;

  @Enumerated(EnumType.STRING)
  @Column(name = "status", nullable = false, length = 8)
  @Builder.Default
  private ParticipantStatus status = ParticipantStatus.ACTIVE;

  @Column(name = "sort_order", nullable = false)
  private Integer sortOrder;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  @PrePersist
  void prePersist() {
    if (id == null) {
      id = UUID.randomUUID();
    }
    if (defaultWeight == null) {
      defaultWeight = BigDecimal.ONE;
    }
    if (status == null) {
      status = ParticipantStatus.ACTIVE;
    }
    Instant now = Instant.now();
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
