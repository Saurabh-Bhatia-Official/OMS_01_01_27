package com.oms.app.service;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.ReportDtos.*;
import com.oms.app.model.AttendanceRecord;
import com.oms.app.model.Employee;
import com.oms.app.model.LeaveRequest;
import com.oms.app.model.Office;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class ReportService {

    private final OfficeRepository officeRepository;
    private final UserRepository userRepository;
    private final EmployeeRepository employeeRepository;
    private final ActivityRepository activityRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final AttendanceRecordRepository attendanceRepository;
    private final LeaveRequestRepository leaveRepository;
    private final ActivityService activityService;

    public ReportService(
            OfficeRepository officeRepository,
            UserRepository userRepository,
            EmployeeRepository employeeRepository,
            ActivityRepository activityRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            AttendanceRecordRepository attendanceRepository,
            LeaveRequestRepository leaveRepository,
            ActivityService activityService) {
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.employeeRepository = employeeRepository;
        this.activityRepository = activityRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.activityService = activityService;
    }

    @Transactional(readOnly = true)
    public SuperAdminDashboardDto getSuperAdminDashboard() {
        long totalOffices = officeRepository.count();
        long activeOffices = officeRepository.countByStatus("Active");
        long totalUsers = userRepository.count();
        long totalEmployees = employeeRepository.count();
        long totalRecords = totalOffices + totalUsers + totalEmployees + activityRepository.count();

        List<OfficeResponse> topOffices = officeRepository.findByStatusOrderByCreatedAtDesc("Active")
                .stream()
                .limit(3)
                .map(OfficeResponse::from)
                .toList();

        List<ActivityResponse> recentActivities = activityRepository
                .findByScopeOrderByCreatedAtDesc("SUPER_ADMIN", PageRequest.of(0, 10))
                .getContent()
                .stream()
                .map(ActivityResponse::from)
                .toList();

        return new SuperAdminDashboardDto(
                totalOffices,
                activeOffices,
                totalUsers,
                totalEmployees,
                totalRecords,
                "99.2%",
                topOffices,
                recentActivities
        );
    }

    @Transactional(readOnly = true)
    public ReportsSummaryDto getReportsSummary(boolean superAdmin, String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        long totalOffices = officeRepository.count();
        long activeOffices = officeRepository.countByStatus("Active");
        long totalUsers = userRepository.count();
        long activeUsers = userRepository.countByStatus("Active");

        if (superAdmin) {
            double officeRatio = totalOffices == 0 ? 0.0 : (double) activeOffices / totalOffices;
            double userRatio = totalUsers == 0 ? 0.0 : (double) activeUsers / totalUsers;

            List<MetricBreakdownItem> breakdown = List.of(
                    new MetricBreakdownItem("Active Offices", officeRatio, activeOffices + " / " + totalOffices + " active"),
                    new MetricBreakdownItem("Active User Accounts", userRatio, activeUsers + " / " + totalUsers + " users"),
                    new MetricBreakdownItem("System Availability", 0.99, "99.2% uptime"),
                    new MetricBreakdownItem("Total Workforce Tracked", 0.88, employeeRepository.count() + " employees")
            );

            List<ReportCardItem> cards = List.of(
                    new ReportCardItem(
                            "Multi-Office Operations Summary",
                            "Consolidated activity across " + totalOffices + " registered offices",
                            "Operations"
                    ),
                    new ReportCardItem(
                            "User Access & Role Audit",
                            totalUsers + " accounts reviewed across branches",
                            "Security"
                    ),
                    new ReportCardItem(
                            "Platform Uptime & SLA Report",
                            "99.2% system availability recorded for " + resolvedPeriod,
                            "Infrastructure"
                    )
            );
            return new ReportsSummaryDto(resolvedPeriod, true, breakdown, cards);
        }

        long officeEmployees = (officeId != null && !officeId.isBlank())
                ? employeeRepository.countByOfficeId(officeId)
                : employeeRepository.count();
        long meetingsCount = (officeId != null && !officeId.isBlank())
                ? meetingRepository.countByOfficeId(officeId)
                : meetingRepository.count();
        long pendingTasks = (officeId != null && !officeId.isBlank())
                ? taskRepository.countByOfficeIdAndStatusNot(officeId, "Completed")
                : taskRepository.count();

        List<MetricBreakdownItem> breakdown = List.of(
                new MetricBreakdownItem("Active Workforce", 0.90, officeEmployees + " employees"),
                new MetricBreakdownItem("Scheduled Meetings", 0.85, meetingsCount + " sessions"),
                new MetricBreakdownItem("Open Action Tasks", 0.78, pendingTasks + " pending"),
                new MetricBreakdownItem("Report Completion", 0.94, "Synced")
        );

        List<ReportCardItem> cards = List.of(
                new ReportCardItem(
                        "Office Workforce Report",
                        officeEmployees + " employees tracked across departments",
                        "Workforce"
                ),
                new ReportCardItem(
                        "Meetings & Shift Coverage",
                        meetingsCount + " scheduled meetings tracked in " + resolvedPeriod,
                        "Scheduling"
                ),
                new ReportCardItem(
                        "Department Productivity Digest",
                        pendingTasks + " active tasks tracked for " + resolvedPeriod,
                        "Performance"
                )
        );
        return new ReportsSummaryDto(resolvedPeriod, false, breakdown, cards);
    }

    @Transactional
    public byte[] exportCsvReport(String title, String period, boolean superAdmin, String actor) {
        StringBuilder csv = new StringBuilder();
        csv.append("Report Title,Period,Record Type,Code/Username,Name,Location/Department,Status\n");

        List<Office> offices = officeRepository.findAll();
        for (Office o : offices) {
            csv.append(escape(title)).append(',')
                    .append(escape(period)).append(',')
                    .append("Office").append(',')
                    .append(escape(o.getCode())).append(',')
                    .append(escape(o.getName())).append(',')
                    .append(escape(o.getLocation())).append(',')
                    .append(escape(o.getStatus())).append('\n');
        }

        List<Employee> employees = employeeRepository.findAll();
        for (Employee e : employees) {
            csv.append(escape(title)).append(',')
                    .append(escape(period)).append(',')
                    .append("Employee").append(',')
                    .append(escape(e.getEmployeeCode())).append(',')
                    .append(escape(e.getFullName())).append(',')
                    .append(escape(e.getDepartment())).append(',')
                    .append(escape(e.getStatus())).append('\n');
        }

        activityService.log(
                "Report exported",
                title + " (" + period + ")",
                actor,
                "report",
                superAdmin ? "SUPER_ADMIN" : "OFFICE",
                null
        );

        return csv.toString().getBytes(StandardCharsets.UTF_8);
    }

    @Transactional(readOnly = true)
    public PunctualityReportDto getPunctualityReport(String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        LocalDate cutoff = resolvePeriodStart(resolvedPeriod);

        List<AttendanceRecord> filtered = attendanceRepository.findAll().stream()
                .filter(a -> officeId == null || officeId.isBlank()
                        || (a.getOffice() != null && officeId.equals(a.getOffice().getId())))
                .filter(a -> cutoff == null || a.getWorkDate() == null || !a.getWorkDate().isBefore(cutoff))
                .toList();

        long onTime = filtered.stream()
                .filter(a -> "On Time".equalsIgnoreCase(a.getStatus()) || "Present".equalsIgnoreCase(a.getStatus()))
                .count();
        long late = filtered.stream()
                .filter(a -> "Late".equalsIgnoreCase(a.getStatus()))
                .count();
        long halfDay = filtered.stream()
                .filter(a -> "Half-Day".equalsIgnoreCase(a.getStatus()))
                .count();

        long total = filtered.size();
        double rate = total == 0 ? 100.0 : Math.round(((double) onTime / total) * 1000.0) / 10.0;
        return new PunctualityReportDto(resolvedPeriod, total, onTime, late, halfDay, rate);
    }

    @Transactional(readOnly = true)
    public LeaveUtilizationReportDto getLeaveUtilizationReport(String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        LocalDate cutoff = resolvePeriodStart(resolvedPeriod);

        List<LeaveRequest> filtered = leaveRepository.findAll().stream()
                .filter(l -> officeId == null || officeId.isBlank()
                        || (l.getOffice() != null && officeId.equals(l.getOffice().getId())))
                .filter(l -> cutoff == null || l.getStartDate() == null || !l.getStartDate().isBefore(cutoff))
                .toList();

        Map<String, long[]> grouped = new LinkedHashMap<>();
        long totalApprovedDays = 0;

        for (LeaveRequest l : filtered) {
            String type = (l.getLeaveType() == null || l.getLeaveType().isBlank()) ? "Other" : l.getLeaveType();
            long[] acc = grouped.computeIfAbsent(type, k -> new long[3]); // [requests, approvedDays, pendingDays]
            acc[0]++;
            int days = l.getDaysCount() != null ? l.getDaysCount() : 1;
            if ("Approved".equalsIgnoreCase(l.getStatus())) {
                acc[1] += days;
                totalApprovedDays += days;
            } else if ("Pending".equalsIgnoreCase(l.getStatus())) {
                acc[2] += days;
            }
        }

        List<LeaveUtilizationItem> byType = grouped.entrySet().stream()
                .map(e -> new LeaveUtilizationItem(e.getKey(), e.getValue()[0], e.getValue()[1], e.getValue()[2]))
                .toList();

        return new LeaveUtilizationReportDto(resolvedPeriod, filtered.size(), totalApprovedDays, byType);
    }

    @Transactional
    public byte[] exportPdfReport(String title, String period, boolean superAdmin, String officeId, String actor) {
        String resolvedTitle = (title == null || title.isBlank()) ? "OMS Operations Report" : title;
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;

        ReportsSummaryDto summary = getReportsSummary(superAdmin, resolvedPeriod, officeId);
        PunctualityReportDto punctuality = getPunctualityReport(resolvedPeriod, officeId);
        LeaveUtilizationReportDto leaveUtil = getLeaveUtilizationReport(resolvedPeriod, officeId);

        List<String> lines = new ArrayList<>();
        lines.add("OMS Enterprise - Operational Report");
        lines.add("Title: " + resolvedTitle + " | Period: " + resolvedPeriod);
        lines.add("Scope: " + (superAdmin ? "Organization-Wide" : ("Office " + (officeId != null ? officeId : "All"))));
        lines.add("Generated By: " + (actor != null ? actor : "system"));
        lines.add("----------------------------------------------------------------------");
        lines.add("METRICS SUMMARY:");
        for (MetricBreakdownItem item : summary.breakdown()) {
            lines.add("  * " + item.label() + ": " + item.countLabel());
        }
        lines.add("----------------------------------------------------------------------");
        lines.add("MONTHLY PUNCTUALITY:");
        lines.add(String.format("  Total Punches: %d | On Time: %d | Late: %d | Half-Day: %d | Rate: %.1f%%",
                punctuality.totalPunches(), punctuality.onTimeCount(), punctuality.lateCount(),
                punctuality.halfDayCount(), punctuality.punctualityRate()));
        lines.add("----------------------------------------------------------------------");
        lines.add("LEAVE UTILIZATION:");
        lines.add(String.format("  Total Requests: %d | Total Approved Days: %d",
                leaveUtil.totalRequests(), leaveUtil.totalApprovedDays()));
        for (LeaveUtilizationItem item : leaveUtil.byType()) {
            lines.add(String.format("  * %s: %d reqs (%d approved days, %d pending days)",
                    item.leaveType(), item.requestsCount(), item.approvedDays(), item.pendingDays()));
        }
        lines.add("----------------------------------------------------------------------");
        lines.add("OFFICES (" + officeRepository.count() + "):");
        officeRepository.findAll().stream().limit(8).forEach(o ->
                lines.add("  - [" + o.getCode() + "] " + o.getName() + " (" + o.getLocation() + ") - " + o.getStatus()));
        lines.add("EMPLOYEES (" + employeeRepository.count() + "):");
        employeeRepository.findAll().stream().limit(10).forEach(e ->
                lines.add("  - " + e.getEmployeeCode() + " | " + e.getFullName() + " | " + e.getDepartment() + " | " + e.getStatus()));

        Office resolvedOffice = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElse(null)
                : null;
        activityService.log(
                "PDF Report exported",
                resolvedTitle + " (" + resolvedPeriod + ")",
                actor != null ? actor : "system",
                "report",
                superAdmin ? "SUPER_ADMIN" : "OFFICE",
                resolvedOffice
        );

        return buildSimplePdf(lines);
    }

    private LocalDate resolvePeriodStart(String period) {
        if (period == null) return null;
        String lower = period.toLowerCase();
        LocalDate now = LocalDate.now();
        if (lower.contains("month")) {
            return now.withDayOfMonth(1);
        }
        if (lower.contains("quarter")) {
            return now.minusMonths(3);
        }
        if (lower.contains("year")) {
            return now.withDayOfYear(1);
        }
        return null;
    }

    private byte[] buildSimplePdf(List<String> lines) {
        StringBuilder stream = new StringBuilder();
        stream.append("BT\n/F1 10 Tf\n40 760 Td\n14 TL\n");
        for (int i = 0; i < Math.min(lines.size(), 48); i++) {
            String sanitized = sanitizePdfText(lines.get(i));
            if (i == 0) {
                stream.append("(").append(sanitized).append(") Tj\n");
            } else {
                stream.append("T* (").append(sanitized).append(") Tj\n");
            }
        }
        stream.append("ET\n");
        byte[] streamBytes = stream.toString().getBytes(StandardCharsets.US_ASCII);

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        List<Integer> offsets = new ArrayList<>();
        writeAscii(out, "%PDF-1.4\n");

        offsets.add(out.size());
        writeAscii(out, "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

        offsets.add(out.size());
        writeAscii(out, "2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n");

        offsets.add(out.size());
        writeAscii(out, "3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
                + "/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>\nendobj\n");

        offsets.add(out.size());
        writeAscii(out, "4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n");

        offsets.add(out.size());
        writeAscii(out, "5 0 obj\n<< /Length " + streamBytes.length + " >>\nstream\n");
        out.writeBytes(streamBytes);
        writeAscii(out, "\nendstream\nendobj\n");

        int xrefOffset = out.size();
        writeAscii(out, "xref\n0 6\n0000000000 65535 f \n");
        for (Integer offset : offsets) {
            writeAscii(out, String.format("%010d 00000 n \n", offset));
        }
        writeAscii(out, "trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n" + xrefOffset + "\n%%EOF\n");
        return out.toByteArray();
    }

    private String sanitizePdfText(String text) {
        if (text == null) return "";
        StringBuilder sb = new StringBuilder();
        for (char c : text.toCharArray()) {
            if (c == '\\' || c == '(' || c == ')') {
                sb.append('\\').append(c);
            } else if (c >= 32 && c <= 126) {
                sb.append(c);
            } else {
                sb.append(' ');
            }
        }
        return sb.toString();
    }

    private void writeAscii(ByteArrayOutputStream out, String s) {
        out.writeBytes(s.getBytes(StandardCharsets.US_ASCII));
    }

    private String escape(String value) {
        if (value == null) return "\"\"";
        return "\"" + value.replace("\"", "\"\"") + "\"";
    }
}
