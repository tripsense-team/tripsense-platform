package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseItemShare;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TripExpenseItemShareRepository
    extends JpaRepository<TripExpenseItemShare, TripExpenseItemShare.Id> {

  List<TripExpenseItemShare> findByIdItemIdIn(Collection<UUID> itemIds);

  boolean existsByIdParticipantId(UUID participantId);
}
