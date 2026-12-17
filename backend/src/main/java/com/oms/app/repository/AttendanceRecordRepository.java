package com.oms.app.repository;

import com.oms.app.model.AttendanceRecord;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, String> {

    Optional<AttendanceRecord> findByUserIdAndWorkDate(String userId, LocalDate workDate);

    Page<AttendanceRecord> findByUserIdOrderByWorkDateDesc(String userId, Pageable pageable);

    Page<AttendanceRecord> findByOfficeIdOrderByWorkDateDesc(String officeId, Pageable pageable);

    Page<AttendanceRecord> findAllByOrderByWorkDateDesc(Pageable pageable);

    List<AttendanceRecord> findByUserIdAndWorkDateBetweenOrderByWorkDateDesc(String userId, LocalDate start, LocalDate end);

    long countByUserIdAndWorkDateBetween(String userId, LocalDate start, LocalDate end);
}
