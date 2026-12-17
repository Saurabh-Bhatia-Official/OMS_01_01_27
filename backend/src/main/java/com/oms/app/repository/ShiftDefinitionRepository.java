package com.oms.app.repository;

import com.oms.app.model.ShiftDefinition;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ShiftDefinitionRepository extends JpaRepository<ShiftDefinition, String> {

    @Query("SELECT s FROM ShiftDefinition s WHERE (:officeId IS NULL OR :officeId = '' OR s.office IS NULL OR s.office.id = :officeId) ORDER BY s.createdAt DESC")
    List<ShiftDefinition> findForOffice(@Param("officeId") String officeId);

    Optional<ShiftDefinition> findFirstByNameIgnoreCase(String name);
}
