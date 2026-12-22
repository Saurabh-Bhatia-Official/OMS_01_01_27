package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.LeaveUtilizationReportDto;
import com.oms.app.dto.ModuleDtos.PunctualityReportDto;
import com.oms.app.dto.ReportDtos.ReportsSummaryDto;
import com.oms.app.dto.ReportDtos.SuperAdminDashboardDto;
import com.oms.app.service.ReportService;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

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

    @GetMapping("/dashboard/super-admin/overview")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getCommandOverviewMetrics() {
        return ResponseEntity.ok(ApiResponse.ok(reportService.getCommandOverviewMetrics()));
    }

    @GetMapping("/reports/summary")
    public ResponseEntity<ApiResponse<ReportsSummaryDto>> getReportsSummary(
            @RequestParam(defaultValue = "true") boolean superAdmin,
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                reportService.getReportsSummary(superAdmin, period, officeId)));
    }

    @GetMapping("/reports/employees")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getEmployeeReport(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String department,
            @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(reportService.getEmployeeReport(officeId, department, status)));
    }

    @GetMapping("/reports/tasks")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getTaskReport(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(reportService.getTaskReport(officeId)));
    }

    @GetMapping("/reports/punctuality")
    public ResponseEntity<ApiResponse<PunctualityReportDto>> getPunctualityReport(
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                reportService.getPunctualityReport(period, officeId)));
    }

    @GetMapping("/reports/leave-utilization")
    public ResponseEntity<ApiResponse<LeaveUtilizationReportDto>> getLeaveUtilizationReport(
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                reportService.getLeaveUtilizationReport(period, officeId)));
    }

    @GetMapping("/reports/export")
    public ResponseEntity<byte[]> exportCsvReport(
            @RequestParam(defaultValue = "OMS Operations Report") String title,
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(defaultValue = "true") boolean superAdmin,
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "SUMMARY") String reportType,
            Authentication authentication) {
        byte[] csv = reportService.exportCsvReport(title, period, superAdmin, officeId, reportType, authentication.getName());
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"oms-report.csv\"")
                .contentType(MediaType.parseMediaType("text/csv"))
                .body(csv);
    }

    @GetMapping("/reports/export/pdf")
    public ResponseEntity<byte[]> exportPdfReport(
            @RequestParam(defaultValue = "OMS Operations Report") String title,
            @RequestParam(defaultValue = "This Month") String period,
            @RequestParam(defaultValue = "true") boolean superAdmin,
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        byte[] pdf = reportService.exportPdfReport(title, period, superAdmin, officeId, actor);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"oms-report.pdf\"")
                .contentType(MediaType.APPLICATION_PDF)
                .body(pdf);
    }
}
