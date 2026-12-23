package com.oms.app.service;

import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.*;
import java.util.*;

@Service
public class WorkforcePolicyService {

    private final OfficeGeofenceRepository geofenceRepository;
    private final BiometricDeviceRepository biometricDeviceRepository;
    private final BiometricLogRepository biometricLogRepository;
    private final WorkModePolicyRepository workModePolicyRepository;
    private final RemoteWorkRequestRepository remoteWorkRepository;
    private final LeavePolicyRepository leavePolicyRepository;
    private final LeaveAccrualRepository leaveAccrualRepository;
    private final AttendanceRecordRepository attendanceRepository;
    private final OfficeRepository officeRepository;
    private final UserRepository userRepository;
    private final WorkspaceConfigService workspaceConfigService;
    private final AuditService auditService;

    public WorkforcePolicyService(
            OfficeGeofenceRepository geofenceRepository,
            BiometricDeviceRepository biometricDeviceRepository,
            BiometricLogRepository biometricLogRepository,
            WorkModePolicyRepository workModePolicyRepository,
            RemoteWorkRequestRepository remoteWorkRepository,
            LeavePolicyRepository leavePolicyRepository,
            LeaveAccrualRepository leaveAccrualRepository,
            AttendanceRecordRepository attendanceRepository,
            OfficeRepository officeRepository,
            UserRepository userRepository,
            WorkspaceConfigService workspaceConfigService,
            AuditService auditService) {
        this.geofenceRepository = geofenceRepository;
        this.biometricDeviceRepository = biometricDeviceRepository;
        this.biometricLogRepository = biometricLogRepository;
        this.workModePolicyRepository = workModePolicyRepository;
        this.remoteWorkRepository = remoteWorkRepository;
        this.leavePolicyRepository = leavePolicyRepository;
        this.leaveAccrualRepository = leaveAccrualRepository;
        this.attendanceRepository = attendanceRepository;
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.workspaceConfigService = workspaceConfigService;
        this.auditService = auditService;
    }

    // --- Module 17: Geo-Fenced & Biometric Attendance ---
    @Transactional(readOnly = true)
    public List<OfficeGeofence> listGeofences(String officeId) {
        return (officeId != null && !officeId.isBlank())
                ? geofenceRepository.findByOfficeId(officeId) : geofenceRepository.findAll();
    }

    @Transactional
    public OfficeGeofence createGeofence(String officeId, String name, double lat, double lng, int radiusMeters, boolean enforced) {
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
            throw new BadRequestException("Invalid GPS coordinates.");
        }
        Office office = officeRepository.findById(officeId)
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        OfficeGeofence g = new OfficeGeofence();
        g.setOffice(office);
        g.setName(name.trim());
        g.setLatitude(lat);
        g.setLongitude(lng);
        g.setRadiusMeters(Math.max(10, radiusMeters));
        g.setEnforced(enforced);
        OfficeGeofence saved = geofenceRepository.save(g);
        auditService.record("system", "ADMIN", officeId, "GEOFENCE", "CREATE",
                "OFFICE_GEOFENCE", saved.getId(), "INFO", "Created geofence " + saved.getName(), null, saved.getRadiusMeters() + "m");
        return saved;
    }

    @Transactional
    public OfficeGeofence updateGeofence(String id, String name, double lat, double lng, int radiusMeters, boolean enforced, boolean active, String actor) {
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
            throw new BadRequestException("Invalid GPS coordinates.");
        }
        OfficeGeofence g = geofenceRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Geofence not found: " + id));
        g.setName(name.trim());
        g.setLatitude(lat);
        g.setLongitude(lng);
        g.setRadiusMeters(Math.max(10, radiusMeters));
        g.setEnforced(enforced);
        g.setActive(active);
        OfficeGeofence saved = geofenceRepository.save(g);
        auditService.record(actor, "ADMIN", g.getOffice().getId(), "GEOFENCE", "UPDATE",
                "OFFICE_GEOFENCE", saved.getId(), "INFO", "Updated geofence " + saved.getName(), null, saved.getRadiusMeters() + "m");
        return saved;
    }

    @Transactional
    public void deleteGeofence(String id, String actor) {
        OfficeGeofence g = geofenceRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Geofence not found: " + id));
        String officeId = g.getOffice().getId();
        String name = g.getName();
        geofenceRepository.delete(g);
        auditService.record(actor, "ADMIN", officeId, "GEOFENCE", "DELETE",
                "OFFICE_GEOFENCE", id, "WARNING", "Deleted geofence " + name, name, null);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> verifyLocation(String officeId, double lat, double lng) {
        List<OfficeGeofence> fences = geofenceRepository.findByOfficeIdAndActiveTrue(officeId);
        if (fences.isEmpty()) {
            return Map.of("officeId", officeId, "geofenceConfigured", false, "withinGeofence", true, "nearestDistanceMeters", 0);
        }
        double minDist = Double.MAX_VALUE;
        boolean inside = false;
        String matchedFence = null;
        for (OfficeGeofence f : fences) {
            double dist = haversineMeters(lat, lng, f.getLatitude(), f.getLongitude());
            if (dist < minDist) minDist = dist;
            if (dist <= f.getRadiusMeters()) {
                inside = true;
                matchedFence = f.getName();
            }
        }
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("officeId", officeId);
        res.put("geofenceConfigured", true);
        res.put("withinGeofence", inside);
        res.put("matchedGeofence", matchedFence);
        res.put("nearestDistanceMeters", Math.round(minDist * 10.0) / 10.0);
        return res;
    }

    @Transactional
    public AttendanceRecord geoCheckIn(String username, String officeId, double lat, double lng) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : user.getOffice();
        if (office == null) throw new BadRequestException("No office associated with user.");

        Map<String, Object> check = verifyLocation(office.getId(), lat, lng);
        boolean inside = Boolean.TRUE.equals(check.get("withinGeofence"));
        boolean enforced = geofenceRepository.findByOfficeIdAndActiveTrue(office.getId()).stream().anyMatch(OfficeGeofence::isEnforced);
        if (enforced && !inside) {
            throw new BadRequestException("Outside office geofence (" + check.get("nearestDistanceMeters") + "m away).");
        }
        LocalDate today = LocalDate.now();
        AttendanceRecord rec = attendanceRepository.findByUserIdAndWorkDate(user.getId(), today)
                .orElseGet(() -> {
                    AttendanceRecord r = new AttendanceRecord();
                    r.setUser(user);
                    r.setOffice(office);
                    r.setWorkDate(today);
                    return r;
                });
        if (rec.getCheckInTime() != null) {
            throw new BadRequestException("Already checked in for today.");
        }
        Instant now = Instant.now();
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        ZoneId zone;
        try { zone = ZoneId.of(settings.getTimezone()); } catch (Exception ex) { zone = ZoneId.of("Asia/Kolkata"); }
        LocalTime shiftStart;
        try { shiftStart = LocalTime.parse(settings.getDefaultShiftStart()); } catch (Exception ex) { shiftStart = LocalTime.of(9, 0); }
        long minsAfter = Duration.between(ZonedDateTime.of(today, shiftStart, zone), now.atZone(zone)).toMinutes();
        int lateMinutes = (int) Math.max(0, minsAfter);
        String status = minsAfter <= settings.getGracePeriodMinutes() ? "On Time"
                : (minsAfter <= settings.getHalfDayThresholdMinutes() ? "Late" : "Half-Day");

        rec.setCheckInTime(now);
        rec.setStatus(status);
        rec.setLateMinutes(lateMinutes);
        rec.setSyncSource("GEOFENCE");
        rec.setLatitude(lat);
        rec.setLongitude(lng);
        rec.setWithinGeofence(inside);
        return attendanceRepository.save(rec);
    }

    @Transactional
    public AttendanceRecord geoCheckOut(String username, String officeId, double lat, double lng) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : user.getOffice();
        if (office == null) throw new BadRequestException("No office associated with user.");

        Map<String, Object> check = verifyLocation(office.getId(), lat, lng);
        boolean inside = Boolean.TRUE.equals(check.get("withinGeofence"));
        boolean enforced = geofenceRepository.findByOfficeIdAndActiveTrue(office.getId()).stream().anyMatch(OfficeGeofence::isEnforced);
        if (enforced && !inside) {
            throw new BadRequestException("Outside office geofence (" + check.get("nearestDistanceMeters") + "m away) for check-out.");
        }
        LocalDate today = LocalDate.now();
        AttendanceRecord rec = attendanceRepository.findByUserIdAndWorkDate(user.getId(), today)
                .orElseThrow(() -> new BadRequestException("Please check in before checking out."));
        if (rec.getCheckOutTime() != null) {
            throw new BadRequestException("Already checked out for today.");
        }
        Instant now = Instant.now();
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        ZoneId zone;
        try { zone = ZoneId.of(settings.getTimezone()); } catch (Exception ex) { zone = ZoneId.of("Asia/Kolkata"); }
        LocalTime shiftEnd;
        try { shiftEnd = LocalTime.parse(settings.getDefaultShiftEnd()); } catch (Exception ex) { shiftEnd = LocalTime.of(17, 30); }
        long minsBeforeEnd = Duration.between(now.atZone(zone), ZonedDateTime.of(today, shiftEnd, zone)).toMinutes();
        int earlyMins = (int) Math.max(0, minsBeforeEnd);

        rec.setCheckOutTime(now);
        rec.setWorkMinutes(rec.getCheckInTime() != null ? (int) Math.max(0, Duration.between(rec.getCheckInTime(), now).toMinutes()) : 0);
        rec.setEarlyDepartureMinutes(earlyMins);
        rec.setCheckOutLatitude(lat);
        rec.setCheckOutLongitude(lng);
        rec.setCheckOutWithinGeofence(inside);
        return attendanceRepository.save(rec);
    }

    @Transactional
    public Map<String, Object> triggerBiometricDeviceSync(String deviceId, String actor) {
        BiometricDevice device = biometricDeviceRepository.findById(deviceId)
                .orElseThrow(() -> new ResourceNotFoundException("Biometric device not found: " + deviceId));
        if (device.getEndpointUrl() == null || device.getEndpointUrl().isBlank()) {
            device.setStatus("PENDING_EXTERNAL_CONFIG");
            biometricDeviceRepository.save(device);
            return Map.of(
                    "deviceId", device.getId(),
                    "status", "PENDING_EXTERNAL_CONFIG",
                    "syncedCount", 0,
                    "message", "Device endpoint URL / vendor credentials are not configured. Live biometric hardware verification cannot proceed."
            );
        }
        device.setStatus("PENDING_EXTERNAL_CONFIG");
        biometricDeviceRepository.save(device);
        auditService.record(actor, "ADMIN", device.getOffice().getId(), "BIOMETRIC", "SYNC_REQUESTED",
                "BIOMETRIC_DEVICE", device.getId(), "INFO",
                "Biometric sync requested for " + device.getDeviceName() + " (awaiting vendor adapter credentials)", null, device.getStatus());
        return Map.of(
                "deviceId", device.getId(),
                "status", "PENDING_EXTERNAL_CONFIG",
                "syncedCount", 0,
                "message", "Vendor biometric adapter (ZKTeco/eSSL/Hikvision) credentials are required for live hardware pull."
        );
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getGeoAttendanceReport(String officeId, int days) {
        int safeDays = Math.max(1, Math.min(365, days));
        LocalDate end = LocalDate.now();
        LocalDate start = end.minusDays(safeDays - 1L);
        List<AttendanceRecord> list = attendanceRepository.findForPeriod(officeId, start, end);
        long geoCount = list.stream().filter(a -> "GEOFENCE".equalsIgnoreCase(a.getSyncSource())).count();
        long outsideFence = list.stream().filter(a -> Boolean.FALSE.equals(a.getWithinGeofence()) || Boolean.FALSE.equals(a.getCheckOutWithinGeofence())).count();
        long lateCount = list.stream().filter(a -> a.getLateMinutes() > 0).count();
        long earlyDepartures = list.stream().filter(a -> a.getEarlyDepartureMinutes() > 0).count();
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("periodDays", safeDays);
        res.put("totalRecords", list.size());
        res.put("geofenceCheckIns", geoCount);
        res.put("outsideGeofenceCount", outsideFence);
        res.put("lateArrivals", lateCount);
        res.put("earlyDepartures", earlyDepartures);
        res.put("biometricDevices", (officeId != null && !officeId.isBlank())
                ? biometricDeviceRepository.findByOfficeId(officeId).size()
                : biometricDeviceRepository.count());
        res.put("recentRecords", list.stream().limit(25).map(a -> {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", a.getId());
            m.put("workDate", String.valueOf(a.getWorkDate()));
            m.put("userName", a.getUser() != null ? a.getUser().getFullName() : "");
            m.put("officeName", a.getOffice() != null ? a.getOffice().getName() : "");
            m.put("status", a.getStatus());
            m.put("syncSource", a.getSyncSource());
            m.put("lateMinutes", a.getLateMinutes());
            m.put("earlyDepartureMinutes", a.getEarlyDepartureMinutes());
            m.put("workMinutes", a.getWorkMinutes());
            m.put("withinGeofence", a.getWithinGeofence());
            m.put("checkOutWithinGeofence", a.getCheckOutWithinGeofence());
            return m;
        }).toList());
        return res;
    }

    @Transactional(readOnly = true)
    public List<BiometricDevice> listBiometricDevices(String officeId) {
        return (officeId != null && !officeId.isBlank())
                ? biometricDeviceRepository.findByOfficeId(officeId) : biometricDeviceRepository.findAll();
    }

    @Transactional
    public BiometricDevice registerBiometricDevice(String officeId, String deviceName, String serialNumber, String vendor, String endpointUrl) {
        if (biometricDeviceRepository.existsBySerialNumberIgnoreCase(serialNumber.trim())) {
            throw new DuplicateResourceException("Biometric device serial already registered: " + serialNumber);
        }
        Office office = officeRepository.findById(officeId)
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        BiometricDevice d = new BiometricDevice();
        d.setOffice(office);
        d.setDeviceName(deviceName.trim());
        d.setSerialNumber(serialNumber.trim().toUpperCase(Locale.ROOT));
        d.setVendor(vendor.trim());
        d.setEndpointUrl(endpointUrl);
        d.setStatus(endpointUrl != null && !endpointUrl.isBlank() ? "PENDING_CREDENTIALS" : "OFFLINE");
        return biometricDeviceRepository.save(d);
    }

    @Transactional
    public BiometricLog ingestBiometricLog(String deviceId, String officeId, String employeeCode, String punchType, Instant punchTime, String verificationMode) {
        Office office = officeRepository.findById(officeId)
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        BiometricDevice device = (deviceId != null && !deviceId.isBlank())
                ? biometricDeviceRepository.findById(deviceId).orElse(null) : null;
        BiometricLog log = new BiometricLog();
        log.setDevice(device);
        log.setOffice(office);
        log.setEmployeeCode(employeeCode.trim().toUpperCase(Locale.ROOT));
        log.setPunchType(punchType != null ? punchType.trim().toUpperCase(Locale.ROOT) : "CHECK_IN");
        log.setPunchTime(punchTime != null ? punchTime : Instant.now());
        log.setVerificationMode(verificationMode != null ? verificationMode.trim().toUpperCase(Locale.ROOT) : "FINGERPRINT");
        if (device != null) {
            device.setLastSyncAt(Instant.now());
            device.setStatus("CONNECTED");
            biometricDeviceRepository.save(device);
        }
        return biometricLogRepository.save(log);
    }

    @Transactional(readOnly = true)
    public PagedResponse<BiometricLog> listBiometricLogs(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        return PagedResponse.from((officeId != null && !officeId.isBlank())
                ? biometricLogRepository.findByOfficeIdOrderByPunchTimeDesc(officeId, pageable)
                : biometricLogRepository.findAllByOrderByPunchTimeDesc(pageable));
    }

    // --- Module 18: Hybrid & Remote Work Management ---
    @Transactional(readOnly = true)
    public List<WorkModePolicy> listWorkModePolicies(String officeId) {
        return (officeId != null && !officeId.isBlank())
                ? workModePolicyRepository.findByOfficeIdOrOfficeIsNull(officeId) : workModePolicyRepository.findAll();
    }

    @Transactional
    public WorkModePolicy createWorkModePolicy(String officeId, String name, String defaultMode, int maxRemoteDays, boolean requiresApproval, String coreDays) {
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : null;
        WorkModePolicy p = new WorkModePolicy();
        p.setOffice(office);
        p.setName(name.trim());
        p.setDefaultMode(defaultMode != null ? defaultMode.trim().toUpperCase(Locale.ROOT) : "HYBRID");
        p.setMaxRemoteDaysPerWeek(Math.max(0, Math.min(7, maxRemoteDays)));
        p.setRequiresApproval(requiresApproval);
        p.setCoreOfficeDays(coreDays);
        return workModePolicyRepository.save(p);
    }

    @Transactional
    public RemoteWorkRequest submitRemoteWork(String username, String officeId, String workMode, LocalDate startDate, LocalDate endDate, String reason) {
        if (endDate.isBefore(startDate)) throw new BadRequestException("End date cannot be before start date.");
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : user.getOffice();
        if (office == null) throw new BadRequestException("Office ID is required.");
        if (remoteWorkRepository.countOverlapping(user.getId(), startDate, endDate) > 0) {
            throw new DuplicateResourceException("You already have a remote work request overlapping these dates.");
        }
        int days = workspaceConfigService.calculateWorkingLeaveDays(office.getId(), startDate, endDate);
        RemoteWorkRequest req = new RemoteWorkRequest();
        req.setUser(user);
        req.setOffice(office);
        req.setWorkMode(workMode != null ? workMode.trim().toUpperCase(Locale.ROOT) : "REMOTE");
        req.setStartDate(startDate);
        req.setEndDate(endDate);
        req.setDaysCount(days);
        req.setReason(reason.trim());
        req.setStatus("Pending");
        return remoteWorkRepository.save(req);
    }

    @Transactional
    public RemoteWorkRequest reviewRemoteWork(String id, String status, String remarks, String actor) {
        RemoteWorkRequest req = remoteWorkRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Remote work request not found: " + id));
        String normalized = "approved".equalsIgnoreCase(status) ? "Approved"
                : ("rejected".equalsIgnoreCase(status) ? "Rejected" : "Pending");
        req.setStatus(normalized);
        req.setReviewedBy(actor);
        req.setReviewerRemarks(remarks);
        req.setReviewedAt(Instant.now());
        return remoteWorkRepository.save(req);
    }

    @Transactional(readOnly = true)
    public PagedResponse<RemoteWorkRequest> listRemoteWork(String username, boolean all, String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (all) {
            return PagedResponse.from((officeId != null && !officeId.isBlank())
                    ? remoteWorkRepository.findByOfficeIdOrderByCreatedAtDesc(officeId, pageable)
                    : remoteWorkRepository.findAllByOrderByCreatedAtDesc(pageable));
        }
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        return PagedResponse.from(remoteWorkRepository.findByUserIdOrderByCreatedAtDesc(user.getId(), pageable));
    }

    // --- Module 19: Advanced Leave Policies & Accruals ---
    @Transactional(readOnly = true)
    public List<LeavePolicy> listLeavePolicies(String officeId) {
        return (officeId != null && !officeId.isBlank())
                ? leavePolicyRepository.findByOfficeIdOrOfficeIsNull(officeId) : leavePolicyRepository.findAll();
    }

    @Transactional
    public LeavePolicy createLeavePolicy(LeavePolicy input, String officeId, String actor) {
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : null;
        input.setOffice(office);
        LeavePolicy saved = leavePolicyRepository.save(input);
        auditService.record(actor, "ADMIN", officeId, "LEAVE_POLICIES", "CREATE",
                "LEAVE_POLICY", saved.getId(), "INFO", "Created leave policy " + saved.getLeaveTypeName(), null, String.valueOf(saved.getAnnualQuota()));
        return saved;
    }

    @Transactional
    public Map<String, Object> runAccrual(String policyId, String periodLabel, BigDecimal carryForwardDays, String actor) {
        LeavePolicy policy = leavePolicyRepository.findById(policyId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave policy not found: " + policyId));
        BigDecimal cfInput = carryForwardDays != null ? carryForwardDays.max(BigDecimal.ZERO) : BigDecimal.ZERO;
        BigDecimal cappedCf = cfInput.min(policy.getMaxCarryForward());

        List<User> users = userRepository.findAll().stream()
                .filter(u -> "Active".equalsIgnoreCase(u.getStatus()))
                .filter(u -> policy.getOffice() == null || (u.getOffice() != null && policy.getOffice().getId().equals(u.getOffice().getId())))
                .toList();

        int created = 0;
        int skipped = 0;
        for (User u : users) {
            if (leaveAccrualRepository.findByPolicyIdAndUserIdAndPeriodLabel(policy.getId(), u.getId(), periodLabel).isPresent()) {
                skipped++;
                continue;
            }
            Office off = u.getOffice() != null ? u.getOffice() : policy.getOffice();
            if (off == null) {
                skipped++;
                continue;
            }
            LeaveAccrual a = new LeaveAccrual();
            a.setPolicy(policy);
            a.setUser(u);
            a.setOffice(off);
            a.setPeriodLabel(periodLabel.trim());
            a.setAccruedDays(policy.getAccrualRate());
            a.setCarriedForwardDays(cappedCf);
            a.setNotes("Accrued by " + actor + " (" + policy.getAccrualFrequency() + ")");
            leaveAccrualRepository.save(a);
            created++;
        }
        return Map.of("policyId", policyId, "periodLabel", periodLabel, "accruedUsers", created, "skippedUsers", skipped);
    }

    @Transactional(readOnly = true)
    public List<LeaveAccrual> listUserAccruals(String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        return leaveAccrualRepository.findByUserIdOrderByCreatedAtDesc(user.getId());
    }

    private double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
        final double R = 6371000.0;
        double dLat = Math.toRadians(lat2 - lat1);
        double dLon = Math.toRadians(lon2 - lon1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLon / 2) * Math.sin(dLon / 2);
        return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    }
}
