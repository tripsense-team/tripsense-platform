package fu.tripsense.socialservice.repository;

import fu.tripsense.socialservice.entity.PlaceReview;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface PlaceReviewRepository extends JpaRepository<PlaceReview, UUID> {
  Page<PlaceReview> findByPlaceRefAndStatusAndDeletedAtIsNullOrderByCreatedAtDesc(
      String placeRef, String status, Pageable pageable);

  Page<PlaceReview> findByPlaceRefAndStatusAndDeletedAtIsNull(
      String placeRef, String status, Pageable pageable);

  Page<PlaceReview> findByPlaceRefAndStatusAndRatingAndDeletedAtIsNull(
      String placeRef, String status, short rating, Pageable pageable);

  Optional<PlaceReview> findByIdAndDeletedAtIsNull(UUID id);

  @org.springframework.data.jpa.repository.Lock(jakarta.persistence.LockModeType.PESSIMISTIC_WRITE)
  @Query("select r from PlaceReview r where r.id = :id")
  Optional<PlaceReview> lockById(@Param("id") UUID id);

  Optional<PlaceReview> findByAuthorUserIdAndPlaceRefAndDeletedAtIsNull(
      UUID authorUserId, String placeRef);

  @Query(
      "select count(r), coalesce(avg(r.rating), 0) from PlaceReview r "
          + "where r.placeRef = :placeRef and r.status = 'PUBLISHED' and r.deletedAt is null")
  List<Object[]> summarize(@Param("placeRef") String placeRef);

  @Query(
      "select r.rating, count(r) from PlaceReview r "
          + "where r.placeRef = :placeRef and r.status = 'PUBLISHED' and r.deletedAt is null "
          + "group by r.rating")
  List<Object[]> countByRating(@Param("placeRef") String placeRef);
}
