package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.dto.UserResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.RbacRole;
import com.oms.app.model.RolePermission;
import com.oms.app.model.User;
import com.oms.app.repository.RbacRoleRepository;
import com.oms.app.repository.RolePermissionRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Service
public class RbacService {

    public static final List<String> MODULES = List.of(
            "OFFICES", "USERS", "EMPLOYEES", "ATTENDANCE", "SHIFTS",
            "LEAVES", "TASKS", "MEETINGS", "NOTICES", "DOCUMENTS",
            "REPORTS", "SETTINGS", "RBAC", "BACKUPS",
            "GEOFENCE", "REMOTE_WORK", "LEAVE_POLICIES", "PROJECTS", "TIMESHEETS",
            "ONBOARDING", "PERFORMANCE", "TRAINING", "PAYROLL", "EXPENSES",
            "ASSETS", "HELPDESK", "VISITORS", "DESK_BOOKING", "SUPPLIES",
            "FACILITIES", "SIGNATURES", "APPROVALS", "SURVEYS", "RECRUITMENT",
            "ORG_CHART", "TRAVEL_FLEET", "ALERTS", "ANALYTICS", "KPI",
            "IMPORTS", "INTEGRATIONS", "AUDIT", "SECURITY", "FORECASTING",
            "BILLING", "MULTI_COMPANY"
    );

    private final RolePermissionRepository permissionRepository;
    private final RbacRoleRepository roleRepository;
    private final UserRepository userRepository;
    private final AuditService auditService;

    public RbacService(
            RolePermissionRepository permissionRepository,
            RbacRoleRepository roleRepository,
            UserRepository userRepository,
            AuditService auditService) {
        this.permissionRepository = permissionRepository;
        this.roleRepository = roleRepository;
        this.userRepository = userRepository;
        this.auditService = auditService;
    }

    @Transactional
    public void ensureDefaultsSeeded() {
        if (roleRepository.count() == 0) {
            roleRepository.saveAll(List.of(
                    makeRole("Super Admin", "Full organization-wide administrative access", true),
                    makeRole("Office Admin", "Branch-scoped office and workforce administrator", true),
                    makeRole("Manager", "Team, attendance, leave and task approver", true),
                    makeRole("Staff", "Standard employee self-service access", true)
            ));
        }
        if (permissionRepository.count() > 0) {
            return;
        }
        List<RolePermission> seed = new ArrayList<>();
        for (String mod : MODULES) {
            seed.add(make("Super Admin", mod, true, true, true, true, true, false, false));
            boolean adminRestricted = List.of("RBAC", "BACKUPS", "SECURITY", "BILLING", "MULTI_COMPANY").contains(mod);
            seed.add(make("Office Admin", mod, true, !adminRestricted, !adminRestricted, !adminRestricted, !adminRestricted, true, false));
            boolean mgrEdit = List.of("EMPLOYEES", "ATTENDANCE", "SHIFTS", "LEAVES", "TASKS", "MEETINGS",
                    "NOTICES", "REMOTE_WORK", "PROJECTS", "TIMESHEETS", "PERFORMANCE", "HELPDESK",
                    "APPROVALS", "RECRUITMENT", "TRAVEL_FLEET").contains(mod);
            boolean mgrApprove = List.of("LEAVES", "SHIFTS", "REMOTE_WORK", "TIMESHEETS", "EXPENSES", "APPROVALS", "TRAVEL_FLEET").contains(mod);
            seed.add(make("Manager", mod, !adminRestricted, mgrEdit, mgrEdit, mgrApprove, false, true, false));
            boolean staffCreate = List.of("ATTENDANCE", "LEAVES", "TASKS", "DOCUMENTS", "REMOTE_WORK",
                    "TIMESHEETS", "EXPENSES", "HELPDESK", "DESK_BOOKING", "SUPPLIES", "SURVEYS", "TRAVEL_FLEET").contains(mod);
            boolean staffView = !List.of("OFFICES", "USERS", "RBAC", "BACKUPS", "PAYROLL", "AUDIT",
                    "SECURITY", "IMPORTS", "BILLING", "MULTI_COMPANY").contains(mod);
            seed.add(make("Staff", mod, staffView, staffCreate, staffCreate, false, false, true, false));
        }
        permissionRepository.saveAll(seed);
    }

    @Transactional
    public List<RoleSummaryDto> listRoles() {
        ensureDefaultsSeeded();
        return roleRepository.findAllByOrderBySystemDescRoleNameAsc().stream()
                .map(RoleSummaryDto::from)
                .toList();
    }

    @Transactional
    public RoleSummaryDto createRole(String roleName, String description, String actor) {
        ensureDefaultsSeeded();
        String cleanName = roleName.trim();
        if (roleRepository.existsByRoleNameIgnoreCase(cleanName)) {
            throw new DuplicateResourceException("Role already exists: " + cleanName);
        }
        RbacRole role = makeRole(cleanName, description, false);
        RbacRole saved = roleRepository.save(role);
        auditService.record(actor, "Super Admin", null, "RBAC", "CREATE_ROLE",
                "RBAC_ROLE", saved.getId(), "INFO", "Created custom role " + cleanName, null, cleanName);
        return RoleSummaryDto.from(saved);
    }

    @Transactional
    public void deleteRole(String roleId, String actor) {
        RbacRole role = roleRepository.findById(roleId)
                .orElseThrow(() -> new ResourceNotFoundException("Role not found: " + roleId));
        if (role.isSystem()) {
            throw new BadRequestException("System roles cannot be deleted.");
        }
        String name = role.getRoleName();
        roleRepository.delete(role);
        auditService.record(actor, "Super Admin", null, "RBAC", "DELETE_ROLE",
                "RBAC_ROLE", roleId, "WARNING", "Deleted custom role " + name, name, null);
    }

    @Transactional
    public UserResponse assignRoleToUser(String userId, String roleName, String actor) {
        ensureDefaultsSeeded();
        String cleanRole = roleName.trim();
        if (!roleRepository.existsByRoleNameIgnoreCase(cleanRole)) {
            throw new ResourceNotFoundException("Role not found: " + cleanRole);
        }
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + userId));
        String oldRole = user.getRole();
        user.setRole(cleanRole);
        User saved = userRepository.save(user);
        auditService.record(actor, "Super Admin",
                saved.getOffice() != null ? saved.getOffice().getId() : null,
                "RBAC", "ASSIGN_ROLE", "USER", saved.getId(), "WARNING",
                "Changed role for " + saved.getUsername() + " from " + oldRole + " to " + cleanRole,
                oldRole, cleanRole);
        return UserResponse.from(saved);
    }

    @Transactional(readOnly = true)
    public boolean hasPermission(String roleName, String moduleName, String action) {
        if ("Super Admin".equalsIgnoreCase(roleName)) {
            return true;
        }
        return permissionRepository.findByRoleNameIgnoreCaseAndModuleNameIgnoreCase(roleName, moduleName)
                .map(p -> switch (action.toUpperCase()) {
                    case "VIEW", "READ" -> p.isCanView();
                    case "CREATE", "WRITE" -> p.isCanCreate();
                    case "EDIT", "UPDATE" -> p.isCanEdit();
                    case "APPROVE" -> p.isCanApprove();
                    case "DELETE" -> p.isCanDelete();
                    default -> false;
                })
                .orElse(false);
    }

    @Transactional
    public List<RolePermissionDto> listAllPermissions() {
        ensureDefaultsSeeded();
        return permissionRepository.findAllByOrderByRoleNameAscModuleNameAsc().stream()
                .map(RolePermissionDto::from)
                .toList();
    }

    @Transactional
    public List<RolePermissionDto> getPermissionsForRole(String roleName) {
        ensureDefaultsSeeded();
        List<RolePermission> list = permissionRepository.findByRoleNameIgnoreCaseOrderByModuleNameAsc(roleName);
        if (list.isEmpty()) {
            list = permissionRepository.findByRoleNameIgnoreCaseOrderByModuleNameAsc("Staff");
        }
        return list.stream().map(RolePermissionDto::from).toList();
    }

    @Transactional
    public List<RolePermissionDto> saveRolePermissions(SaveRolePermissionsRequest req) {
        return saveRolePermissions(req, "system");
    }

    @Transactional
    public List<RolePermissionDto> saveRolePermissions(SaveRolePermissionsRequest req, String actor) {
        ensureDefaultsSeeded();
        String role = req.roleName().trim();
        if (!roleRepository.existsByRoleNameIgnoreCase(role)) {
            roleRepository.save(makeRole(role, "Custom role", false));
        }
        List<RolePermission> saved = new ArrayList<>();
        for (RolePermissionUpdateItem item : req.permissions()) {
            RolePermission perm = permissionRepository
                    .findByRoleNameIgnoreCaseAndModuleNameIgnoreCase(role, item.moduleName())
                    .orElseGet(() -> {
                        RolePermission p = new RolePermission();
                        p.setRoleName(role);
                        p.setModuleName(item.moduleName().toUpperCase());
                        return p;
                    });
            perm.setCanView(item.canView());
            perm.setCanCreate(item.canCreate());
            perm.setCanEdit(item.canEdit());
            perm.setCanApprove(item.canApprove());
            perm.setCanDelete(item.canDelete());
            perm.setBranchScoped(item.branchScoped());
            perm.setCustom(req.custom());
            saved.add(permissionRepository.save(perm));
        }
        auditService.record(actor, "Super Admin", null, "RBAC", "UPDATE_PERMISSIONS",
                "ROLE_PERMISSION", role, "WARNING",
                "Updated " + saved.size() + " module permission(s) for role " + role, null, role);
        return saved.stream().map(RolePermissionDto::from).toList();
    }

    public record RoleSummaryDto(String id, String roleName, String description, boolean system, boolean active) {
        public static RoleSummaryDto from(RbacRole r) {
            return new RoleSummaryDto(r.getId(), r.getRoleName(), r.getDescription(), r.isSystem(), r.isActive());
        }
    }

    private RbacRole makeRole(String name, String description, boolean system) {
        RbacRole r = new RbacRole();
        r.setRoleName(name);
        r.setDescription(description);
        r.setSystem(system);
        r.setActive(true);
        return r;
    }

    private RolePermission make(String role, String module, boolean view, boolean create,
                                boolean edit, boolean approve, boolean delete,
                                boolean branchScoped, boolean custom) {
        RolePermission p = new RolePermission();
        p.setRoleName(role);
        p.setModuleName(module);
        p.setCanView(view);
        p.setCanCreate(create);
        p.setCanEdit(edit);
        p.setCanApprove(approve);
        p.setCanDelete(delete);
        p.setBranchScoped(branchScoped);
        p.setCustom(custom);
        return p;
    }
}
