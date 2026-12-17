package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.model.RolePermission;
import com.oms.app.repository.RolePermissionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Service
public class RbacService {

    public static final List<String> MODULES = List.of(
            "OFFICES", "USERS", "EMPLOYEES", "ATTENDANCE", "SHIFTS",
            "LEAVES", "TASKS", "MEETINGS", "NOTICES", "DOCUMENTS",
            "REPORTS", "SETTINGS", "RBAC", "BACKUPS"
    );

    private final RolePermissionRepository permissionRepository;

    public RbacService(RolePermissionRepository permissionRepository) {
        this.permissionRepository = permissionRepository;
    }

    @Transactional
    public void ensureDefaultsSeeded() {
        if (permissionRepository.count() > 0) {
            return;
        }
        List<RolePermission> seed = new ArrayList<>();
        for (String mod : MODULES) {
            seed.add(make("Super Admin", mod, true, true, true, true, true, false, false));
            boolean adminMgmt = !"RBAC".equals(mod) && !"BACKUPS".equals(mod);
            seed.add(make("Office Admin", mod, true, adminMgmt, adminMgmt, adminMgmt, adminMgmt, true, false));
            boolean mgrEdit = List.of("EMPLOYEES", "ATTENDANCE", "SHIFTS", "LEAVES", "TASKS", "MEETINGS", "NOTICES").contains(mod);
            seed.add(make("Manager", mod, true, mgrEdit, mgrEdit, List.of("LEAVES", "SHIFTS").contains(mod), false, true, false));
            boolean staffCreate = List.of("ATTENDANCE", "LEAVES", "TASKS", "DOCUMENTS").contains(mod);
            boolean staffView = !List.of("OFFICES", "USERS", "RBAC", "BACKUPS").contains(mod);
            seed.add(make("Staff", mod, staffView, staffCreate, staffCreate, false, false, true, false));
        }
        permissionRepository.saveAll(seed);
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
        ensureDefaultsSeeded();
        String role = req.roleName().trim();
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
        return saved.stream().map(RolePermissionDto::from).toList();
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
