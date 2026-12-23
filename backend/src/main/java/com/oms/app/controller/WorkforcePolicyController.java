package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.model.*;
import com.oms.app.service.WorkforcePolicyService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class WorkforcePolicyController {

    private final WorkforcePolicyService service;

    public WorkforcePolicyController(WorkforcePolicyService service) {
        this.service = service;
    }

    public record GeofenceReq(@NotBlank String officeId, @NotBlank String name, double latitude, double longitude, int radiusMeters, boolean enforced) {}
    public record GeofenceUpdateReq(@NotBlank String name, double latitude, double longitude, int radiusMeters, boolean enforced, boolean active) {}
    public record GeoCheckInReq(String officeId, double latitude, double longitude) {}
    public record BiometricDeviceReq(@NotBlank String officeId, @NotBlank String deviceName, @NotBlank String serialNumber, @NotBlank String vendor, String endpointUrl) {}
    public record BiometricLogReq(String deviceId, @NotBlank String officeId, @NotBlank String employeeCode, String punchType, Instant punchTime, String verificationMode) {}
    public record WorkModePolicyReq(String officeId, @NotBlank String name, String defaultMode, int maxRemoteDaysPerWeek, boolean requiresApproval, String coreOfficeDays) {}
    public record RemoteWorkReq(String officeId, String workMode, @NotNull LocalDate startDate, @NotNull LocalDate endDate, @NotBlank String reason) {}
    public record LeavePolicyReq(String officeId, @NotBlank String leaveTypeName, BigDecimal annualQuota, String accrualFrequency, BigDecimal accrualRate, BigDecimal maxCarryForward, int minTenureDays, int maxConsecutiveDays, boolean encashable) {}
    public record RunAccrualReq(@NotBlank String periodLabel, BigDecimal carryForwardDays) {}

    // --- Module 17: Geofence & Biometric ---
    @GetMapping("/geofence")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listGeofences(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listGeofences(officeId).stream().map(g -> Map.<String, Object>of(
                "id", g.getId(), "officeId", g.getOffice().getId(), "name", g.getName(),
                "latitude", g.getLatitude(), "longitude", g.getLongitude(),
                "radiusMeters", g.getRadiusMeters(), "enforced", g.isEnforced(), "active", g.isActive())).toList()));
    }

    @PostMapping("/geofence")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createGeofence(@Valid @RequestBody GeofenceReq req) {
        OfficeGeofence g = service.createGeofence(req.officeId(), req.name(), req.latitude(), req.longitude(), req.radiusMeters(), req.enforced());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Geofence created", Map.of(
                "id", g.getId(), "name", g.getName(), "radiusMeters", g.getRadiusMeters(), "enforced", g.isEnforced())));
    }

    @PutMapping("/geofence/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateGeofence(
            @PathVariable String id, @Valid @RequestBody GeofenceUpdateReq req, Authentication auth) {
        OfficeGeofence g = service.updateGeofence(id, req.name(), req.latitude(), req.longitude(),
                req.radiusMeters(), req.enforced(), req.active(), auth != null ? auth.getName() : "admin");
        return ResponseEntity.ok(ApiResponse.ok("Geofence updated", Map.of(
                "id", g.getId(), "name", g.getName(), "radiusMeters", g.getRadiusMeters(), "enforced", g.isEnforced(), "active", g.isActive())));
    }

    @DeleteMapping("/geofence/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteGeofence(@PathVariable String id, Authentication auth) {
        service.deleteGeofence(id, auth != null ? auth.getName() : "admin");
        return ResponseEntity.ok(ApiResponse.ok("Geofence deleted", null));
    }

    @PostMapping("/geofence/verify")
    public ResponseEntity<ApiResponse<Map<String, Object>>> verifyLocation(@Valid @RequestBody GeoCheckInReq req) {
        return ResponseEntity.ok(ApiResponse.ok(service.verifyLocation(req.officeId(), req.latitude(), req.longitude())));
    }

    @PostMapping("/geofence/check-in")
    public ResponseEntity<ApiResponse<Map<String, Object>>> geoCheckIn(@RequestBody GeoCheckInReq req, Authentication auth) {
        AttendanceRecord r = service.geoCheckIn(auth.getName(), req.officeId(), req.latitude(), req.longitude());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Geo-fenced check-in recorded", Map.of(
                "id", r.getId(), "workDate", String.valueOf(r.getWorkDate()), "status", r.getStatus(),
                "lateMinutes", r.getLateMinutes(), "withinGeofence", Boolean.TRUE.equals(r.getWithinGeofence()),
                "syncSource", r.getSyncSource())));
    }

    @PostMapping("/geofence/check-out")
    public ResponseEntity<ApiResponse<Map<String, Object>>> geoCheckOut(@RequestBody GeoCheckInReq req, Authentication auth) {
        AttendanceRecord r = service.geoCheckOut(auth.getName(), req.officeId(), req.latitude(), req.longitude());
        return ResponseEntity.ok(ApiResponse.ok("Geo-fenced check-out recorded", Map.of(
                "id", r.getId(), "workDate", String.valueOf(r.getWorkDate()),
                "workMinutes", r.getWorkMinutes(), "earlyDepartureMinutes", r.getEarlyDepartureMinutes(),
                "checkOutWithinGeofence", Boolean.TRUE.equals(r.getCheckOutWithinGeofence()))));
    }

    @GetMapping("/geofence/attendance-report")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> attendanceReport(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "30") int days) {
        return ResponseEntity.ok(ApiResponse.ok(service.getGeoAttendanceReport(officeId, days)));
    }

    @PostMapping("/biometric/devices/{id}/sync")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> syncBiometricDevice(
            @PathVariable String id, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Biometric device sync status",
                service.triggerBiometricDeviceSync(id, auth != null ? auth.getName() : "admin")));
    }

    @GetMapping("/biometric/devices")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listDevices(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listBiometricDevices(officeId).stream().map(d -> Map.<String, Object>of(
                "id", d.getId(), "deviceName", d.getDeviceName(), "serialNumber", d.getSerialNumber(),
                "vendor", d.getVendor(), "status", d.getStatus())).toList()));
    }

    @PostMapping("/biometric/devices")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> registerDevice(@Valid @RequestBody BiometricDeviceReq req) {
        BiometricDevice d = service.registerBiometricDevice(req.officeId(), req.deviceName(), req.serialNumber(), req.vendor(), req.endpointUrl());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Biometric device registered", Map.of(
                "id", d.getId(), "serialNumber", d.getSerialNumber(), "status", d.getStatus())));
    }

    @PostMapping("/biometric/logs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> ingestLog(@Valid @RequestBody BiometricLogReq req) {
        BiometricLog l = service.ingestBiometricLog(req.deviceId(), req.officeId(), req.employeeCode(), req.punchType(), req.punchTime(), req.verificationMode());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Biometric log recorded", Map.of(
                "id", l.getId(), "employeeCode", l.getEmployeeCode(), "punchType", l.getPunchType(), "syncStatus", l.getSyncStatus())));
    }

    @GetMapping("/biometric/logs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<PagedResponse<Map<String, Object>>>> listLogs(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "30") int size) {
        var pg = service.listBiometricLogs(officeId, page, size);
        return ResponseEntity.ok(ApiResponse.ok(new PagedResponse<>(
                pg.items().stream().map(l -> Map.<String, Object>of(
                        "id", l.getId(), "employeeCode", l.getEmployeeCode(), "punchType", l.getPunchType(),
                        "punchTime", String.valueOf(l.getPunchTime()), "verificationMode", l.getVerificationMode())).toList(),
                pg.page(), pg.size(), pg.totalElements(), pg.totalPages(), pg.last())));
    }

    // --- Module 18: Hybrid & Remote Work ---
    @GetMapping("/remote-work/policies")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listPolicies(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listWorkModePolicies(officeId).stream().map(p -> Map.<String, Object>of(
                "id", p.getId(), "name", p.getName(), "defaultMode", p.getDefaultMode(),
                "maxRemoteDaysPerWeek", p.getMaxRemoteDaysPerWeek(), "requiresApproval", p.isRequiresApproval())).toList()));
    }

    @PostMapping("/remote-work/policies")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createPolicy(@Valid @RequestBody WorkModePolicyReq req) {
        WorkModePolicy p = service.createWorkModePolicy(req.officeId(), req.name(), req.defaultMode(), req.maxRemoteDaysPerWeek(), req.requiresApproval(), req.coreOfficeDays());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Work mode policy created", Map.of(
                "id", p.getId(), "name", p.getName(), "defaultMode", p.getDefaultMode())));
    }

    @PostMapping("/remote-work/requests")
    public ResponseEntity<ApiResponse<Map<String, Object>>> submitRemoteWork(@Valid @RequestBody RemoteWorkReq req, Authentication auth) {
        RemoteWorkRequest r = service.submitRemoteWork(auth.getName(), req.officeId(), req.workMode(), req.startDate(), req.endDate(), req.reason());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Remote work request submitted", Map.of(
                "id", r.getId(), "status", r.getStatus(), "daysCount", r.getDaysCount())));
    }

    @GetMapping("/remote-work/requests")
    public ResponseEntity<ApiResponse<PagedResponse<Map<String, Object>>>> listRemoteWork(
            @RequestParam(defaultValue = "false") boolean all,
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) {
        boolean includeAll = all && auth.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().contains("ADMIN") || a.getAuthority().contains("MANAGER"));
        var pg = service.listRemoteWork(auth.getName(), includeAll, officeId, page, size);
        return ResponseEntity.ok(ApiResponse.ok(new PagedResponse<>(
                pg.items().stream().map(r -> Map.<String, Object>of(
                        "id", r.getId(), "workMode", r.getWorkMode(),
                        "startDate", String.valueOf(r.getStartDate()), "endDate", String.valueOf(r.getEndDate()),
                        "daysCount", r.getDaysCount(), "status", r.getStatus(), "reason", r.getReason())).toList(),
                pg.page(), pg.size(), pg.totalElements(), pg.totalPages(), pg.last())));
    }

    @PatchMapping("/remote-work/requests/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reviewRemoteWork(
            @PathVariable String id,
            @RequestBody Map<String, String> body,
            Authentication auth) {
        RemoteWorkRequest r = service.reviewRemoteWork(id, body.getOrDefault("status", "Approved"), body.get("remarks"), auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("Remote work request updated", Map.of("id", r.getId(), "status", r.getStatus())));
    }

    // --- Module 19: Advanced Leave Policies & Accruals ---
    @GetMapping("/leave-policies")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listLeavePolicies(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listLeavePolicies(officeId).stream().map(p -> Map.<String, Object>of(
                "id", p.getId(), "leaveTypeName", p.getLeaveTypeName(), "annualQuota", p.getAnnualQuota(),
                "accrualFrequency", p.getAccrualFrequency(), "accrualRate", p.getAccrualRate(),
                "maxCarryForward", p.getMaxCarryForward(), "encashable", p.isEncashable())).toList()));
    }

    @PostMapping("/leave-policies")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createLeavePolicy(@Valid @RequestBody LeavePolicyReq req, Authentication auth) {
        LeavePolicy p = new LeavePolicy();
        p.setLeaveTypeName(req.leaveTypeName().trim());
        p.setAnnualQuota(req.annualQuota() != null ? req.annualQuota() : BigDecimal.valueOf(12));
        p.setAccrualFrequency(req.accrualFrequency() != null ? req.accrualFrequency().toUpperCase() : "MONTHLY");
        p.setAccrualRate(req.accrualRate() != null ? req.accrualRate() : BigDecimal.ONE);
        p.setMaxCarryForward(req.maxCarryForward() != null ? req.maxCarryForward() : BigDecimal.valueOf(5));
        p.setMinTenureDays(Math.max(0, req.minTenureDays()));
        p.setMaxConsecutiveDays(Math.max(1, req.maxConsecutiveDays()));
        p.setEncashable(req.encashable());
        LeavePolicy saved = service.createLeavePolicy(p, req.officeId(), auth.getName());
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Leave policy created", Map.of("id", saved.getId(), "leaveTypeName", saved.getLeaveTypeName())));
    }

    @PostMapping("/leave-policies/{id}/run-accrual")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> runAccrual(
            @PathVariable String id,
            @Valid @RequestBody RunAccrualReq req,
            Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Leave accrual executed",
                service.runAccrual(id, req.periodLabel(), req.carryForwardDays(), auth.getName())));
    }

    @GetMapping("/leave-policies/my-accruals")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> myAccruals(Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok(service.listUserAccruals(auth.getName()).stream().map(a -> Map.<String, Object>of(
                "id", a.getId(), "periodLabel", a.getPeriodLabel(), "accruedDays", a.getAccruedDays(),
                "carriedForwardDays", a.getCarriedForwardDays(), "policyName", a.getPolicy().getLeaveTypeName())).toList()));
    }
}
