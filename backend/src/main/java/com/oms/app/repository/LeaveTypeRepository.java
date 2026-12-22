package com.oms.app.repository;

import com.oms.app.model.LeaveType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface LeaveTypeRepository extends JpaRepository<LeaveType, String> {
    @Query("SELECT lt FROM LeaveType lt WHERE (:officeId IS NULL OR :officeId = '' OR lt.office IS NULL OR lt.office.id = :officeId) ORDER BY lt.name ASC")
    List<LeaveType> findForOfficeOrGlobal(@Param("officeId") String officeId);

    Optional<LeaveType> findFirstByNameIgnoreCase(String name);
}
