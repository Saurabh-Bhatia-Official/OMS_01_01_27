package com.oms.app.repository;

import com.oms.app.model.ModuleRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ModuleRecordRepository extends JpaRepository<ModuleRecord, String> {
    List<ModuleRecord> findByModuleKeyOrderByUpdatedAtDesc(String moduleKey);
    List<ModuleRecord> findByModuleKeyAndOfficeIdOrderByUpdatedAtDesc(String moduleKey, String officeId);
}
