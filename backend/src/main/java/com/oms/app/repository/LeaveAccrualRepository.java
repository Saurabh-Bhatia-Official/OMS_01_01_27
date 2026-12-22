package com.oms.app.repository;

import com.oms.app.model.LeaveAccrual;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface LeaveAccrualRepository extends JpaRepository<LeaveAccrual, String> {
    List<LeaveAccrual> findByUserIdOrderByCreatedAtDesc(String userId);
    Optional<LeaveAccrual> findByPolicyIdAndUserIdAndPeriodLabel(String policyId, String userId, String periodLabel);
}
