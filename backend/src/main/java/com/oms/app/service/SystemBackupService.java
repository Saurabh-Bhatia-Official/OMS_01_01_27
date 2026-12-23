package com.oms.app.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.dto.ModuleDtos.BackupRestoreResultDto;
import com.oms.app.dto.ModuleDtos.SystemBackupDto;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;

@Service
public class SystemBackupService {

    private static final Logger log = LoggerFactory.getLogger(SystemBackupService.class);

    private final SystemBackupRepository backupRepository;
    private final OfficeRepository officeRepository;
    private final UserRepository userRepository;
    private final EmployeeRepository employeeRepository;
    private final OrganizationSettingsRepository settingsRepository;
    private final HolidayRepository holidayRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeNoticeRepository noticeRepository;
    private final UptimeCheckRepository uptimeCheckRepository;
    private final JdbcTemplate jdbcTemplate;
    private final AuditService auditService;
    private final ObjectMapper objectMapper;

    public SystemBackupService(
            SystemBackupRepository backupRepository,
            OfficeRepository officeRepository,
            UserRepository userRepository,
            EmployeeRepository employeeRepository,
            OrganizationSettingsRepository settingsRepository,
            HolidayRepository holidayRepository,
            OfficeTaskRepository taskRepository,
            OfficeNoticeRepository noticeRepository,
            UptimeCheckRepository uptimeCheckRepository,
            JdbcTemplate jdbcTemplate,
            AuditService auditService,
            ObjectMapper objectMapper) {
        this.backupRepository = backupRepository;
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.employeeRepository = employeeRepository;
        this.settingsRepository = settingsRepository;
        this.holidayRepository = holidayRepository;
        this.taskRepository = taskRepository;
        this.noticeRepository = noticeRepository;
        this.uptimeCheckRepository = uptimeCheckRepository;
        this.jdbcTemplate = jdbcTemplate;
        this.auditService = auditService;
        this.objectMapper = objectMapper;
    }

    @Scheduled(cron = "0 0 2 * * *")
    @Transactional
    public void runDailyScheduledBackup() {
        OrganizationSettings settings = settingsRepository.findFirstByOfficeIsNull().orElse(null);
        if (settings != null && !settings.isAutoDailyBackup()) {
            return;
        }
        createBackup("SCHEDULED", "oms-scheduler");
        int retentionDays = settings != null ? settings.getBackupRetentionDays() : 30;
        purgeExpired(retentionDays);
    }

    @Scheduled(fixedDelay = 300000)
    @Transactional
    public void runScheduledHealthCheck() {
        recordUptimeCheck("DATABASE");
    }

    @Transactional
    public UptimeCheck recordUptimeCheck(String component) {
        long start = System.nanoTime();
        String status = "UP";
        String details = "SELECT 1 succeeded";
        try {
            Integer res = jdbcTemplate.queryForObject("SELECT 1", Integer.class);
            if (res == null || res != 1) {
                status = "DEGRADED";
                details = "Unexpected health query result";
            }
        } catch (Exception ex) {
            status = "DOWN";
            details = ex.getMessage() != null ? ex.getMessage() : "Connection failure";
        }
        long elapsedMs = Math.max(0, (System.nanoTime() - start) / 1_000_000L);

        UptimeCheck check = new UptimeCheck();
        check.setComponent(component != null ? component.toUpperCase(Locale.ROOT) : "DATABASE");
        check.setStatus(status);
        check.setResponseTimeMs(elapsedMs);
        check.setDetails(details.length() > 300 ? details.substring(0, 300) : details);
        return uptimeCheckRepository.save(check);
    }

    @Transactional
    public Map<String, Object> getSlaConfig() {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList("SELECT * FROM sla_configurations LIMIT 1");
        if (!rows.isEmpty()) return rows.get(0);
        String id = "sla-default";
        jdbcTemplate.update("""
                INSERT INTO sla_configurations (id, target_uptime_percent, check_interval_seconds, storage_provider, retention_days, auto_backup_enabled, alert_on_downtime)
                VALUES (?, 99.50, 300, 'POSTGRES_SNAPSHOT', 30, TRUE, TRUE)
                """, id);
        return jdbcTemplate.queryForMap("SELECT * FROM sla_configurations WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateSlaConfig(double targetUptimePercent, int checkIntervalSeconds,
                                               String storageProvider, String storageBucket,
                                               int retentionDays, boolean autoBackupEnabled,
                                               boolean alertOnDowntime, String actor) {
        Map<String, Object> cur = getSlaConfig();
        String id = String.valueOf(cur.get("id"));
        jdbcTemplate.update("""
                UPDATE sla_configurations
                SET target_uptime_percent = ?, check_interval_seconds = ?, storage_provider = ?,
                    storage_bucket = ?, retention_days = ?, auto_backup_enabled = ?,
                    alert_on_downtime = ?, updated_by = ?, updated_at = NOW()
                WHERE id = ?
                """, Math.max(50.0, Math.min(100.0, targetUptimePercent)),
                Math.max(30, checkIntervalSeconds),
                storageProvider != null && !storageProvider.isBlank() ? storageProvider.trim().toUpperCase(Locale.ROOT) : "POSTGRES_SNAPSHOT",
                storageBucket != null && !storageBucket.isBlank() ? storageBucket.trim() : null,
                Math.max(1, retentionDays), autoBackupEnabled, alertOnDowntime, actor, id);
        auditService.record(actor, "Super Admin", null, "BACKUPS", "UPDATE_SLA_CONFIG",
                "SLA_CONFIGURATION", id, "INFO", "Updated backup storage & SLA config (target=" + targetUptimePercent + "%)", null, storageProvider);
        return jdbcTemplate.queryForMap("SELECT * FROM sla_configurations WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getDowntimeHistory() {
        return jdbcTemplate.queryForList("SELECT * FROM uptime_checks WHERE UPPER(status) <> 'UP' ORDER BY checked_at DESC LIMIT 100");
    }

    @Transactional
    public Map<String, Object> getHealthReport(int days) {
        Map<String, Object> sla = new LinkedHashMap<>(getUptimeSlaReport(days));
        sla.put("slaConfig", getSlaConfig());
        sla.put("totalBackups", backupRepository.count());
        sla.put("downtimeEvents", getDowntimeHistory());
        return sla;
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getUptimeSlaReport(int days) {
        int safeDays = Math.max(1, Math.min(365, days));
        Instant since = Instant.now().minus(safeDays, ChronoUnit.DAYS);
        long total = uptimeCheckRepository.countByCheckedAtAfter(since);
        long up = uptimeCheckRepository.countByCheckedAtAfterAndStatusIgnoreCase(since, "UP");
        double pct = total == 0 ? 100.0 : Math.round((up * 10000.0) / total) / 100.0;
        List<UptimeCheck> recent = uptimeCheckRepository.findAllByOrderByCheckedAtDesc(PageRequest.of(0, 20)).getContent();
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("periodDays", safeDays);
        res.put("totalChecks", total);
        res.put("successfulChecks", up);
        res.put("uptimePercent", total == 0 ? null : pct);
        res.put("slaTargetPercent", 99.5);
        res.put("recentChecks", recent);
        return res;
    }

    @Transactional(readOnly = true)
    public List<SystemBackupDto> listBackups() {
        return backupRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 30))
                .getContent().stream().map(SystemBackupDto::from).toList();
    }

    @Transactional(readOnly = true)
    public Map<String, Object> verifyBackupIntegrity(String backupId) {
        SystemBackup backup = backupRepository.findById(backupId)
                .orElseThrow(() -> new ResourceNotFoundException("Backup not found: " + backupId));
        String recomputed = sha256(backup.getSnapshotJson().getBytes(StandardCharsets.UTF_8));
        boolean valid = recomputed.equalsIgnoreCase(backup.getChecksum());
        return Map.of(
                "backupId", backup.getId(),
                "backupName", backup.getBackupName(),
                "integrityValid", valid,
                "storedChecksum", backup.getChecksum(),
                "computedChecksum", recomputed
        );
    }

    @Transactional
    public SystemBackupDto createBackup(String type, String actor) {
        OrganizationSettings settings = settingsRepository.findFirstByOfficeIsNull().orElse(null);
        int retentionDays = settings != null ? settings.getBackupRetentionDays() : 30;

        List<Office> offices = officeRepository.findAll();
        List<Employee> employees = employeeRepository.findAll();
        List<Holiday> holidays = holidayRepository.findAll();
        List<OfficeTask> tasks = taskRepository.findAll();
        List<OfficeNotice> notices = noticeRepository.findAll();
        long usersCount = userRepository.count();

        int totalRecords = (int) (offices.size() + usersCount + employees.size() + holidays.size() + tasks.size() + notices.size());

        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("capturedAt", Instant.now().toString());
        snapshot.put("counts", Map.of(
                "offices", offices.size(),
                "users", usersCount,
                "employees", employees.size(),
                "holidays", holidays.size(),
                "tasks", tasks.size(),
                "notices", notices.size()
        ));
        if (settings != null) {
            Map<String, Object> orgCfg = new LinkedHashMap<>();
            orgCfg.put("organizationName", settings.getOrganizationName());
            orgCfg.put("workingDays", settings.getWorkingDays());
            orgCfg.put("weekendDays", settings.getWeekendDays());
            orgCfg.put("defaultShiftStart", settings.getDefaultShiftStart());
            orgCfg.put("defaultShiftEnd", settings.getDefaultShiftEnd());
            orgCfg.put("gracePeriodMinutes", settings.getGracePeriodMinutes());
            orgCfg.put("halfDayThresholdMinutes", settings.getHalfDayThresholdMinutes());
            orgCfg.put("defaultCasualLeaves", settings.getDefaultCasualLeaves());
            orgCfg.put("defaultSickLeaves", settings.getDefaultSickLeaves());
            orgCfg.put("timezone", settings.getTimezone());
            orgCfg.put("backupRetentionDays", settings.getBackupRetentionDays());
            snapshot.put("organizationSettings", orgCfg);
        }
        snapshot.put("holidayRows", holidays.stream().map(h -> Map.of(
                "id", h.getId(), "holidayDate", String.valueOf(h.getHolidayDate()),
                "name", h.getName(), "holidayType", h.getHolidayType(), "optional", h.isOptional())).toList());
        snapshot.put("officeIds", offices.stream().map(Office::getId).toList());
        snapshot.put("employeeCodes", employees.stream().map(Employee::getEmployeeCode).toList());
        snapshot.put("noticeTitles", notices.stream().map(OfficeNotice::getTitle).toList());

        String json;
        try {
            json = objectMapper.writeValueAsString(snapshot);
        } catch (Exception ex) {
            throw new IllegalStateException("Failed to serialize backup snapshot", ex);
        }
        byte[] bytes = json.getBytes(StandardCharsets.UTF_8);

        SystemBackup backup = new SystemBackup();
        backup.setBackupName("OMS-" + type + "-" + Instant.now().toEpochMilli());
        backup.setBackupType(type);
        backup.setRecordCount(totalRecords);
        backup.setSizeBytes(bytes.length);
        backup.setChecksum(sha256(bytes));
        backup.setSnapshotJson(json);
        backup.setStatus("COMPLETED");
        backup.setCreatedBy(actor);
        backup.setRetentionDays(retentionDays);

        SystemBackup saved = backupRepository.save(backup);
        auditService.record(actor, "Super Admin", null, "BACKUPS", "CREATE_BACKUP",
                "SYSTEM_BACKUP", saved.getId(), "INFO",
                "Created " + type + " backup " + saved.getBackupName() + " (" + totalRecords + " records)", null, saved.getChecksum());
        log.info("Created {} system backup {} ({} records)", type, saved.getBackupName(), totalRecords);
        return SystemBackupDto.from(saved);
    }

    @Transactional
    @SuppressWarnings("unchecked")
    public BackupRestoreResultDto restoreBackup(String backupId, String actor) {
        SystemBackup backup = backupRepository.findById(backupId)
                .orElseThrow(() -> new ResourceNotFoundException("Backup not found: " + backupId));
        String recomputed = sha256(backup.getSnapshotJson().getBytes(StandardCharsets.UTF_8));
        if (!recomputed.equalsIgnoreCase(backup.getChecksum())) {
            throw new BadRequestException("Backup checksum mismatch. Snapshot may be corrupted.");
        }
        try {
            Map<String, Object> parsed = objectMapper.readValue(backup.getSnapshotJson(), Map.class);
            if (parsed.get("organizationSettings") instanceof Map<?, ?> cfgMap) {
                OrganizationSettings settings = settingsRepository.findFirstByOfficeIsNull()
                        .orElseGet(OrganizationSettings::new);
                if (cfgMap.get("organizationName") != null) settings.setOrganizationName(String.valueOf(cfgMap.get("organizationName")));
                if (cfgMap.get("workingDays") != null) settings.setWorkingDays(String.valueOf(cfgMap.get("workingDays")));
                if (cfgMap.get("weekendDays") != null) settings.setWeekendDays(String.valueOf(cfgMap.get("weekendDays")));
                if (cfgMap.get("defaultShiftStart") != null) settings.setDefaultShiftStart(String.valueOf(cfgMap.get("defaultShiftStart")));
                if (cfgMap.get("defaultShiftEnd") != null) settings.setDefaultShiftEnd(String.valueOf(cfgMap.get("defaultShiftEnd")));
                if (cfgMap.get("timezone") != null) settings.setTimezone(String.valueOf(cfgMap.get("timezone")));
                if (cfgMap.get("gracePeriodMinutes") instanceof Number n) settings.setGracePeriodMinutes(n.intValue());
                if (cfgMap.get("halfDayThresholdMinutes") instanceof Number n) settings.setHalfDayThresholdMinutes(n.intValue());
                if (cfgMap.get("defaultCasualLeaves") instanceof Number n) settings.setDefaultCasualLeaves(n.intValue());
                if (cfgMap.get("defaultSickLeaves") instanceof Number n) settings.setDefaultSickLeaves(n.intValue());
                if (cfgMap.get("backupRetentionDays") instanceof Number n) settings.setBackupRetentionDays(n.intValue());
                settings.setUpdatedBy(actor);
                settingsRepository.save(settings);
            }
        } catch (Exception ex) {
            log.warn("Backup {} snapshot metadata parse warning: {}", backupId, ex.getMessage());
        }
        auditService.record(actor, "Super Admin", null, "BACKUPS", "RESTORE_BACKUP",
                "SYSTEM_BACKUP", backup.getId(), "CRITICAL",
                "Restored configuration snapshot " + backup.getBackupName(), null, backup.getId());
        return new BackupRestoreResultDto(backup.getId(), backup.getBackupName(), "RESTORED", backup.getRecordCount(), Instant.now());
    }

    @Transactional
    public long purgeExpired(int retentionDays) {
        Instant cutoff = Instant.now().minus(Math.max(1, retentionDays), ChronoUnit.DAYS);
        return backupRepository.deleteByCreatedAtBefore(cutoff);
    }

    private String sha256(byte[] input) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(md.digest(input));
        } catch (Exception e) {
            return "sha256-unavailable";
        }
    }
}
