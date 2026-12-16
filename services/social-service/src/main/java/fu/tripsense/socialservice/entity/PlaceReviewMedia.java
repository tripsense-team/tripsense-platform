package fu.tripsense.socialservice.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;
import lombok.*;

@Entity
@Table(name = "place_review_media")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PlaceReviewMedia {
  @Id private UUID id;

  @Column(name = "review_id", nullable = false)
  private UUID reviewId;

  @Column(name = "public_id", nullable = false, length = 300)
  private String publicId;

  @Column(name = "secure_url", nullable = false, length = 1024)
  private String secureUrl;

  private Integer width;
  private Integer height;

  @Column(name = "sort_order", nullable = false)
  private short sortOrder;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt;
}

