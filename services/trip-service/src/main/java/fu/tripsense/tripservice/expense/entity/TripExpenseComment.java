package fu.tripsense.tripservice.expense.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;
import lombok.*;

@Entity
@Table(name = "trip_expense_comments")
@Getter @Setter @Builder @NoArgsConstructor @AllArgsConstructor
public class TripExpenseComment {
  @Id private UUID id;
  @Column(nullable = false) private UUID tripId;
  private UUID expenseId;
  @Column(nullable = false) private UUID authorUserId;
  @Column(nullable = false) private UUID clientRequestId;
  @Column(nullable = false, length = 64) private String requestHash;
  @Column(length = 1000) private String content;
  @Version private Long version;
  @Column(nullable = false) private Instant createdAt;
  private Instant editedAt;
  private Instant deletedAt;
  private UUID deletedByUserId;
}
