package fu.tripsense.socialservice.repository;

import fu.tripsense.socialservice.entity.PlaceReviewMedia;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PlaceReviewMediaRepository extends JpaRepository<PlaceReviewMedia, UUID> {
  List<PlaceReviewMedia> findByReviewIdInOrderBySortOrderAsc(Collection<UUID> reviewIds);

  void deleteByReviewId(UUID reviewId);
}

