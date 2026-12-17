package com.oms.app.repository;

import com.oms.app.model.OfficeNotice;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface OfficeNoticeRepository extends JpaRepository<OfficeNotice, String> {

    @Query("SELECT n FROM OfficeNotice n WHERE n.office IS NULL OR n.office.id = :officeId ORDER BY n.publishedAt DESC")
    Page<OfficeNotice> findGlobalAndOfficeNotices(@Param("officeId") String officeId, Pageable pageable);

    Page<OfficeNotice> findAllByOrderByPublishedAtDesc(Pageable pageable);
}
