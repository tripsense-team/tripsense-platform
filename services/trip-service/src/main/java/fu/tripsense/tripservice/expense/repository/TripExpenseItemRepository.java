package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseItem;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TripExpenseItemRepository extends JpaRepository<TripExpenseItem, UUID> {

  List<TripExpenseItem> findByExpenseIdOrderBySortOrderAsc(UUID expenseId);

  @Modifying
  @Query("DELETE FROM TripExpenseItem i WHERE i.expenseId = :expenseId")
  void deleteByExpenseId(@Param("expenseId") UUID expenseId);
}
