package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.EnterpriseAnalyticsIntegrationService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class EnterpriseAnalyticsIntegrationController {

    private final EnterpriseAnalyticsIntegrationService service;

    public EnterpriseAnalyticsIntegrationController(EnterpriseAnalyticsIntegrationService service) {
        this.service = service;
    }

    public record AlertRuleReq(String officeId, @NotBlank String name, @NotBlank String eventType, String channel,
                               String recipientRole, String recipientAddress, String scheduleCron, Integer thresholdValue) {}
    public record TriggerAlertReq(@NotBlank String subject, @NotBlank String body) {}
    public record KpiReq(String officeId, @NotBlank String name, @NotBlank String metricKey, String category,
                         BigDecimal targetValue, String unit, String period, boolean pinned) {}
    public record AlertTemplateReq(String officeId, @NotBlank String name, @NotBlank String eventType,
                                   String channel, @NotBlank String subjectTemplate, @NotBlank String bodyTemplate) {}
    public record ApiKeyReq(@NotBlank String name, String scopes, String officeId, Integer rateLimitPerMin) {}
    public record CalendarIntReq(String officeId, @NotBlank String provider, String calendarId, String syncDirection, boolean enabled) {}

    // --- Module 39: Multi-Channel Alerts ---
    @PostMapping("/alerts/rules")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createRule(@Valid @RequestBody AlertRuleReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Alert rule created",
                service.createAlertRule(req.officeId(), req.name(), req.eventType(), req.channel(),
                        req.recipientRole(), req.recipientAddress(), req.scheduleCron(), req.thresholdValue(), auth.getName())));
    }

    @GetMapping("/alerts/rules")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listRules() {
        return ResponseEntity.ok(ApiResponse.ok(service.listAlertRules()));
    }

    @PatchMapping("/alerts/rules/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> toggleRule(@PathVariable String id, @RequestBody Map<String, Boolean> body) {
        return ResponseEntity.ok(ApiResponse.ok("Alert rule updated",
                service.toggleAlertRule(id, Boolean.TRUE.equals(body.get("enabled")))));
    }

    @PostMapping("/alerts/rules/{id}/trigger")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> trigger(@PathVariable String id, @Valid @RequestBody TriggerAlertReq req) {
        return ResponseEntity.ok(ApiResponse.ok("Alert dispatched", service.triggerAlert(id, req.subject(), req.body())));
    }

    @DeleteMapping("/alerts/rules/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteRule(@PathVariable String id, Authentication auth) {
        service.deleteAlertRule(id, auth != null ? auth.getName() : "admin");
        return ResponseEntity.ok(ApiResponse.ok("Alert rule deleted", null));
    }

    @PostMapping("/alerts/templates")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createTemplate(@Valid @RequestBody AlertTemplateReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Alert template created",
                service.createAlertTemplate(req.officeId(), req.name(), req.eventType(), req.channel(),
                        req.subjectTemplate(), req.bodyTemplate(), auth.getName())));
    }

    @GetMapping("/alerts/templates")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listTemplates() {
        return ResponseEntity.ok(ApiResponse.ok(service.listAlertTemplates()));
    }

    @DeleteMapping("/alerts/templates/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteTemplate(@PathVariable String id) {
        service.deleteAlertTemplate(id);
        return ResponseEntity.ok(ApiResponse.ok("Alert template deleted", null));
    }

    @PostMapping("/alerts/logs/{logId}/retry")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> retryAlert(@PathVariable String logId) {
        return ResponseEntity.ok(ApiResponse.ok("Alert retry executed", service.retryAlertLog(logId)));
    }

    @GetMapping("/alerts/providers")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> alertProviders() {
        return ResponseEntity.ok(ApiResponse.ok(service.getAlertProviderStatus()));
    }

    @GetMapping("/alerts/logs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listAlertLogs() {
        return ResponseEntity.ok(ApiResponse.ok(service.listAlertLogs()));
    }

    // --- Module 40: Advanced Workforce Analytics ---
    @GetMapping("/analytics/workforce")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> workforceAnalytics(
            @RequestParam(required = false) String officeId, @RequestParam(defaultValue = "30") int days) {
        return ResponseEntity.ok(ApiResponse.ok(service.getWorkforceAnalytics(officeId, days)));
    }

    // --- Module 41: Custom Executive KPI Dashboards ---
    @PostMapping("/kpis")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createKpi(@Valid @RequestBody KpiReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("KPI created",
                service.createKpi(req.officeId(), req.name(), req.metricKey(), req.category(),
                        req.targetValue(), req.unit(), req.period(), req.pinned(), auth.getName())));
    }

    @GetMapping("/kpis/dashboard")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> kpiDashboard(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getExecutiveKpiDashboard(officeId)));
    }

    @DeleteMapping("/kpis/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteKpi(@PathVariable String id) {
        service.deleteKpi(id);
        return ResponseEntity.ok(ApiResponse.ok("KPI deleted", null));
    }

    // --- Module 42: Bulk Data Import ---
    @PostMapping(value = "/imports/employees", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> importEmployees(
            @RequestPart("file") MultipartFile file,
            @RequestParam(required = false) String defaultOfficeId,
            Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Import completed",
                service.importEmployeesCsv(file, defaultOfficeId, auth.getName())));
    }

    @GetMapping("/imports/jobs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listImportJobs() {
        return ResponseEntity.ok(ApiResponse.ok(service.listImportJobs()));
    }

    @GetMapping("/imports/jobs/{jobId}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getImportJob(@PathVariable String jobId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getImportJob(jobId)));
    }

    // --- Module 43: REST API Keys & Calendar Integrations ---
    @PostMapping("/integrations/api-keys")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createApiKey(@Valid @RequestBody ApiKeyReq req, Authentication auth) {
        int limit = req.rateLimitPerMin() != null ? req.rateLimitPerMin() : 60;
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("API key created (store securely; shown once)",
                service.createApiKey(req.name(), req.scopes(), req.officeId(), limit, auth.getName())));
    }

    @GetMapping("/integrations/api-keys/usage")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> apiUsage() {
        return ResponseEntity.ok(ApiResponse.ok(service.getApiUsageSummary()));
    }

    @GetMapping("/integrations/api-keys")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listApiKeys() {
        return ResponseEntity.ok(ApiResponse.ok(service.listApiKeys()));
    }

    @DeleteMapping("/integrations/api-keys/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> revokeApiKey(@PathVariable String id, Authentication auth) {
        service.revokeApiKey(id, auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("API key revoked", null));
    }

    @GetMapping("/integrations/calendars/providers")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> calendarProviders() {
        return ResponseEntity.ok(ApiResponse.ok(service.getCalendarProvidersStatus()));
    }

    @PostMapping("/integrations/calendars/{id}/sync")
    public ResponseEntity<ApiResponse<Map<String, Object>>> syncCalendar(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok("Calendar sync status updated", service.syncCalendarIntegration(id)));
    }

    @DeleteMapping("/integrations/calendars/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteCalendar(@PathVariable String id) {
        service.deleteCalendarIntegration(id);
        return ResponseEntity.ok(ApiResponse.ok("Calendar integration removed", null));
    }

    @PostMapping("/integrations/calendars")
    public ResponseEntity<ApiResponse<Map<String, Object>>> saveCalendar(@Valid @RequestBody CalendarIntReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Calendar integration saved (credentials required for live sync)",
                service.upsertCalendarIntegration(req.officeId(), req.provider(), req.calendarId(), req.syncDirection(), req.enabled(), auth.getName())));
    }

    @GetMapping("/integrations/calendars")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listCalendars(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listCalendarIntegrations(officeId)));
    }

    @GetMapping("/integrations/calendars/export.ics")
    public ResponseEntity<byte[]> exportIcs(@RequestParam(required = false) String officeId) {
        String ics = service.exportMeetingsIcs(officeId);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"oms-meetings.ics\"")
                .contentType(MediaType.parseMediaType("text/calendar; charset=UTF-8"))
                .body(ics.getBytes(StandardCharsets.UTF_8));
    }
}
