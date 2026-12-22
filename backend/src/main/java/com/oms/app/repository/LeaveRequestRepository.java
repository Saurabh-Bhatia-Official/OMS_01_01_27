package com.oms.app.repository;

import com.oms.app.model.LeaveRequest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;

public interface LeaveRequestRepository extends JpaRepository<LeaveRequest, String> {

    Page<LeaveRequest> findByUserIdOrderByCreatedAtDesc(String userId, Pageable pageable);

    Page<LeaveRequest> findByOfficeIdOrderByCreatedAtDesc(String officeId, Pageable pageable);

    Page<LeaveRequest> findAllByOrderByCreatedAtDesc(Pageable pageable);

    @Query("SELECT COALESCE(SUM(l.daysCount), 0) FROM LeaveRequest l WHERE l.user.id = :userId AND LOWER(l.leaveType) = LOWER(:leaveType) AND l.status NOT IN ('Rejected', 'Cancelled')")
    int sumUsedDaysByUserAndType(@Param("userId") String userId, @Param("leaveType") String leaveType);

    @Query("""
            SELECT COUNT(l) FROM LeaveRequest l
            WHERE l.user.id = :userId
              AND l.status NOT IN ('Rejected', 'Cancelled')
              AND l.startDate <= :endDate
              AND l.endDate >= :startDate
            """)
    long countOverlappingLeaves(
            @Param("userId") String userId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate);

    @Query("""
            SELECT l FROM LeaveRequest l
            WHERE (:officeId IS NULL OR :officeId = '' OR l.office.id = :officeId)
              AND (:userId IS NULL OR :userId = '' OR l.user.id = :userId)
              AND (:status IS NULL OR :status = '' OR LOWER(:status) = 'all' OR LOWER(l.status) = LOWER(:status))
              AND (:leaveType IS NULL OR :leaveType = '' OR LOWER(:leaveType) = 'all' OR LOWER(l.leaveType) = LOWER(:leaveType))
            ORDER BY l.createdAt DESC
            """)
    Page<LeaveRequest> searchLeaves(
            @Param("officeId") String officeId,
            @Param("userId") String userId,
            @Param("status") String status,
            @Param("leaveType") String leaveType,
            Pageable pageable);

    long countByStatusIgnoreCase(String status);

    long countByOfficeIdAndStatusIgnoreCase(String officeId, String status);

    @Query("""
            SELECT l FROM LeaveRequest l
            WHERE (:officeId IS NULL OR :officeId = '' OR l.office.id = :officeId)
              AND (:startDate IS NULL OR l.startDate >= :startDate)
            ORDER BY l.startDate DESC
            """)
    List<LeaveRequest> findForPeriod(@Param("officeId") String officeId, @Param("startDate") LocalDate startDate);
}
