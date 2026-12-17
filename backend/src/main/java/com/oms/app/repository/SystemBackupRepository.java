package com.oms.app.repository;

import com.oms.app.model.SystemBackup;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;

public interface SystemBackupRepository extends JpaRepository<SystemBackup, String> {
    Page<SystemBackup> findAllByOrderByCreatedAtDesc(Pageable pageable);
    long deleteByCreatedAtBefore(Instant cutoff);
}
