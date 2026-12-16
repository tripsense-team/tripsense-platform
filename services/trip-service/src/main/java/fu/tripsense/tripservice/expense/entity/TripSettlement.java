package fu.tripsense.tripservice.expense.entity;

import fu.tripsense.tripservice.expense.enums.SettlementStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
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
@Table(name = "trip_settlements")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TripSettlement {

  @Id
  @Column(name = "id", nullable = false)
  private UUID id;

  @Column(name = "trip_id", nullable = false)
  private UUID tripId;

  @Column(name = "client_request_id", nullable = false)
  private UUID clientRequestId;

  @Column(name = "from_participant_id", nullable = false)
  private UUID fromParticipantId;

  @Column(name = "to_participant_id", nullable = false)
  private UUID toParticipantId;

  @Column(name = "amount_minor", nullable = false)
  private Long amountMinor;

  @Enumerated(EnumType.STRING)
  @Column(name = "status", nullable = false, length = 24)
  private SettlementStatus status;

  @Column(name = "note", length = 300)
  private String note;

  @Column(name = "recorded_by_user_id", nullable = false)
  private UUID recordedByUserId;

  @Column(name = "resolved_by_user_id")
  private UUID resolvedByUserId;

  @Column(name = "resolved_at")
  private Instant resolvedAt;

  @Version
  @Column(name = "version", nullable = false)
  private Long version;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @PrePersist
  void prePersist() {
    if (id == null) {
      id = UUID.randomUUID();
    }
    if (createdAt == null) {
      createdAt = Instant.now();
    }
  }
}
