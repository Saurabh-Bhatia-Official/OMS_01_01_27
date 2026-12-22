package com.oms.app.repository;

import com.oms.app.model.LeavePolicy;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface LeavePolicyRepository extends JpaRepository<LeavePolicy, String> {
    List<LeavePolicy> findByOfficeIdOrOfficeIsNull(String officeId);
    List<LeavePolicy> findByActiveTrue();
}
