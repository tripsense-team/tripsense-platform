package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseComment;
import java.util.*;
import org.springframework.data.jpa.repository.*;
import org.springframework.data.repository.query.Param;

public interface TripExpenseCommentRepository extends JpaRepository<TripExpenseComment, UUID>, JpaSpecificationExecutor<TripExpenseComment> {
  Optional<TripExpenseComment> findByIdAndTripId(UUID id, UUID tripId);
  Optional<TripExpenseComment> findByTripIdAndAuthorUserIdAndClientRequestId(UUID tripId, UUID authorUserId, UUID clientRequestId);
  boolean existsByTripIdAndExpenseId(UUID tripId, UUID expenseId);
  long countByTripIdAndExpenseIdIsNullAndDeletedAtIsNull(UUID tripId);

  interface Count { UUID getExpenseId(); long getTotal(); }
  @Query("SELECT c.expenseId AS expenseId, COUNT(c) AS total FROM TripExpenseComment c "
      + "WHERE c.expenseId IN :ids AND c.deletedAt IS NULL GROUP BY c.expenseId")
  List<Count> counts(@Param("ids") Collection<UUID> ids);
}
