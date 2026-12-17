package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.RolePermissionDto;
import com.oms.app.dto.ModuleDtos.SaveRolePermissionsRequest;
import com.oms.app.service.RbacService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/rbac")
public class RbacController {

    private final RbacService rbacService;

    public RbacController(RbacService rbacService) {
        this.rbacService = rbacService;
    }

    @GetMapping("/permissions")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<RolePermissionDto>>> listAll() {
        return ResponseEntity.ok(ApiResponse.ok(rbacService.listAllPermissions()));
    }

    @GetMapping("/permissions/{roleName}")
    public ResponseEntity<ApiResponse<List<RolePermissionDto>>> getForRole(@PathVariable String roleName) {
        return ResponseEntity.ok(ApiResponse.ok(rbacService.getPermissionsForRole(roleName)));
    }

    @PutMapping("/permissions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<RolePermissionDto>>> saveRolePermissions(
            @Valid @RequestBody SaveRolePermissionsRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Role permissions updated",
                rbacService.saveRolePermissions(request)));
    }
}
