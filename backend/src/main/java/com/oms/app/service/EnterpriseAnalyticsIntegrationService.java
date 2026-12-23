package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Employee;
import com.oms.app.model.Office;
import com.oms.app.model.OfficeMeeting;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.*;

@Service
public class EnterpriseAnalyticsIntegrationService {

    private static final SecureRandom RANDOM = new SecureRandom();

    private final JdbcTemplate jdbc;
    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;
    private final UserRepository userRepository;
    private final AttendanceRecordRepository attendanceRepository;
    private final LeaveRequestRepository leaveRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final NotificationService notificationService;
    private final AuditService auditService;

    public EnterpriseAnalyticsIntegrationService(
            JdbcTemplate jdbc,
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            UserRepository userRepository,
            AttendanceRecordRepository attendanceRepository,
            LeaveRequestRepository leaveRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            NotificationService notificationService,
            AuditService auditService) {
        this.jdbc = jdbc;
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
        this.userRepository = userRepository;
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.notificationService = notificationService;
        this.auditService = auditService;
    }

    // --- Module 39: Automated Multi-Channel Alerts ---
    @Transactional
    public Map<String, Object> createAlertRule(String officeId, String name, String eventType, String channel,
                                               String recipientRole, String recipientAddress, String scheduleCron,
                                               Integer thresholdValue, String actor) {
        String id = "alr-" + UUID.randomUUID();
        String ch = channel != null ? channel.trim().toUpperCase(Locale.ROOT) : "IN_APP";
        jdbc.update("""
                INSERT INTO alert_rules (id, office_id, name, event_type, channel, recipient_role, recipient_address,
                    schedule_cron, threshold_value, is_enabled, created_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, TRUE, ?)
                """, id, blankToNull(officeId), name.trim(), eventType.trim().toUpperCase(Locale.ROOT),
                ch, blankToNull(recipientRole), blankToNull(recipientAddress), blankToNull(scheduleCron),
                thresholdValue, actor);
        return jdbc.queryForMap("SELECT * FROM alert_rules WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listAlertRules() {
        return jdbc.queryForList("SELECT * FROM alert_rules ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> toggleAlertRule(String ruleId, boolean enabled) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM alert_rules WHERE id = ?", ruleId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Alert rule not found: " + ruleId);
        jdbc.update("UPDATE alert_rules SET is_enabled = ?, updated_at = NOW() WHERE id = ?", enabled, ruleId);
        return jdbc.queryForMap("SELECT * FROM alert_rules WHERE id = ?", ruleId);
    }

    @Transactional
    public Map<String, Object> triggerAlert(String ruleId, String subject, String body) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM alert_rules WHERE id = ?", ruleId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Alert rule not found: " + ruleId);
        Map<String, Object> rule = rows.get(0);
        String channel = String.valueOf(rule.get("channel"));
        String recipient = rule.get("recipient_address") != null ? String.valueOf(rule.get("recipient_address"))
                : (rule.get("recipient_role") != null ? String.valueOf(rule.get("recipient_role")) : "ALL_USERS");
        String deliveryStatus;
        String error = null;
        if ("IN_APP".equalsIgnoreCase(channel)) {
            Office office = rule.get("office_id") != null
                    ? officeRepository.findById(String.valueOf(rule.get("office_id"))).orElse(null) : null;
            notificationService.notify(null, office, subject, body, "ALERT", "ALERT_RULE", ruleId);
            deliveryStatus = "SENT";
        } else {
            // External Email/SMS/Push requires configured provider credentials
            deliveryStatus = "PENDING_CREDENTIALS";
            error = "External " + channel + " provider credentials are not configured.";
        }
        String logId = "alg-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO alert_logs (id, rule_id, channel, recipient, subject, body, delivery_status, error_message)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """, logId, ruleId, channel, recipient, subject, body, deliveryStatus, error);
        return jdbc.queryForMap("SELECT * FROM alert_logs WHERE id = ?", logId);
    }

    @Transactional
    public void deleteAlertRule(String ruleId, String actor) {
        jdbc.update("DELETE FROM alert_rules WHERE id = ?", ruleId);
        auditService.record(actor, "ADMIN", null, "ALERTS", "DELETE_RULE",
                "ALERT_RULE", ruleId, "WARNING", "Deleted alert rule " + ruleId, ruleId, null);
    }

    @Transactional
    public Map<String, Object> createAlertTemplate(String officeId, String name, String eventType, String channel,
                                                   String subjectTemplate, String bodyTemplate, String actor) {
        String id = "atp-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO alert_templates (id, office_id, name, event_type, channel, subject_template, body_template, is_active, created_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, TRUE, ?)
                """, id, blankToNull(officeId), name.trim(), eventType.trim().toUpperCase(Locale.ROOT),
                channel != null ? channel.trim().toUpperCase(Locale.ROOT) : "IN_APP",
                subjectTemplate.trim(), bodyTemplate.trim(), actor);
        return jdbc.queryForMap("SELECT * FROM alert_templates WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listAlertTemplates() {
        return jdbc.queryForList("SELECT * FROM alert_templates ORDER BY created_at DESC");
    }

    @Transactional
    public void deleteAlertTemplate(String id) {
        jdbc.update("DELETE FROM alert_templates WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> retryAlertLog(String logId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM alert_logs WHERE id = ?", logId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Alert log not found: " + logId);
        Map<String, Object> log = rows.get(0);
        String channel = String.valueOf(log.get("channel"));
        String status;
        String err = null;
        if ("IN_APP".equalsIgnoreCase(channel)) {
            notificationService.notify(null, null, String.valueOf(log.get("subject")),
                    String.valueOf(log.get("body")), "ALERT", "ALERT_RETRY", logId);
            status = "SENT";
        } else {
            status = "PENDING_CREDENTIALS";
            err = "External " + channel + " provider credentials are not configured.";
        }
        jdbc.update("""
                UPDATE alert_logs
                SET delivery_status = ?, error_message = ?, retry_count = retry_count + 1, last_attempt_at = NOW()
                WHERE id = ?
                """, status, err, logId);
        return jdbc.queryForMap("SELECT * FROM alert_logs WHERE id = ?", logId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getAlertProviderStatus() {
        return List.of(
                Map.of("channel", "IN_APP", "configured", true, "status", "ACTIVE", "requiredEnv", List.of()),
                Map.of("channel", "EMAIL", "configured", false, "status", "PENDING_EXTERNAL_CONFIG",
                        "requiredEnv", List.of("SMTP_HOST", "SMTP_PORT", "SMTP_USER", "SMTP_PASSWORD")),
                Map.of("channel", "SMS", "configured", false, "status", "PENDING_EXTERNAL_CONFIG",
                        "requiredEnv", List.of("SMS_PROVIDER_SID", "SMS_PROVIDER_TOKEN", "SMS_FROM_NUMBER")),
                Map.of("channel", "PUSH", "configured", false, "status", "PENDING_EXTERNAL_CONFIG",
                        "requiredEnv", List.of("FCM_PROJECT_ID", "FCM_SERVICE_ACCOUNT_JSON"))
        );
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listAlertLogs() {
        return jdbc.queryForList("SELECT * FROM alert_logs ORDER BY sent_at DESC LIMIT 200");
    }

    // --- Module 40: Advanced Workforce Analytics ---
    @Transactional(readOnly = true)
    public Map<String, Object> getWorkforceAnalytics(String officeId, int days) {
        int safeDays = Math.max(1, Math.min(365, days));
        LocalDate end = LocalDate.now();
        LocalDate start = end.minusDays(safeDays - 1L);

        List<Employee> employees = (officeId != null && !officeId.isBlank())
                ? employeeRepository.findByOfficeId(officeId) : employeeRepository.findAll();

        Map<String, Long> deptDistribution = new LinkedHashMap<>();
        Map<String, Long> statusDistribution = new LinkedHashMap<>();
        for (Employee e : employees) {
            deptDistribution.merge(e.getDepartment(), 1L, Long::sum);
            statusDistribution.merge(e.getStatus(), 1L, Long::sum);
        }

        var attendance = attendanceRepository.findForPeriod(officeId, start, end);
        long onTime = attendance.stream().filter(a -> "On Time".equalsIgnoreCase(a.getStatus()) || "Present".equalsIgnoreCase(a.getStatus())).count();
        long late = attendance.stream().filter(a -> "Late".equalsIgnoreCase(a.getStatus())).count();
        long halfDay = attendance.stream().filter(a -> "Half-Day".equalsIgnoreCase(a.getStatus())).count();
        long onLeave = attendance.stream().filter(a -> "On Leave".equalsIgnoreCase(a.getStatus())).count();
        int totalWorkMins = attendance.stream().mapToInt(a -> Math.max(0, a.getWorkMinutes())).sum();
        double avgWorkHours = attendance.isEmpty() ? 0.0
                : Math.round((totalWorkMins / 60.0 / attendance.size()) * 100.0) / 100.0;
        long overtimeRecords = attendance.stream().filter(a -> a.getWorkMinutes() > 540).count();

        Map<String, Long> dailyTrend = new TreeMap<>();
        attendance.forEach(a -> dailyTrend.merge(String.valueOf(a.getWorkDate()), 1L, Long::sum));

        var leaves = leaveRepository.findForPeriod(officeId, start);
        long approvedLeaves = leaves.stream().filter(l -> "Approved".equalsIgnoreCase(l.getStatus())).count();
        long pendingLeaves = leaves.stream().filter(l -> "Pending".equalsIgnoreCase(l.getStatus())).count();

        var tasks = (officeId != null && !officeId.isBlank())
                ? taskRepository.findByOfficeIdOrderByCreatedAtDesc(officeId, PageRequest.of(0, 1000)).getContent()
                : taskRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 1000)).getContent();
        long completedTasks = tasks.stream().filter(t -> "Completed".equalsIgnoreCase(t.getStatus())).count();
        double productivityPct = tasks.isEmpty() ? 0.0 : Math.round((completedTasks * 1000.0) / tasks.size()) / 10.0;

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("periodDays", safeDays);
        result.put("officeId", officeId);
        result.put("totalEmployees", employees.size());
        result.put("departmentDistribution", deptDistribution);
        result.put("employeeStatusDistribution", statusDistribution);
        result.put("attendanceSummary", Map.of(
                "totalRecords", attendance.size(),
                "onTime", onTime, "late", late, "halfDay", halfDay, "onLeave", onLeave,
                "punctualityRate", attendance.isEmpty() ? 0.0 : Math.round((onTime * 1000.0) / attendance.size()) / 10.0,
                "averageWorkHours", avgWorkHours,
                "overtimeSessions", overtimeRecords
        ));
        result.put("dailyAttendanceTrend", dailyTrend);
        result.put("leaveSummary", Map.of("totalRequests", leaves.size(), "approved", approvedLeaves, "pending", pendingLeaves));
        result.put("taskProductivity", Map.of("totalTasks", tasks.size(), "completedTasks", completedTasks, "completionRate", productivityPct));
        return result;
    }

    // --- Module 41: Custom Executive KPI Dashboards ---
    @Transactional
    public Map<String, Object> createKpi(String officeId, String name, String metricKey, String category,
                                         BigDecimal targetValue, String unit, String period, boolean pinned, String actor) {
        String id = "kpi-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO kpi_definitions (id, office_id, name, metric_key, category, target_value, unit, period, is_pinned, created_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, blankToNull(officeId), name.trim(), metricKey.trim().toUpperCase(Locale.ROOT),
                category != null ? category.trim() : "Workforce",
                targetValue != null ? targetValue : BigDecimal.ZERO,
                unit != null ? unit.trim() : "%",
                period != null ? period.trim() : "This Month", pinned, actor);
        return jdbc.queryForMap("SELECT * FROM kpi_definitions WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getExecutiveKpiDashboard(String officeId) {
        List<Map<String, Object>> defs = (officeId != null && !officeId.isBlank())
                ? jdbc.queryForList("SELECT * FROM kpi_definitions WHERE office_id IS NULL OR office_id = ? ORDER BY is_pinned DESC, created_at DESC", officeId)
                : jdbc.queryForList("SELECT * FROM kpi_definitions ORDER BY is_pinned DESC, created_at DESC");

        Map<String, Object> analytics = getWorkforceAnalytics(officeId, 30);
        @SuppressWarnings("unchecked")
        Map<String, Object> att = (Map<String, Object>) analytics.get("attendanceSummary");
        @SuppressWarnings("unchecked")
        Map<String, Object> tasks = (Map<String, Object>) analytics.get("taskProductivity");

        List<Map<String, Object>> evaluated = new ArrayList<>();
        for (Map<String, Object> k : defs) {
            String key = String.valueOf(k.get("metric_key")).toUpperCase(Locale.ROOT);
            double actual = switch (key) {
                case "PUNCTUALITY_RATE" -> ((Number) att.get("punctualityRate")).doubleValue();
                case "AVG_WORK_HOURS" -> ((Number) att.get("averageWorkHours")).doubleValue();
                case "TASK_COMPLETION_RATE" -> ((Number) tasks.get("completionRate")).doubleValue();
                case "TOTAL_EMPLOYEES" -> ((Number) analytics.get("totalEmployees")).doubleValue();
                case "ACTIVE_OFFICES" -> officeRepository.countByStatus("Active");
                case "ACTIVE_USERS" -> userRepository.countByStatus("Active");
                case "PENDING_LEAVES" -> leaveRepository.countByStatusIgnoreCase("Pending");
                default -> 0.0;
            };
            double target = ((Number) k.get("target_value")).doubleValue();
            Map<String, Object> row = new LinkedHashMap<>(k);
            row.put("actualValue", actual);
            row.put("achievementPercent", target <= 0 ? null : Math.round((actual * 1000.0) / target) / 10.0);
            evaluated.add(row);
        }
        return evaluated;
    }

    @Transactional
    public void deleteKpi(String id) {
        jdbc.update("DELETE FROM kpi_definitions WHERE id = ?", id);
    }

    // --- Module 42: Bulk Data Import & Migration ---
    @Transactional
    public Map<String, Object> importEmployeesCsv(MultipartFile file, String defaultOfficeId, String actor) {
        if (file == null || file.isEmpty()) throw new BadRequestException("CSV file is empty.");
        String jobId = "imp-" + UUID.randomUUID();
        String fileName = file.getOriginalFilename() != null ? file.getOriginalFilename() : "import.csv";
        int total = 0, success = 0, failed = 0, duplicates = 0;

        jdbc.update("""
                INSERT INTO data_import_jobs (id, entity_type, file_name, total_rows, success_rows, failed_rows, duplicate_rows, status, imported_by)
                VALUES (?, 'EMPLOYEES', ?, 0, 0, 0, 0, 'RUNNING', ?)
                """, jobId, fileName, actor);

        Office fallbackOffice = (defaultOfficeId != null && !defaultOfficeId.isBlank())
                ? officeRepository.findById(defaultOfficeId).orElse(null)
                : officeRepository.findByStatusOrderByCreatedAtDesc("Active").stream().findFirst().orElse(null);

        try (BufferedReader reader = new BufferedReader(new InputStreamReader(file.getInputStream(), StandardCharsets.UTF_8))) {
            String line;
            int rowNum = 0;
            while ((line = reader.readLine()) != null) {
                rowNum++;
                if (rowNum == 1 && line.toLowerCase(Locale.ROOT).contains("employeecode")) continue;
                if (line.isBlank()) continue;
                total++;
                String[] cols = line.split(",", -1);
                if (cols.length < 6) {
                    failed++;
                    recordImportError(jobId, rowNum, line, "Expected at least 6 columns: employeeCode,fullName,designation,department,email,phone[,shift[,officeId]]");
                    continue;
                }
                String code = cols[0].trim().toUpperCase(Locale.ROOT);
                String name = cols[1].trim();
                String designation = cols[2].trim();
                String dept = cols[3].trim();
                String email = cols[4].trim().toLowerCase(Locale.ROOT);
                String phone = cols[5].trim();
                String shift = cols.length > 6 && !cols[6].isBlank() ? cols[6].trim() : "Morning (09:00 - 17:30)";
                String officeId = cols.length > 7 && !cols[7].isBlank() ? cols[7].trim() : null;

                if (code.isEmpty() || name.isEmpty() || email.isEmpty()) {
                    failed++;
                    recordImportError(jobId, rowNum, code, "employeeCode, fullName, and email are required.");
                    continue;
                }
                if (employeeRepository.existsByEmployeeCodeIgnoreCase(code) || employeeRepository.existsByEmailIgnoreCase(email)) {
                    duplicates++;
                    recordImportError(jobId, rowNum, code, "Duplicate employee code or email.");
                    continue;
                }
                Office office = officeId != null ? officeRepository.findById(officeId).orElse(fallbackOffice) : fallbackOffice;
                if (office == null) {
                    failed++;
                    recordImportError(jobId, rowNum, code, "No valid office found.");
                    continue;
                }
                Employee emp = new Employee();
                emp.setEmployeeCode(code);
                emp.setFullName(name);
                emp.setDesignation(designation);
                emp.setDepartment(dept);
                emp.setEmail(email);
                emp.setPhone(phone);
                emp.setShift(shift);
                emp.setStatus("Active");
                emp.setOffice(office);
                employeeRepository.save(emp);
                office.setEmployeeCount(office.getEmployeeCount() + 1);
                officeRepository.save(office);
                success++;
            }
        } catch (Exception ex) {
            failed++;
            recordImportError(jobId, total, "FILE", "Failed reading CSV: " + ex.getMessage());
        }

        String status = failed > 0 && success == 0 ? "FAILED" : (failed > 0 || duplicates > 0 ? "PARTIAL" : "COMPLETED");
        jdbc.update("UPDATE data_import_jobs SET total_rows = ?, success_rows = ?, failed_rows = ?, duplicate_rows = ?, status = ? WHERE id = ?",
                total, success, failed, duplicates, status, jobId);
        auditService.record(actor, "ADMIN", defaultOfficeId, "IMPORTS", "BULK_IMPORT",
                "DATA_IMPORT_JOB", jobId, "INFO", "Imported employees CSV: " + success + " ok, " + duplicates + " dup, " + failed + " failed", null, status);
        return getImportJob(jobId);
    }

    private void recordImportError(String jobId, int rowNumber, String identifier, String message) {
        jdbc.update("INSERT INTO data_import_errors (id, job_id, row_number, raw_identifier, error_message) VALUES (?, ?, ?, ?, ?)",
                "ier-" + UUID.randomUUID(), jobId, rowNumber,
                identifier != null && identifier.length() > 150 ? identifier.substring(0, 150) : identifier,
                message != null && message.length() > 400 ? message.substring(0, 400) : message);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listImportJobs() {
        return jdbc.queryForList("SELECT * FROM data_import_jobs ORDER BY created_at DESC LIMIT 50");
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getImportJob(String jobId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM data_import_jobs WHERE id = ?", jobId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Import job not found: " + jobId);
        Map<String, Object> res = new LinkedHashMap<>(rows.get(0));
        res.put("errors", jdbc.queryForList("SELECT * FROM data_import_errors WHERE job_id = ? ORDER BY row_number ASC", jobId));
        return res;
    }

    // --- Module 43: REST API Keys & Calendar Integrations ---
    @Transactional
    public Map<String, Object> createApiKey(String name, String scopes, String officeId, String actor) {
        return createApiKey(name, scopes, officeId, 60, actor);
    }

    @Transactional
    public Map<String, Object> createApiKey(String name, String scopes, String officeId, int rateLimitPerMin, String actor) {
        byte[] bytes = new byte[24];
        RANDOM.nextBytes(bytes);
        String rawKey = "oms_live_" + HexFormat.of().formatHex(bytes);
        String prefix = rawKey.substring(0, 14);
        String hash = sha256(rawKey);
        String id = "key-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO api_keys (id, name, key_prefix, key_hash, scopes, office_id, created_by, is_active, rate_limit_per_min, usage_count)
                VALUES (?, ?, ?, ?, ?, ?, ?, TRUE, ?, 0)
                """, id, name.trim(), prefix, hash,
                scopes != null && !scopes.isBlank() ? scopes.trim().toUpperCase(Locale.ROOT) : "READ",
                blankToNull(officeId), actor, Math.max(1, Math.min(10000, rateLimitPerMin)));
        auditService.record(actor, "ADMIN", officeId, "INTEGRATIONS", "CREATE_API_KEY",
                "API_KEY", id, "WARNING", "Created API key " + name + " (" + prefix + "...)", null, prefix);
        Map<String, Object> res = new LinkedHashMap<>(jdbc.queryForMap(
                "SELECT id, name, key_prefix, scopes, office_id, created_by, is_active, rate_limit_per_min, usage_count, created_at FROM api_keys WHERE id = ?", id));
        res.put("apiKey", rawKey); // shown once on creation
        return res;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listApiKeys() {
        return jdbc.queryForList("SELECT id, name, key_prefix, scopes, office_id, created_by, is_active, rate_limit_per_min, usage_count, expires_at, last_used_at, created_at FROM api_keys ORDER BY created_at DESC");
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getApiUsageSummary() {
        Map<String, Object> stats = jdbc.queryForMap("""
                SELECT COUNT(*) AS total_requests,
                       COALESCE(ROUND(AVG(response_time_ms)::numeric, 1), 0) AS avg_response_ms,
                       COALESCE(SUM(CASE WHEN status_code >= 400 THEN 1 ELSE 0 END), 0) AS error_count
                FROM api_request_logs
                """);
        Map<String, Object> res = new LinkedHashMap<>(stats);
        res.put("activeKeys", jdbc.queryForObject("SELECT COUNT(*) FROM api_keys WHERE is_active = TRUE", Long.class));
        res.put("recentLogs", jdbc.queryForList("SELECT * FROM api_request_logs ORDER BY requested_at DESC LIMIT 50"));
        return res;
    }

    @Transactional
    public void revokeApiKey(String id, String actor) {
        jdbc.update("UPDATE api_keys SET is_active = FALSE WHERE id = ?", id);
        auditService.record(actor, "ADMIN", null, "INTEGRATIONS", "REVOKE_API_KEY",
                "API_KEY", id, "WARNING", "Revoked API key " + id, "active", "revoked");
    }

    @Transactional
    public Map<String, Object> syncCalendarIntegration(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM calendar_integrations WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Calendar integration not found: " + id);
        Map<String, Object> cal = rows.get(0);
        String prov = String.valueOf(cal.get("provider"));
        String err = prov + " OAuth 2.0 credentials are not configured; cannot execute live sync.";
        jdbc.update("UPDATE calendar_integrations SET sync_status = 'PENDING_EXTERNAL_CONFIG', last_error = ?, updated_at = NOW() WHERE id = ?", err, id);
        return jdbc.queryForMap("SELECT * FROM calendar_integrations WHERE id = ?", id);
    }

    @Transactional
    public void deleteCalendarIntegration(String id) {
        jdbc.update("DELETE FROM calendar_integrations WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getCalendarProvidersStatus() {
        return List.of(
                Map.of("provider", "GOOGLE_CALENDAR", "configured", false, "status", "PENDING_EXTERNAL_CONFIG",
                        "requiredEnv", List.of("GOOGLE_CALENDAR_CLIENT_ID", "GOOGLE_CALENDAR_CLIENT_SECRET", "GOOGLE_CALENDAR_REDIRECT_URI")),
                Map.of("provider", "OUTLOOK_CALENDAR", "configured", false, "status", "PENDING_EXTERNAL_CONFIG",
                        "requiredEnv", List.of("OUTLOOK_CLIENT_ID", "OUTLOOK_CLIENT_SECRET", "OUTLOOK_TENANT_ID", "OUTLOOK_REDIRECT_URI")),
                Map.of("provider", "ICS_FEED", "configured", true, "status", "ACTIVE", "requiredEnv", List.of())
        );
    }

    @Transactional
    public Map<String, Object> upsertCalendarIntegration(String officeId, String provider, String calendarId,
                                                         String syncDirection, boolean enabled, String username) {
        String prov = provider.trim().toUpperCase(Locale.ROOT);
        String userId = jdbc.queryForObject(
                "SELECT id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", String.class, username, username);
        String id = "cal-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO calendar_integrations (id, office_id, user_id, provider, calendar_id, sync_direction, is_enabled, sync_status)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'PENDING_CREDENTIALS')
                """, id, blankToNull(officeId), userId, prov, calendarId,
                syncDirection != null ? syncDirection.toUpperCase(Locale.ROOT) : "TWO_WAY", enabled);
        return jdbc.queryForMap("SELECT * FROM calendar_integrations WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listCalendarIntegrations(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM calendar_integrations WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM calendar_integrations ORDER BY created_at DESC");
    }

    @Transactional(readOnly = true)
    public String exportMeetingsIcs(String officeId) {
        List<OfficeMeeting> meetings = (officeId != null && !officeId.isBlank())
                ? meetingRepository.findByOfficeIdOrderByMeetingDateAsc(officeId, PageRequest.of(0, 200)).getContent()
                : meetingRepository.findAllByOrderByMeetingDateAsc(PageRequest.of(0, 200)).getContent();
        StringBuilder sb = new StringBuilder();
        sb.append("BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//OMS Enterprise//Calendar//EN\r\n");
        DateTimeFormatter df = DateTimeFormatter.ofPattern("yyyyMMdd");
        for (OfficeMeeting m : meetings) {
            sb.append("BEGIN:VEVENT\r\n")
              .append("UID:").append(m.getId()).append("@oms-enterprise\r\n")
              .append("DTSTART;VALUE=DATE:").append(m.getMeetingDate().format(df)).append("\r\n")
              .append("SUMMARY:").append(m.getTitle().replace("\r", " ").replace("\n", " ")).append("\r\n")
              .append("LOCATION:").append(m.getLocationOrDetail().replace("\r", " ").replace("\n", " ")).append("\r\n")
              .append("DESCRIPTION:Slot ").append(m.getTimeSlot()).append(" | Type ").append(m.getMeetingType()).append("\r\n")
              .append("END:VEVENT\r\n");
        }
        sb.append("END:VCALENDAR\r\n");
        return sb.toString();
    }

    private String sha256(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(md.digest(input.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            throw new IllegalStateException("SHA-256 unavailable", e);
        }
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
