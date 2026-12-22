package com.oms.app.repository;

import com.oms.app.model.RemoteWorkRequest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.time.LocalDate;

public interface RemoteWorkRequestRepository extends JpaRepository<RemoteWorkRequest, String> {
    Page<RemoteWorkRequest> findByUserIdOrderByCreatedAtDesc(String userId, Pageable pageable);
    Page<RemoteWorkRequest> findByOfficeIdOrderByCreatedAtDesc(String officeId, Pageable pageable);
    Page<RemoteWorkRequest> findAllByOrderByCreatedAtDesc(Pageable pageable);

    @Query("SELECT COUNT(r) FROM RemoteWorkRequest r WHERE r.user.id = :userId AND r.status NOT IN ('Rejected','Cancelled') AND r.startDate <= :endDate AND r.endDate >= :startDate")
    long countOverlapping(@Param("userId") String userId, @Param("startDate") LocalDate startDate, @Param("endDate") LocalDate endDate);
}
