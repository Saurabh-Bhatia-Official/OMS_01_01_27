package com.oms.app.dto;

import com.oms.app.model.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public final class ModuleDtos {

    private ModuleDtos() {}

    // --- Module 02 & 07: Organization Settings & Holiday Calendar ---
    public record WorkspaceSettingsRequest(
            String officeId,
            String organizationName,
            String workingDays,
            String weekendDays,
            String defaultShiftStart,
            String defaultShiftEnd,
            Integer gracePeriodMinutes,
            Integer halfDayThresholdMinutes,
            Integer defaultCasualLeaves,
            Integer defaultSickLeaves,
            String timezone,
            Integer backupRetentionDays,
            Boolean autoDailyBackup
    ) {}

    public record WorkspaceSettingsDto(
            String id,
            String officeId,
            String organizationName,
            String workingDays,
            String weekendDays,
            String defaultShiftStart,
            String defaultShiftEnd,
            int gracePeriodMinutes,
            int halfDayThresholdMinutes,
            int defaultCasualLeaves,
            int defaultSickLeaves,
            String timezone,
            int backupRetentionDays,
            boolean autoDailyBackup,
            String updatedBy,
            Instant updatedAt
    ) {
        public static WorkspaceSettingsDto from(OrganizationSettings s) {
            return new WorkspaceSettingsDto(
                    s.getId(),
                    s.getOffice() != null ? s.getOffice().getId() : null,
                    s.getOrganizationName(),
                    s.getWorkingDays(),
                    s.getWeekendDays(),
                    s.getDefaultShiftStart(),
                    s.getDefaultShiftEnd(),
                    s.getGracePeriodMinutes(),
                    s.getHalfDayThresholdMinutes(),
                    s.getDefaultCasualLeaves(),
                    s.getDefaultSickLeaves(),
                    s.getTimezone(),
                    s.getBackupRetentionDays(),
                    s.isAutoDailyBackup(),
                    s.getUpdatedBy(),
                    s.getUpdatedAt()
            );
        }
    }

    public record HolidayRequest(
            String officeId,
            @NotNull(message = "Holiday date is required")
            LocalDate holidayDate,
            @NotBlank(message = "Holiday name is required")
            String name,
            String holidayType,
            String description,
            boolean optional
    ) {}

    public record HolidayDto(
            String id,
            String officeId,
            String officeName,
            LocalDate holidayDate,
            String name,
            String holidayType,
            String description,
            boolean optional
    ) {
        public static HolidayDto from(Holiday h) {
            return new HolidayDto(
                    h.getId(),
                    h.getOffice() != null ? h.getOffice().getId() : null,
                    h.getOffice() != null ? h.getOffice().getName() : "All Offices",
                    h.getHolidayDate(),
                    h.getName(),
                    h.getHolidayType(),
                    h.getDescription(),
                    h.isOptional()
            );
        }
    }

    // --- Module 06: Shift & Roster Management ---
    public record ShiftDefinitionRequest(
            String officeId,
            @NotBlank(message = "Shift name is required")
            String name,
            String shiftType,
            @NotBlank(message = "Start time is required")
            String startTime,
            @NotBlank(message = "End time is required")
            String endTime,
            Integer gracePeriodMinutes,
            Integer halfDayThresholdMinutes,
            Boolean active
    ) {}

    public record ShiftDefinitionDto(
            String id,
            String officeId,
            String officeName,
            String name,
            String shiftType,
            String startTime,
            String endTime,
            int gracePeriodMinutes,
            int halfDayThresholdMinutes,
            boolean active
    ) {
        public static ShiftDefinitionDto from(ShiftDefinition s) {
            return new ShiftDefinitionDto(
                    s.getId(),
                    s.getOffice() != null ? s.getOffice().getId() : null,
                    s.getOffice() != null ? s.getOffice().getName() : "All Offices",
                    s.getName(),
                    s.getShiftType(),
                    s.getStartTime(),
                    s.getEndTime(),
                    s.getGracePeriodMinutes(),
                    s.getHalfDayThresholdMinutes(),
                    s.isActive()
            );
        }
    }

    public record ShiftRosterRequest(
            @NotBlank(message = "Office ID is required")
            String officeId,
            @NotBlank(message = "Employee ID is required")
            String employeeId,
            @NotBlank(message = "Shift ID is required")
            String shiftId,
            @NotNull(message = "Roster date is required")
            LocalDate rosterDate,
            String coverageStatus,
            String notes
    ) {}

    public record ShiftRosterDto(
            String id,
            String officeId,
            String officeName,
            String employeeId,
            String employeeName,
            String department,
            String shiftId,
            String shiftName,
            String shiftTime,
            LocalDate rosterDate,
            String coverageStatus,
            String notes
    ) {
        public static ShiftRosterDto from(ShiftRoster r) {
            return new ShiftRosterDto(
                    r.getId(),
                    r.getOffice().getId(),
                    r.getOffice().getName(),
                    r.getEmployee().getId(),
                    r.getEmployee().getFullName(),
                    r.getEmployee().getDepartment(),
                    r.getShift().getId(),
                    r.getShift().getName(),
                    r.getShift().getStartTime() + " - " + r.getShift().getEndTime(),
                    r.getRosterDate(),
                    r.getCoverageStatus(),
                    r.getNotes()
            );
        }
    }

    // --- Module 15: In-App Notifications & Global Search ---
    public record NotificationDto(
            String id,
            String title,
            String message,
            String category,
            boolean read,
            String referenceType,
            String referenceId,
            Instant createdAt
    ) {
        public static NotificationDto from(AppNotification n) {
            return new NotificationDto(
                    n.getId(),
                    n.getTitle(),
                    n.getMessage(),
                    n.getCategory(),
                    n.isRead(),
                    n.getReferenceType(),
                    n.getReferenceId(),
                    n.getCreatedAt()
            );
        }
    }

    public record NotificationsFeedDto(
            long unreadCount,
            List<NotificationDto> items
    ) {}

    public record SearchHitDto(
            String entityType,
            String id,
            String title,
            String subtitle,
            String status
    ) {}

    public record GlobalSearchResultDto(
            String query,
            int totalHits,
            List<SearchHitDto> hits
    ) {}

    // --- Module 16: Granular RBAC ---
    public record RolePermissionDto(
            String id,
            String roleName,
            String moduleName,
            boolean canView,
            boolean canCreate,
            boolean canEdit,
            boolean canApprove,
            boolean canDelete,
            boolean branchScoped,
            boolean custom
    ) {
        public static RolePermissionDto from(RolePermission p) {
            return new RolePermissionDto(
                    p.getId(),
                    p.getRoleName(),
                    p.getModuleName(),
                    p.isCanView(),
                    p.isCanCreate(),
                    p.isCanEdit(),
                    p.isCanApprove(),
                    p.isCanDelete(),
                    p.isBranchScoped(),
                    p.isCustom()
            );
        }
    }

    public record RolePermissionUpdateItem(
            @NotBlank String moduleName,
            boolean canView,
            boolean canCreate,
            boolean canEdit,
            boolean canApprove,
            boolean canDelete,
            boolean branchScoped
    ) {}

    public record SaveRolePermissionsRequest(
            @NotBlank String roleName,
            boolean custom,
            List<RolePermissionUpdateItem> permissions
    ) {}

    // --- Module 14: Punctuality & Leave Utilization Reports ---
    public record PunctualityReportDto(
            String period,
            long totalPunches,
            long onTimeCount,
            long lateCount,
            long halfDayCount,
            double punctualityRate
    ) {}

    public record LeaveUtilizationItem(
            String leaveType,
            long requestsCount,
            long approvedDays,
            long pendingDays
    ) {}

    public record LeaveUtilizationReportDto(
            String period,
            long totalRequests,
            long totalApprovedDays,
            List<LeaveUtilizationItem> byType
    ) {}

    // --- Module 46: System Backups & Retention ---
    public record SystemBackupDto(
            String id,
            String backupName,
            String backupType,
            int recordCount,
            long sizeBytes,
            String checksum,
            String status,
            String createdBy,
            int retentionDays,
            Instant createdAt
    ) {
        public static SystemBackupDto from(SystemBackup b) {
            return new SystemBackupDto(
                    b.getId(),
                    b.getBackupName(),
                    b.getBackupType(),
                    b.getRecordCount(),
                    b.getSizeBytes(),
                    b.getChecksum(),
                    b.getStatus(),
                    b.getCreatedBy(),
                    b.getRetentionDays(),
                    b.getCreatedAt()
            );
        }
    }

    public record BackupRestoreResultDto(
            String backupId,
            String backupName,
            String status,
            int restoredRecords,
            Instant restoredAt
    ) {}
}
