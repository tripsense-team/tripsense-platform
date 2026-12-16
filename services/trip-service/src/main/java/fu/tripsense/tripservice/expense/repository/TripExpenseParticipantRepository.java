package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseParticipant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TripExpenseParticipantRepository
    extends JpaRepository<TripExpenseParticipant, UUID> {

  List<TripExpenseParticipant> findByTripIdOrderBySortOrderAscIdAsc(UUID tripId);

  Optional<TripExpenseParticipant> findByIdAndTripId(UUID id, UUID tripId);

  Optional<TripExpenseParticipant> findByTripIdAndUserId(UUID tripId, UUID userId);

  List<TripExpenseParticipant> findByTripIdAndManagedByUserId(UUID tripId, UUID managedByUserId);

  boolean existsByTripIdAndSettleViaParticipantId(UUID tripId, UUID settleViaParticipantId);

  @Query("SELECT COALESCE(MAX(p.sortOrder), 0) FROM TripExpenseParticipant p WHERE p.tripId = :tripId")
  int findMaxSortOrder(@Param("tripId") UUID tripId);

  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query(
      value =
          """
          INSERT INTO trip_expense_participants
              (id, trip_id, kind, user_id, default_weight, status, sort_order, created_at, updated_at)
          VALUES (:id, :tripId, 'MEMBER', :userId, 1.000, 'ACTIVE', :sortOrder, NOW(), NOW())
          ON CONFLICT (trip_id, user_id) WHERE user_id IS NOT NULL
          DO UPDATE SET status = 'ACTIVE', updated_at = NOW()
          """,
      nativeQuery = true)
  void upsertActiveMember(
      @Param("id") UUID id,
      @Param("tripId") UUID tripId,
      @Param("userId") UUID userId,
      @Param("sortOrder") int sortOrder);
}
