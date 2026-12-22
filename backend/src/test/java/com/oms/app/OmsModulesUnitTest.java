package com.oms.app;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import com.oms.app.service.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class OmsModulesUnitTest {

    @Mock private AttendanceRecordRepository attendanceRepository;
    @Mock private LeaveRequestRepository leaveRepository;
    @Mock private LeaveTypeRepository leaveTypeRepository;
    @Mock private OfficeTaskRepository taskRepository;
    @Mock private TaskHistoryRepository taskHistoryRepository;
    @Mock private OfficeMeetingRepository meetingRepository;
    @Mock private MeetingRoomRepository meetingRoomRepository;
    @Mock private OfficeNoticeRepository noticeRepository;
    @Mock private UserRepository userRepository;
    @Mock private OfficeRepository officeRepository;
    @Mock private EmployeeRepository employeeRepository;
    @Mock private ShiftRosterRepository shiftRosterRepository;
    @Mock private OfflineSyncLogRepository offlineSyncLogRepository;
    @Mock private AppNotificationRepository notificationRepository;
    @Mock private CloudinaryService cloudinaryService;
    @Mock private ActivityService activityService;
    @Mock private WorkspaceConfigService workspaceConfigService;
    @Mock private NotificationService notificationService;
    @Mock private AuditService auditService;
    @Mock private RolePermissionRepository rolePermissionRepository;
    @Mock private RbacRoleRepository rbacRoleRepository;
    @Mock private OfficeGeofenceRepository geofenceRepository;
    @Mock private BiometricDeviceRepository biometricDeviceRepository;
    @Mock private BiometricLogRepository biometricLogRepository;
    @Mock private WorkModePolicyRepository workModePolicyRepository;
    @Mock private RemoteWorkRequestRepository remoteWorkRepository;
    @Mock private LeavePolicyRepository leavePolicyRepository;
    @Mock private LeaveAccrualRepository leaveAccrualRepository;
    @Mock private SystemBackupRepository backupRepository;
    @Mock private OrganizationSettingsRepository settingsRepository;
    @Mock private HolidayRepository holidayRepository;
    @Mock private UptimeCheckRepository uptimeCheckRepository;
    @Mock private JdbcTemplate jdbcTemplate;
    @Mock private AuditLogRepository auditLogRepository;

    private OfficeOpsService officeOpsService() {
        return new OfficeOpsService(
                attendanceRepository, leaveRepository, leaveTypeRepository, taskRepository,
                taskHistoryRepository, meetingRepository, meetingRoomRepository, noticeRepository,
                userRepository, officeRepository, employeeRepository, shiftRosterRepository,
                offlineSyncLogRepository, notificationRepository, cloudinaryService, activityService,
                workspaceConfigService, notificationService, auditService);
    }

    @Test
    void applyLeave_overlappingDates_throwsDuplicate() {
        User u = new User(); u.setId("u1"); u.setUsername("alice"); u.setFullName("Alice");
        Office o = new Office(); o.setId("off-1"); o.setName("HQ");
        when(userRepository.findByUsernameOrEmailIgnoreCase("alice")).thenReturn(Optional.of(u));
        when(officeRepository.findById("off-1")).thenReturn(Optional.of(o));
        when(leaveRepository.countOverlappingLeaves(eq("u1"), any(), any())).thenReturn(1L);

        LeaveRequestCreate req = new LeaveRequestCreate(
                "off-1", "Casual Leave", LocalDate.now(), LocalDate.now().plusDays(1), "Family event");
        assertThrows(DuplicateResourceException.class, () -> officeOpsService().applyLeave("alice", req));
    }

    @Test
    void applyLeave_exceedsBalance_throwsBadRequest() {
        User u = new User(); u.setId("u1"); u.setUsername("alice"); u.setFullName("Alice");
        Office o = new Office(); o.setId("off-1"); o.setName("HQ");
        OrganizationSettings s = new OrganizationSettings(); s.setDefaultCasualLeaves(5);
        when(userRepository.findByUsernameOrEmailIgnoreCase("alice")).thenReturn(Optional.of(u));
        when(officeRepository.findById("off-1")).thenReturn(Optional.of(o));
        when(leaveRepository.countOverlappingLeaves(eq("u1"), any(), any())).thenReturn(0L);
        when(workspaceConfigService.calculateWorkingLeaveDays(eq("off-1"), any(), any())).thenReturn(3);
        when(workspaceConfigService.getOrCreateSettings("off-1")).thenReturn(s);
        when(leaveRepository.sumUsedDaysByUserAndType("u1", "Casual Leave")).thenReturn(4);

        LeaveRequestCreate req = new LeaveRequestCreate(
                "off-1", "Casual Leave", LocalDate.now(), LocalDate.now().plusDays(2), "Trip");
        assertThrows(BadRequestException.class, () -> officeOpsService().applyLeave("alice", req));
    }

    @Test
    void createMeeting_overlappingRoomSlot_throwsConflict() {
        Office o = new Office(); o.setId("off-1"); o.setName("HQ");
        OfficeMeeting existing = new OfficeMeeting();
        existing.setId("mtg-1");
        existing.setOffice(o);
        existing.setRoomId("rm-1");
        existing.setStartTime("10:00");
        existing.setEndTime("11:00");
        existing.setStatus("Scheduled");
        existing.setMeetingDate(LocalDate.now());

        when(officeRepository.findById("off-1")).thenReturn(Optional.of(o));
        when(meetingRepository.findByOfficeIdAndMeetingDateAndStatusNotIgnoreCase(eq("off-1"), any(), eq("Cancelled")))
                .thenReturn(List.of(existing));

        MeetingCreateRequest req = new MeetingCreateRequest(
                "off-1", "Conflict Mtg", "10:30 - 11:30", "Boardroom", LocalDate.now(),
                false, "In-Person", null, null, 4, 15, "rm-1", "10:30", "11:30", "Scheduled");
        assertThrows(DuplicateResourceException.class, () -> officeOpsService().createMeeting(req, "alice"));
    }

    @Test
    void syncOfflinePunches_duplicateClientPunchId_isSkippedIdempotently() {
        User u = new User(); u.setId("u1"); u.setUsername("alice"); u.setFullName("Alice");
        AttendanceRecord existing = new AttendanceRecord(); existing.setId("att-1"); existing.setClientPunchId("p-1");
        when(userRepository.findByUsernameOrEmailIgnoreCase("alice")).thenReturn(Optional.of(u));
        when(attendanceRepository.findByUserIdAndClientPunchId("u1", "p-1")).thenReturn(Optional.of(existing));
        when(offlineSyncLogRepository.save(any())).thenAnswer(inv -> {
            OfflineSyncLog l = inv.getArgument(0);
            l.setId("syn-1");
            return l;
        });

        OfflineSyncResultDto res = officeOpsService().syncOfflinePunches("alice",
                new OfflineSyncRequest("dev-1", List.of(new OfflinePunchItem("p-1", "off-1", "CHECK_IN", LocalDate.now(), Instant.now()))));
        assertEquals(0, res.syncedCount());
        assertEquals(1, res.skippedCount());
        assertEquals(0, res.conflictCount());
    }

    @Test
    void rbacDeleteSystemRole_throwsBadRequest() {
        RbacService rbac = new RbacService(rolePermissionRepository, rbacRoleRepository, userRepository, auditService);
        RbacRole sys = new RbacRole(); sys.setId("r1"); sys.setRoleName("Super Admin"); sys.setSystem(true);
        when(rbacRoleRepository.findById("r1")).thenReturn(Optional.of(sys));

        assertThrows(BadRequestException.class, () -> rbac.deleteRole("r1", "superadmin"));
    }

    @Test
    void rbacHasPermission_evaluatesModuleAction() {
        RbacService rbac = new RbacService(rolePermissionRepository, rbacRoleRepository, userRepository, auditService);
        RolePermission perm = new RolePermission();
        perm.setRoleName("Manager"); perm.setModuleName("LEAVES"); perm.setCanApprove(true); perm.setCanDelete(false);
        when(rolePermissionRepository.findByRoleNameIgnoreCaseAndModuleNameIgnoreCase("Manager", "LEAVES"))
                .thenReturn(Optional.of(perm));

        assertTrue(rbac.hasPermission("Super Admin", "BACKUPS", "DELETE"));
        assertTrue(rbac.hasPermission("Manager", "LEAVES", "APPROVE"));
        assertFalse(rbac.hasPermission("Manager", "LEAVES", "DELETE"));
    }

    @Test
    void geofenceVerifyLocation_detectsInsideAndOutside() {
        WorkforcePolicyService svc = new WorkforcePolicyService(
                geofenceRepository, biometricDeviceRepository, biometricLogRepository,
                workModePolicyRepository, remoteWorkRepository, leavePolicyRepository,
                leaveAccrualRepository, attendanceRepository, officeRepository, userRepository,
                workspaceConfigService, auditService);
        OfficeGeofence fence = new OfficeGeofence();
        fence.setName("HQ Gate");
        fence.setLatitude(12.9716);
        fence.setLongitude(77.5946);
        fence.setRadiusMeters(150);
        when(geofenceRepository.findByOfficeIdAndActiveTrue("off-1")).thenReturn(List.of(fence));

        Map<String, Object> inside = svc.verifyLocation("off-1", 12.9717, 77.5947);
        assertTrue(Boolean.TRUE.equals(inside.get("withinGeofence")));

        Map<String, Object> outside = svc.verifyLocation("off-1", 12.9800, 77.6000);
        assertFalse(Boolean.TRUE.equals(outside.get("withinGeofence")));
    }

    @Test
    void backupRestore_checksumMismatch_throwsBadRequest() {
        SystemBackupService svc = new SystemBackupService(
                backupRepository, officeRepository, userRepository, employeeRepository,
                settingsRepository, holidayRepository, taskRepository, noticeRepository,
                uptimeCheckRepository, jdbcTemplate, auditService, new ObjectMapper());
        SystemBackup corrupted = new SystemBackup();
        corrupted.setId("bkp-1");
        corrupted.setSnapshotJson("{\"tampered\":true}");
        corrupted.setChecksum("deadbeef");
        when(backupRepository.findById("bkp-1")).thenReturn(Optional.of(corrupted));

        assertThrows(BadRequestException.class, () -> svc.restoreBackup("bkp-1", "superadmin"));
    }

    @Test
    void auditExportCsv_producesCsvHeaderAndEscapedRow() {
        AuditService svc = new AuditService(auditLogRepository);
        AuditLog log = new AuditLog();
        log.setActorUsername("superadmin");
        log.setModuleName("RBAC");
        log.setAction("UPDATE_PERMISSIONS");
        log.setSeverity("WARNING");
        log.setSummary("Updated \"Manager\" permissions");
        when(auditLogRepository.searchLogs(any(), any(), any(), any(), any(), any(), any(), any()))
                .thenReturn(new org.springframework.data.domain.PageImpl<>(List.of(log)));

        String csv = new String(svc.exportCsv("RBAC", null, null, null), StandardCharsets.UTF_8);
        assertTrue(csv.startsWith("Timestamp,Actor,Role,OfficeId,Module,Action,Severity"));
        assertTrue(csv.contains("\"Updated \"\"Manager\"\" permissions\""));
    }
}
