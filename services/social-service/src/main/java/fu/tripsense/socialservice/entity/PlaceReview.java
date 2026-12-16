package fu.tripsense.socialservice.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;
import lombok.*;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "place_reviews")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PlaceReview {
  @Id private UUID id;

  @Column(name = "place_ref", nullable = false, length = 200)
  private String placeRef;

  @Column(name = "author_user_id", nullable = false)
  private UUID authorUserId;

  @Column(nullable = false)
  private short rating;

  @Column(nullable = false, length = 2000)
  private String content;

  @Column(name = "companion_type", length = 16)
  private String companionType;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(name = "highlights", columnDefinition = "jsonb", nullable = false)
  @Builder.Default
  private String highlightsJson = "[]";

  @Column(name = "helpful_count", nullable = false)
  @Builder.Default
  private int helpfulCount = 0;

  @Column(nullable = false, length = 16)
  private String status;

  @Version private Long version;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  @Column(name = "deleted_at")
  private Instant deletedAt;
}
