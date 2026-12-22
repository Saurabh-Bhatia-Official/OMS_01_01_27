package com.oms.app.repository;

import com.oms.app.model.RolePermission;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface RolePermissionRepository extends JpaRepository<RolePermission, String> {
    List<RolePermission> findByRoleNameIgnoreCaseOrderByModuleNameAsc(String roleName);
    Optional<RolePermission> findByRoleNameIgnoreCaseAndModuleNameIgnoreCase(String roleName, String moduleName);
    List<RolePermission> findAllByOrderByRoleNameAscModuleNameAsc();
}
