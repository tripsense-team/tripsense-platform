package fu.tripsense.tripservice.expense.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import lombok.*;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "trip_expense_finalizations")
@Getter @Setter @Builder @NoArgsConstructor @AllArgsConstructor
public class TripExpenseFinalization {
  @Id private UUID id;
  @Column(nullable = false) private UUID tripId;
  @Column(nullable = false) private UUID clientRequestId;
  @Column(nullable = false, length = 64) private String requestHash;
  @Column(nullable = false) private long revision;
  @Column(nullable = false) private UUID createdByUserId;
  @Column(nullable = false) private short snapshotVersion;
  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false, columnDefinition = "jsonb") private Map<String, Object> snapshot;
  @Column(nullable = false) private Instant createdAt;
}
