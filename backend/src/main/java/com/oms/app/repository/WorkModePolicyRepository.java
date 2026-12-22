package com.oms.app.repository;

import com.oms.app.model.WorkModePolicy;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface WorkModePolicyRepository extends JpaRepository<WorkModePolicy, String> {
    List<WorkModePolicy> findByOfficeIdOrOfficeIsNull(String officeId);
}
