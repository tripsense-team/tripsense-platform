package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseFinalization;
import java.util.*;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

public interface TripExpenseFinalizationRepository extends JpaRepository<TripExpenseFinalization, UUID>, JpaSpecificationExecutor<TripExpenseFinalization> {
  Optional<TripExpenseFinalization> findByIdAndTripId(UUID id, UUID tripId);
  Optional<TripExpenseFinalization> findByTripIdAndClientRequestId(UUID tripId, UUID clientRequestId);
}
