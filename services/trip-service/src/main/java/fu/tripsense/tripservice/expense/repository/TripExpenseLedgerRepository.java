package fu.tripsense.tripservice.expense.repository;

import fu.tripsense.tripservice.expense.entity.TripExpenseLedger;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TripExpenseLedgerRepository extends JpaRepository<TripExpenseLedger, UUID> {

  @Modifying
  @Query(
      value =
          """
          INSERT INTO trip_expense_ledgers (trip_id, currency, transfer_rounding_minor, revision, created_at, updated_at)
          VALUES (:tripId, :currency, :rounding, 0, NOW(), NOW())
          ON CONFLICT (trip_id) DO NOTHING
          """,
      nativeQuery = true)
  void insertIgnore(
      @Param("tripId") UUID tripId,
      @Param("currency") String currency,
      @Param("rounding") long rounding);

  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("SELECT l FROM TripExpenseLedger l WHERE l.tripId = :tripId")
  Optional<TripExpenseLedger> findByTripIdForUpdate(@Param("tripId") UUID tripId);
}
