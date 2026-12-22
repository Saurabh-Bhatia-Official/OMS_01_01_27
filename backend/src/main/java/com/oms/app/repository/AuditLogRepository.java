package com.oms.app.repository;

import com.oms.app.model.AuditLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;

public interface AuditLogRepository extends JpaRepository<AuditLog, String> {

    @Query("""
            SELECT a FROM AuditLog a
            WHERE (:moduleName IS NULL OR :moduleName = '' OR UPPER(a.moduleName) = UPPER(:moduleName))
              AND (:action IS NULL OR :action = '' OR UPPER(a.action) = UPPER(:action))
              AND (:actor IS NULL OR :actor = '' OR LOWER(a.actorUsername) LIKE LOWER(CONCAT('%', :actor, '%')))
              AND (:officeId IS NULL OR :officeId = '' OR a.officeId = :officeId)
              AND (:severity IS NULL OR :severity = '' OR UPPER(a.severity) = UPPER(:severity))
              AND (:from IS NULL OR a.createdAt >= :from)
              AND (:to IS NULL OR a.createdAt <= :to)
            ORDER BY a.createdAt DESC
            """)
    Page<AuditLog> searchLogs(
            @Param("moduleName") String moduleName,
            @Param("action") String action,
            @Param("actor") String actor,
            @Param("officeId") String officeId,
            @Param("severity") String severity,
            @Param("from") Instant from,
            @Param("to") Instant to,
            Pageable pageable);

    long countBySeverityIgnoreCase(String severity);

    long countByCreatedAtAfter(Instant since);
}
