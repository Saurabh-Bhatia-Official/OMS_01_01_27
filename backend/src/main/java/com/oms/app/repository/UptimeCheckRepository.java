package com.oms.app.repository;

import com.oms.app.model.UptimeCheck;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;

public interface UptimeCheckRepository extends JpaRepository<UptimeCheck, String> {
    Page<UptimeCheck> findAllByOrderByCheckedAtDesc(Pageable pageable);
    long countByCheckedAtAfter(Instant since);
    long countByCheckedAtAfterAndStatusIgnoreCase(Instant since, String status);
}
