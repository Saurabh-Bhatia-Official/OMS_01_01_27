package com.oms.app.repository;

import com.oms.app.model.OfficeTask;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OfficeTaskRepository extends JpaRepository<OfficeTask, String> {

    Page<OfficeTask> findByOfficeIdOrderByCreatedAtDesc(String officeId, Pageable pageable);

    Page<OfficeTask> findAllByOrderByCreatedAtDesc(Pageable pageable);

    long countByOfficeIdAndStatusNot(String officeId, String status);
}
