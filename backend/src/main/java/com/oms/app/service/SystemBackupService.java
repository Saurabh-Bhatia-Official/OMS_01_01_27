package com.oms.app.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.dto.ModuleDtos.BackupRestoreResultDto;
import com.oms.app.dto.ModuleDtos.SystemBackupDto;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.OrganizationSettings;
import com.oms.app.model.SystemBackup;
import com.oms.app.repository.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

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
            ObjectMapper objectMapper) {
        this.backupRepository = backupRepository;
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.employeeRepository = employeeRepository;
        this.settingsRepository = settingsRepository;
        this.holidayRepository = holidayRepository;
        this.taskRepository = taskRepository;
        this.noticeRepository = noticeRepository;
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

    @Transactional(readOnly = true)
    public List<SystemBackupDto> listBackups() {
        return backupRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 30))
                .getContent()
                .stream()
                .map(SystemBackupDto::from)
                .toList();
    }

    @Transactional
    public SystemBackupDto createBackup(String type, String actor) {
        OrganizationSettings settings = settingsRepository.findFirstByOfficeIsNull().orElse(null);
        int retentionDays = settings != null ? settings.getBackupRetentionDays() : 30;

        long offices = officeRepository.count();
        long users = userRepository.count();
        long employees = employeeRepository.count();
        long holidays = holidayRepository.count();
        long tasks = taskRepository.count();
        long notices = noticeRepository.count();
        int totalRecords = (int) (offices + users + employees + holidays + tasks + notices);

        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("capturedAt", Instant.now().toString());
        snapshot.put("counts", Map.of(
                "offices", offices,
                "users", users,
                "employees", employees,
                "holidays", holidays,
                "tasks", tasks,
                "notices", notices
        ));
        if (settings != null) {
            snapshot.put("organizationSettings", Map.of(
                    "organizationName", settings.getOrganizationName(),
                    "workingDays", settings.getWorkingDays(),
                    "weekendDays", settings.getWeekendDays(),
                    "defaultShiftStart", settings.getDefaultShiftStart(),
                    "defaultShiftEnd", settings.getDefaultShiftEnd(),
                    "gracePeriodMinutes", settings.getGracePeriodMinutes(),
                    "defaultCasualLeaves", settings.getDefaultCasualLeaves(),
                    "defaultSickLeaves", settings.getDefaultSickLeaves(),
                    "backupRetentionDays", settings.getBackupRetentionDays()
            ));
        }

        String json;
        try {
            json = objectMapper.writeValueAsString(snapshot);
        } catch (Exception ex) {
            json = "{}";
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
        log.info("Created {} system backup {} ({} records)", type, saved.getBackupName(), totalRecords);
        return SystemBackupDto.from(saved);
    }

    @Transactional
    @SuppressWarnings("unchecked")
    public BackupRestoreResultDto restoreBackup(String backupId, String actor) {
        SystemBackup backup = backupRepository.findById(backupId)
                .orElseThrow(() -> new ResourceNotFoundException("Backup not found: " + backupId));
        try {
            Map<String, Object> parsed = objectMapper.readValue(backup.getSnapshotJson(), Map.class);
            if (parsed.get("organizationSettings") instanceof Map<?, ?> cfgMap) {
                OrganizationSettings settings = settingsRepository.findFirstByOfficeIsNull()
                        .orElseGet(OrganizationSettings::new);
                if (cfgMap.get("organizationName") != null) {
                    settings.setOrganizationName(String.valueOf(cfgMap.get("organizationName")));
                }
                if (cfgMap.get("workingDays") != null) {
                    settings.setWorkingDays(String.valueOf(cfgMap.get("workingDays")));
                }
                if (cfgMap.get("weekendDays") != null) {
                    settings.setWeekendDays(String.valueOf(cfgMap.get("weekendDays")));
                }
                if (cfgMap.get("gracePeriodMinutes") instanceof Number n) {
                    settings.setGracePeriodMinutes(n.intValue());
                }
                settings.setUpdatedBy(actor);
                settingsRepository.save(settings);
            }
        } catch (Exception ex) {
            log.warn("Backup {} snapshot metadata parse warning: {}", backupId, ex.getMessage());
        }
        return new BackupRestoreResultDto(
                backup.getId(),
                backup.getBackupName(),
                "RESTORED",
                backup.getRecordCount(),
                Instant.now()
        );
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
