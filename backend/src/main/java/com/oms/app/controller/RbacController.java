package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.RolePermissionDto;
import com.oms.app.dto.ModuleDtos.SaveRolePermissionsRequest;
import com.oms.app.dto.UserResponse;
import com.oms.app.service.RbacService;
import com.oms.app.service.RbacService.RoleSummaryDto;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/rbac")
public class RbacController {

    private final RbacService rbacService;

    public RbacController(RbacService rbacService) {
        this.rbacService = rbacService;
    }

    public record CreateRoleRequest(
            @NotBlank(message = "Role name is required") String roleName,
            String description
    ) {}

    public record AssignRoleRequest(
            @NotBlank(message = "Role name is required") String roleName
    ) {}

    @GetMapping("/modules")
    public ResponseEntity<ApiResponse<List<String>>> listModules() {
        return ResponseEntity.ok(ApiResponse.ok(RbacService.MODULES));
    }

    @GetMapping("/roles")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<RoleSummaryDto>>> listRoles() {
        return ResponseEntity.ok(ApiResponse.ok(rbacService.listRoles()));
    }

    @PostMapping("/roles")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<RoleSummaryDto>> createRole(
            @Valid @RequestBody CreateRoleRequest req,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Role created",
                        rbacService.createRole(req.roleName(), req.description(), authentication.getName())));
    }

    @DeleteMapping("/roles/{roleId}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteRole(
            @PathVariable String roleId,
            Authentication authentication) {
        rbacService.deleteRole(roleId, authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("Role deleted", null));
    }

    @PutMapping("/users/{userId}/role")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<UserResponse>> assignRole(
            @PathVariable String userId,
            @Valid @RequestBody AssignRoleRequest req,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok("Role assigned to user",
                rbacService.assignRoleToUser(userId, req.roleName(), authentication.getName())));
    }

    @GetMapping("/check")
    public ResponseEntity<ApiResponse<Map<String, Object>>> checkPermission(
            @RequestParam String roleName,
            @RequestParam String moduleName,
            @RequestParam(defaultValue = "VIEW") String action) {
        boolean allowed = rbacService.hasPermission(roleName, moduleName, action);
        return ResponseEntity.ok(ApiResponse.ok(Map.of(
                "roleName", roleName,
                "moduleName", moduleName.toUpperCase(),
                "action", action.toUpperCase(),
                "allowed", allowed
        )));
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
            @Valid @RequestBody SaveRolePermissionsRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Role permissions updated",
                rbacService.saveRolePermissions(request, actor)));
    }
}
