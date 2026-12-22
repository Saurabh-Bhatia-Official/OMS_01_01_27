package com.oms.app.repository;

import com.oms.app.model.OfficeNotice;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;

public interface OfficeNoticeRepository extends JpaRepository<OfficeNotice, String> {

    @Query("SELECT n FROM OfficeNotice n WHERE n.office IS NULL OR n.office.id = :officeId ORDER BY n.pinned DESC, n.publishedAt DESC")
    Page<OfficeNotice> findGlobalAndOfficeNotices(@Param("officeId") String officeId, Pageable pageable);

    @Query("""
            SELECT n FROM OfficeNotice n
            WHERE (n.office IS NULL OR n.office.id = :officeId)
              AND UPPER(n.status) = 'PUBLISHED'
              AND (n.expiresAt IS NULL OR n.expiresAt > :now)
            ORDER BY n.pinned DESC, n.publishedAt DESC
            """)
    Page<OfficeNotice> findActiveGlobalAndOfficeNotices(
            @Param("officeId") String officeId, @Param("now") Instant now, Pageable pageable);

    @Query("""
            SELECT n FROM OfficeNotice n
            WHERE (:officeId IS NULL OR :officeId = '' OR n.office IS NULL OR n.office.id = :officeId)
              AND (LOWER(n.title) LIKE LOWER(CONCAT('%', :q, '%'))
                   OR LOWER(n.detail) LIKE LOWER(CONCAT('%', :q, '%')))
            ORDER BY n.pinned DESC, n.publishedAt DESC
            """)
    Page<OfficeNotice> searchNotices(@Param("officeId") String officeId, @Param("q") String q, Pageable pageable);

    Page<OfficeNotice> findAllByOrderByPublishedAtDesc(Pageable pageable);
}
