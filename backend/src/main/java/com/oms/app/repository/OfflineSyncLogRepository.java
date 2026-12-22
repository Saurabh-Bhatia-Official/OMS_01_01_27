package com.oms.app.repository;

import com.oms.app.model.OfflineSyncLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OfflineSyncLogRepository extends JpaRepository<OfflineSyncLog, String> {
    Page<OfflineSyncLog> findByUserIdOrderBySyncedAtDesc(String userId, Pageable pageable);
    Page<OfflineSyncLog> findAllByOrderBySyncedAtDesc(Pageable pageable);
}
