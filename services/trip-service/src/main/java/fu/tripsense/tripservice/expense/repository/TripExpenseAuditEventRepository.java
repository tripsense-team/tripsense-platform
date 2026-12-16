package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseAuditEvent;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TripExpenseAuditEventRepository
    extends JpaRepository<TripExpenseAuditEvent, UUID> {

  @Query(
      """
      SELECT a FROM TripExpenseAuditEvent a
      WHERE a.tripId = :tripId
        AND (a.personal = false OR a.actorUserId = :viewerUserId)
      ORDER BY a.createdAt DESC, a.id DESC
      """)
  List<TripExpenseAuditEvent> findVisibleByTripId(
      @Param("tripId") UUID tripId, @Param("viewerUserId") UUID viewerUserId, Pageable pageable);
}
