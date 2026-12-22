package com.oms.app.repository;

import com.oms.app.model.AttendanceRecord;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, String> {

    Optional<AttendanceRecord> findByUserIdAndWorkDate(String userId, LocalDate workDate);

    Optional<AttendanceRecord> findByUserIdAndClientPunchId(String userId, String clientPunchId);

    Page<AttendanceRecord> findByUserIdOrderByWorkDateDesc(String userId, Pageable pageable);

    Page<AttendanceRecord> findByOfficeIdOrderByWorkDateDesc(String officeId, Pageable pageable);

    Page<AttendanceRecord> findAllByOrderByWorkDateDesc(Pageable pageable);

    List<AttendanceRecord> findByUserIdAndWorkDateBetweenOrderByWorkDateDesc(String userId, LocalDate start, LocalDate end);

    long countByUserIdAndWorkDateBetween(String userId, LocalDate start, LocalDate end);

    long countByWorkDate(LocalDate workDate);

    long countByOfficeIdAndWorkDate(String officeId, LocalDate workDate);

    @Query("""
            SELECT a FROM AttendanceRecord a
            WHERE (:officeId IS NULL OR :officeId = '' OR a.office.id = :officeId)
              AND (:userId IS NULL OR :userId = '' OR a.user.id = :userId)
              AND (:status IS NULL OR :status = '' OR LOWER(:status) = 'all' OR LOWER(a.status) = LOWER(:status))
              AND (:startDate IS NULL OR a.workDate >= :startDate)
              AND (:endDate IS NULL OR a.workDate <= :endDate)
            ORDER BY a.workDate DESC
            """)
    Page<AttendanceRecord> searchAttendance(
            @Param("officeId") String officeId,
            @Param("userId") String userId,
            @Param("status") String status,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate,
            Pageable pageable);

    @Query("""
            SELECT a FROM AttendanceRecord a
            WHERE (:officeId IS NULL OR :officeId = '' OR a.office.id = :officeId)
              AND (:startDate IS NULL OR a.workDate >= :startDate)
              AND (:endDate IS NULL OR a.workDate <= :endDate)
            ORDER BY a.workDate DESC
            """)
    List<AttendanceRecord> findForPeriod(
            @Param("officeId") String officeId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate);
}
