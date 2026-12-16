package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseShare;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TripExpenseShareRepository
    extends JpaRepository<TripExpenseShare, TripExpenseShare.Id> {

  List<TripExpenseShare> findByIdExpenseId(UUID expenseId);

  List<TripExpenseShare> findByIdExpenseIdIn(Collection<UUID> expenseIds);

  boolean existsByIdParticipantId(UUID participantId);
}
