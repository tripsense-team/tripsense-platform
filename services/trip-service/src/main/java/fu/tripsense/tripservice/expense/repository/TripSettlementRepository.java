package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripSettlement;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TripSettlementRepository extends JpaRepository<TripSettlement, UUID> {

  List<TripSettlement> findByTripIdOrderByCreatedAtDescIdDesc(UUID tripId);

  Optional<TripSettlement> findByIdAndTripId(UUID id, UUID tripId);

  Optional<TripSettlement> findByTripIdAndRecordedByUserIdAndClientRequestId(
      UUID tripId, UUID recordedByUserId, UUID clientRequestId);

  boolean existsByFromParticipantIdOrToParticipantId(
      UUID fromParticipantId, UUID toParticipantId);
}
