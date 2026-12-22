package com.oms.app.dto;

import java.util.List;

public final class ReportDtos {

    private ReportDtos() {}

    public record SuperAdminDashboardDto(
            long totalOffices,
            long activeOffices,
            long totalUsers,
            long totalEmployees,
            long totalRecords,
            String systemUptime,
            List<OfficeResponse> topOffices,
            List<ActivityResponse> recentActivities
    ) {}

    public record MetricBreakdownItem(
            String label,
            double progress,
            String countLabel
    ) {}

    public record ReportCardItem(
            String title,
            String description,
            String category
    ) {}

    public record ReportsSummaryDto(
            String period,
            boolean superAdmin,
            List<MetricBreakdownItem> breakdown,
            List<ReportCardItem> availableReports
    ) {}
}
