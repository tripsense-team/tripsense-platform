package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpense;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TripExpenseRepository extends JpaRepository<TripExpense, UUID> {

  Optional<TripExpense> findByIdAndTripId(UUID id, UUID tripId);

  Optional<TripExpense> findByTripIdAndCreatedByUserIdAndClientRequestId(
      UUID tripId, UUID createdByUserId, UUID clientRequestId);

  long countByTripIdAndDeletedAtIsNull(UUID tripId);

  boolean existsByTripId(UUID tripId);

  List<TripExpense> findByTripIdAndVisibilityAndDeletedAtIsNullOrderBySpentAtDescIdDesc(
      UUID tripId, ExpenseVisibility visibility);

  @Query(
      """
      SELECT e FROM TripExpense e
      WHERE e.tripId = :tripId
        AND e.deletedAt IS NULL
        AND (e.visibility = fu.tripsense.tripservice.expense.enums.ExpenseVisibility.GROUP
             OR e.createdByUserId = :viewerUserId)
      ORDER BY e.spentAt DESC, e.id DESC
      """)
  List<TripExpense> findVisibleByTripId(
      @Param("tripId") UUID tripId, @Param("viewerUserId") UUID viewerUserId);

  boolean existsByPayerParticipantId(UUID participantId);
}
