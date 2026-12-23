package com.oms.app;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.controller.SystemBackupController;
import com.oms.app.exception.BadRequestException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import com.oms.app.service.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.TestingAuthenticationToken;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class EnterpriseSevenModulesTest {

    @Mock private OfficeGeofenceRepository geofenceRepository;
    @Mock private BiometricDeviceRepository biometricDeviceRepository;
    @Mock private BiometricLogRepository biometricLogRepository;
    @Mock private WorkModePolicyRepository workModePolicyRepository;
    @Mock private RemoteWorkRequestRepository remoteWorkRepository;
    @Mock private LeavePolicyRepository leavePolicyRepository;
    @Mock private LeaveAccrualRepository leaveAccrualRepository;
    @Mock private AttendanceRecordRepository attendanceRepository;
    @Mock private OfficeRepository officeRepository;
    @Mock private UserRepository userRepository;
    @Mock private WorkspaceConfigService workspaceConfigService;
    @Mock private AuditService auditService;
    @Mock private JdbcTemplate jdbcTemplate;
    @Mock private EmployeeRepository employeeRepository;
    @Mock private LeaveRequestRepository leaveRepository;
    @Mock private OfficeTaskRepository taskRepository;
    @Mock private OfficeMeetingRepository meetingRepository;
    @Mock private NotificationService notificationService;
    @Mock private SystemBackupService systemBackupService;

    @Test
    void biometricSync_withoutVendorCredentials_reportsPendingExternalConfig() {
        WorkforcePolicyService svc = new WorkforcePolicyService(
                geofenceRepository, biometricDeviceRepository, biometricLogRepository,
                workModePolicyRepository, remoteWorkRepository, leavePolicyRepository,
                leaveAccrualRepository, attendanceRepository, officeRepository, userRepository,
                workspaceConfigService, auditService);
        Office office = new Office(); office.setId("off-1");
        BiometricDevice dev = new BiometricDevice();
        dev.setId("bio-1"); dev.setOffice(office); dev.setDeviceName("Main Lobby");
        when(biometricDeviceRepository.findById("bio-1")).thenReturn(Optional.of(dev));

        Map<String, Object> res = svc.triggerBiometricDeviceSync("bio-1", "superadmin");
        assertEquals("PENDING_EXTERNAL_CONFIG", res.get("status"));
        assertEquals(0, res.get("syncedCount"));
    }

    @Test
    void geoCheckOut_outsideEnforcedFence_throwsBadRequest() {
        WorkforcePolicyService svc = new WorkforcePolicyService(
                geofenceRepository, biometricDeviceRepository, biometricLogRepository,
                workModePolicyRepository, remoteWorkRepository, leavePolicyRepository,
                leaveAccrualRepository, attendanceRepository, officeRepository, userRepository,
                workspaceConfigService, auditService);
        Office office = new Office(); office.setId("off-1");
        User user = new User(); user.setId("u1"); user.setOffice(office);
        OfficeGeofence fence = new OfficeGeofence();
        fence.setName("HQ"); fence.setLatitude(12.9716); fence.setLongitude(77.5946);
        fence.setRadiusMeters(100); fence.setEnforced(true);

        when(userRepository.findByUsernameOrEmailIgnoreCase("alice")).thenReturn(Optional.of(user));
        when(officeRepository.findById("off-1")).thenReturn(Optional.of(office));
        when(geofenceRepository.findByOfficeIdAndActiveTrue("off-1")).thenReturn(List.of(fence));

        assertThrows(BadRequestException.class, () -> svc.geoCheckOut("alice", "off-1", 12.9900, 77.6100));
    }

    @Test
    void retryAlertLog_externalEmailChannel_staysPendingCredentials() {
        EnterpriseAnalyticsIntegrationService svc = new EnterpriseAnalyticsIntegrationService(
                jdbcTemplate, officeRepository, employeeRepository, userRepository,
                attendanceRepository, leaveRepository, taskRepository, meetingRepository,
                notificationService, auditService);
        Map<String, Object> existingLog = Map.of(
                "id", "alg-1", "channel", "EMAIL", "subject", "Test", "body", "Hello");
        when(jdbcTemplate.queryForList(contains("FROM alert_logs WHERE id = ?"), eq("alg-1")))
                .thenReturn(List.of(existingLog));
        when(jdbcTemplate.queryForMap(contains("FROM alert_logs WHERE id = ?"), eq("alg-1")))
                .thenReturn(Map.of("id", "alg-1", "delivery_status", "PENDING_CREDENTIALS", "retry_count", 1));

        Map<String, Object> res = svc.retryAlertLog("alg-1");
        assertEquals("PENDING_CREDENTIALS", res.get("delivery_status"));
        verify(jdbcTemplate).update(contains("UPDATE alert_logs"), eq("PENDING_CREDENTIALS"), anyString(), eq("alg-1"));
    }

    @Test
    void restoreBackup_withoutExplicitConfirmation_throwsBadRequest() {
        SystemBackupController controller = new SystemBackupController(systemBackupService);
        var auth = new TestingAuthenticationToken("superadmin", null, "ROLE_SUPER_ADMIN");
        assertThrows(BadRequestException.class, () -> controller.restoreBackup("bkp-1", false, auth));
        verifyNoInteractions(systemBackupService);
    }

    @Test
    void alertProviders_exposesHonestExternalConfigStatuses() {
        EnterpriseAnalyticsIntegrationService svc = new EnterpriseAnalyticsIntegrationService(
                jdbcTemplate, officeRepository, employeeRepository, userRepository,
                attendanceRepository, leaveRepository, taskRepository, meetingRepository,
                notificationService, auditService);
        List<Map<String, Object>> providers = svc.getAlertProviderStatus();
        assertEquals(4, providers.size());
        assertTrue(providers.stream().anyMatch(p -> "IN_APP".equals(p.get("channel")) && Boolean.TRUE.equals(p.get("configured"))));
        assertTrue(providers.stream().anyMatch(p -> "EMAIL".equals(p.get("channel")) && Boolean.FALSE.equals(p.get("configured"))));
    }
}
