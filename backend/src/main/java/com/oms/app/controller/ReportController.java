package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ReportDtos.ReportsSummaryDto;
import com.oms.app.dto.ReportDtos.SuperAdminDashboardDto;
import com.oms.app.service.ReportService;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class ReportController {

    private final ReportService reportService;

    public ReportController(ReportService reportService) {
        this.reportService = reportService;
    }

    @GetMapping("/dashboard/super-admin")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<SuperAdminDashboardDto>> getSuperAdminDashboard() {
        return ResponseEntity.ok(ApiResponse.ok(reportService.getSuperAdminDashboard()));
    }

    @GetMapping("/reports/summary")
    public ResponseEntity<ApiResponse<ReportsSummaryDto>> getReportsSummary(
            @RequestParam(defaultValue = "true") boolean superAdmin,
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                reportService.getReportsSummary(superAdmin, period, officeId)));
    }

    @GetMapping("/reports/export")
    public ResponseEntity<byte[]> exportCsvReport(
            @RequestParam(defaultValue = "OMS Operations Report") String title,
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(defaultValue = "true") boolean superAdmin,
            Authentication authentication) {
        byte[] csv = reportService.exportCsvReport(title, period, superAdmin, authentication.getName());
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"oms-report.csv\"")
                .contentType(MediaType.parseMediaType("text/csv"))
                .body(csv);
    }
}
