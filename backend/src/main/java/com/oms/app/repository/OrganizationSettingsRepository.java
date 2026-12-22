package com.oms.app.repository;

import com.oms.app.model.OrganizationSettings;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OrganizationSettingsRepository extends JpaRepository<OrganizationSettings, String> {
    Optional<OrganizationSettings> findFirstByOfficeId(String officeId);
    Optional<OrganizationSettings> findFirstByOfficeIsNull();
}
