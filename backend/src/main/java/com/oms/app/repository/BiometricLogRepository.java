package com.oms.app.repository;

import com.oms.app.model.BiometricLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BiometricLogRepository extends JpaRepository<BiometricLog, String> {
    Page<BiometricLog> findByOfficeIdOrderByPunchTimeDesc(String officeId, Pageable pageable);
    Page<BiometricLog> findAllByOrderByPunchTimeDesc(Pageable pageable);
}
