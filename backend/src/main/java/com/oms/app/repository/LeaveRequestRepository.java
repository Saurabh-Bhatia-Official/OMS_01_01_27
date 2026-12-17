package com.oms.app.repository;

import com.oms.app.model.LeaveRequest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface LeaveRequestRepository extends JpaRepository<LeaveRequest, String> {

    Page<LeaveRequest> findByUserIdOrderByCreatedAtDesc(String userId, Pageable pageable);

    Page<LeaveRequest> findByOfficeIdOrderByCreatedAtDesc(String officeId, Pageable pageable);

    Page<LeaveRequest> findAllByOrderByCreatedAtDesc(Pageable pageable);

    @Query("SELECT COALESCE(SUM(l.daysCount), 0) FROM LeaveRequest l WHERE l.user.id = :userId AND l.leaveType = :leaveType AND l.status <> 'Rejected'")
    int sumUsedDaysByUserAndType(@Param("userId") String userId, @Param("leaveType") String leaveType);
}
