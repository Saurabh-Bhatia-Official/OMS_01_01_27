package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.AuditService;
import com.oms.app.service.AuditService.AuditLogDto;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.util.Map;

@RestController
@RequestMapping("/api/audit")
@PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
public class AuditComplianceController {

    private final AuditService auditService;

    public AuditComplianceController(AuditService auditService) {
        this.auditService = auditService;
    }

    @GetMapping("/logs")
    public ResponseEntity<ApiResponse<PagedResponse<AuditLogDto>>> searchLogs(
            @RequestParam(required = false) String moduleName,
            @RequestParam(required = false) String action,
            @RequestParam(required = false) String actor,
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String severity,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant to,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "30") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                auditService.search(moduleName, action, actor, officeId, severity, from, to, page, size)));
    }

    @GetMapping("/compliance-summary")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getComplianceSummary() {
        return ResponseEntity.ok(ApiResponse.ok(auditService.complianceSummary()));
    }

    @GetMapping("/export")
    public ResponseEntity<byte[]> exportCsv(
            @RequestParam(required = false) String moduleName,
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) Instant to) {
        byte[] csv = auditService.exportCsv(moduleName, officeId, from, to);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"oms-audit-trail.csv\"")
                .contentType(MediaType.parseMediaType("text/csv"))
                .body(csv);
    }
}
