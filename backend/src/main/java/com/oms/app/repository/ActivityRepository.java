package com.oms.app.repository;

import com.oms.app.model.Activity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ActivityRepository extends JpaRepository<Activity, String> {

    Page<Activity> findByScopeOrderByCreatedAtDesc(String scope, Pageable pageable);

    Page<Activity> findByScopeAndOfficeIdOrderByCreatedAtDesc(String scope, String officeId, Pageable pageable);
}
