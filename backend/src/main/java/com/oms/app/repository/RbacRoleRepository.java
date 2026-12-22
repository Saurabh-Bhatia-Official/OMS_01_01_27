package com.oms.app.repository;

import com.oms.app.model.RbacRole;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface RbacRoleRepository extends JpaRepository<RbacRole, String> {
    Optional<RbacRole> findByRoleNameIgnoreCase(String roleName);
    boolean existsByRoleNameIgnoreCase(String roleName);
    List<RbacRole> findAllByOrderBySystemDescRoleNameAsc();
}
