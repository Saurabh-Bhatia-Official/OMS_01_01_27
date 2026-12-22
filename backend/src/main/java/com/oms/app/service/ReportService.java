package com.oms.app.service;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.ReportDtos.*;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;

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
    private final UptimeCheckRepository uptimeCheckRepository;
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
            UptimeCheckRepository uptimeCheckRepository,
            ActivityService activityService) {
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.employeeRepository = employeeRepository;
        this.activityRepository = activityRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.uptimeCheckRepository = uptimeCheckRepository;
        this.activityService = activityService;
    }

    // --- Module 13: Super Admin Command Overview (no hardcoded uptime!) ---
    @Transactional(readOnly = true)
    public SuperAdminDashboardDto getSuperAdminDashboard() {
        long totalOffices = officeRepository.count();
        long activeOffices = officeRepository.countByStatus("Active");
        long totalUsers = userRepository.count();
        long totalEmployees = employeeRepository.count();
        long totalRecords = totalOffices + totalUsers + totalEmployees + activityRepository.count();
        String uptimeStr = calculateUptimePercentLabel(30);

        List<OfficeResponse> topOffices = officeRepository.findByStatusOrderByCreatedAtDesc("Active")
                .stream().limit(3).map(OfficeResponse::from).toList();
        List<ActivityResponse> recentActivities = activityRepository
                .findByScopeOrderByCreatedAtDesc("SUPER_ADMIN", PageRequest.of(0, 10))
                .getContent().stream().map(ActivityResponse::from).toList();

        return new SuperAdminDashboardDto(
                totalOffices, activeOffices, totalUsers, totalEmployees,
                totalRecords, uptimeStr, topOffices, recentActivities);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getCommandOverviewMetrics() {
        LocalDate today = LocalDate.now();
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("totalOffices", officeRepository.count());
        data.put("activeOffices", officeRepository.countByStatus("Active"));
        data.put("inactiveOffices", officeRepository.countByStatus("Inactive"));
        data.put("totalUsers", userRepository.count());
        data.put("activeUsers", userRepository.countByStatus("Active"));
        data.put("suspendedUsers", userRepository.countByStatus("Suspended"));
        data.put("totalEmployees", employeeRepository.count());
        data.put("activeEmployees", employeeRepository.countByStatus("Active"));
        data.put("pendingLeaves", leaveRepository.countByStatusIgnoreCase("Pending"));
        data.put("openTasks", taskRepository.countByStatusNotIgnoreCase("Completed"));
        data.put("completedTasks", taskRepository.countByStatusIgnoreCase("Completed"));
        data.put("todayCheckIns", attendanceRepository.countByWorkDate(today));
        data.put("uptime30Days", calculateUptimePercentLabel(30));

        Map<String, Long> usersByRole = new LinkedHashMap<>();
        userRepository.findAll().forEach(u ->
                usersByRole.merge(u.getRole() != null ? u.getRole() : "Unknown", 1L, Long::sum));
        data.put("usersByRole", usersByRole);
        return data;
    }

    // --- Module 14: Standard Operational Reports (all DB-backed!) ---
    @Transactional(readOnly = true)
    public ReportsSummaryDto getReportsSummary(boolean superAdmin, String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        long totalOffices = officeRepository.count();
        long activeOffices = officeRepository.countByStatus("Active");
        long totalUsers = userRepository.count();
        long activeUsers = userRepository.countByStatus("Active");
        double uptimeRatio = calculateUptimeRatio(30);
        String uptimeLabel = String.format(Locale.ROOT, "%.1f%% uptime", uptimeRatio * 100.0);

        if (superAdmin) {
            double officeRatio = totalOffices == 0 ? 0.0 : (double) activeOffices / totalOffices;
            double userRatio = totalUsers == 0 ? 0.0 : (double) activeUsers / totalUsers;
            long totalEmployees = employeeRepository.count();
            long activeEmployees = employeeRepository.countByStatus("Active");
            double empRatio = totalEmployees == 0 ? 0.0 : (double) activeEmployees / totalEmployees;

            List<MetricBreakdownItem> breakdown = List.of(
                    new MetricBreakdownItem("Active Offices", officeRatio, activeOffices + " / " + totalOffices + " active"),
                    new MetricBreakdownItem("Active User Accounts", userRatio, activeUsers + " / " + totalUsers + " users"),
                    new MetricBreakdownItem("System Availability", uptimeRatio, uptimeLabel),
                    new MetricBreakdownItem("Active Workforce", empRatio, activeEmployees + " / " + totalEmployees + " employees")
            );
            List<ReportCardItem> cards = List.of(
                    new ReportCardItem("Multi-Office Operations Summary",
                            "Consolidated activity across " + totalOffices + " registered offices", "Operations"),
                    new ReportCardItem("User Access & Role Audit",
                            totalUsers + " accounts reviewed across branches", "Security"),
                    new ReportCardItem("Platform Uptime & SLA Report",
                            uptimeLabel + " recorded for " + resolvedPeriod, "Infrastructure")
            );
            return new ReportsSummaryDto(resolvedPeriod, true, breakdown, cards);
        }

        boolean scoped = officeId != null && !officeId.isBlank();
        long officeEmployees = scoped ? employeeRepository.countByOfficeId(officeId) : employeeRepository.count();
        long meetingsCount = scoped ? meetingRepository.countByOfficeId(officeId) : meetingRepository.count();
        long pendingTasks = scoped ? taskRepository.countByOfficeIdAndStatusNot(officeId, "Completed")
                : taskRepository.countByStatusNotIgnoreCase("Completed");
        long completedTasks = scoped ? taskRepository.countByOfficeIdAndStatusIgnoreCase(officeId, "Completed")
                : taskRepository.countByStatusIgnoreCase("Completed");
        long totalTasks = pendingTasks + completedTasks;
        double taskCompletionRatio = totalTasks == 0 ? 1.0 : (double) completedTasks / totalTasks;
        long activeOfficeEmps = scoped ? employeeRepository.findByOfficeIdAndStatusIgnoreCase(officeId, "Active").size()
                : employeeRepository.countByStatus("Active");
        double activeEmpRatio = officeEmployees == 0 ? 0.0 : (double) activeOfficeEmps / officeEmployees;
        PunctualityReportDto punct = getPunctualityReport(resolvedPeriod, officeId);

        List<MetricBreakdownItem> breakdown = List.of(
                new MetricBreakdownItem("Active Workforce", activeEmpRatio, activeOfficeEmps + " / " + officeEmployees + " employees"),
                new MetricBreakdownItem("Punctuality Rate", punct.punctualityRate() / 100.0, String.format(Locale.ROOT, "%.1f%% on time", punct.punctualityRate())),
                new MetricBreakdownItem("Scheduled Meetings", meetingsCount > 0 ? 1.0 : 0.0, meetingsCount + " sessions"),
                new MetricBreakdownItem("Task Completion", taskCompletionRatio, completedTasks + " / " + totalTasks + " completed")
        );
        List<ReportCardItem> cards = List.of(
                new ReportCardItem("Office Workforce Report",
                        officeEmployees + " employees tracked across departments", "Workforce"),
                new ReportCardItem("Meetings & Shift Coverage",
                        meetingsCount + " scheduled meetings tracked in " + resolvedPeriod, "Scheduling"),
                new ReportCardItem("Department Productivity Digest",
                        pendingTasks + " open / " + completedTasks + " completed tasks for " + resolvedPeriod, "Performance")
        );
        return new ReportsSummaryDto(resolvedPeriod, false, breakdown, cards);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getEmployeeReport(String officeId, String department, String status) {
        List<Employee> list = employeeRepository.searchEmployees(officeId, null,
                department == null || department.isBlank() ? "All" : department,
                status == null || status.isBlank() ? "All" : status,
                PageRequest.of(0, 500)).getContent();
        Map<String, Long> byDept = new LinkedHashMap<>();
        Map<String, Long> byStatus = new LinkedHashMap<>();
        for (Employee e : list) {
            byDept.merge(e.getDepartment(), 1L, Long::sum);
            byStatus.merge(e.getStatus(), 1L, Long::sum);
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("totalCount", list.size());
        result.put("byDepartment", byDept);
        result.put("byStatus", byStatus);
        result.put("employees", list.stream().map(e -> Map.of(
                "code", e.getEmployeeCode(),
                "fullName", e.getFullName(),
                "department", e.getDepartment(),
                "designation", e.getDesignation(),
                "status", e.getStatus(),
                "officeName", e.getOffice() != null ? e.getOffice().getName() : ""
        )).toList());
        return result;
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getTaskReport(String officeId) {
        List<OfficeTask> list = (officeId != null && !officeId.isBlank())
                ? taskRepository.findByOfficeIdOrderByCreatedAtDesc(officeId, PageRequest.of(0, 500)).getContent()
                : taskRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 500)).getContent();
        LocalDate today = LocalDate.now();
        long completed = list.stream().filter(t -> "Completed".equalsIgnoreCase(t.getStatus())).count();
        long overdue = list.stream().filter(t -> !"Completed".equalsIgnoreCase(t.getStatus())
                && t.getDueDate() != null && t.getDueDate().isBefore(today)).count();
        Map<String, Long> byPriority = new LinkedHashMap<>();
        Map<String, Long> byStatus = new LinkedHashMap<>();
        for (OfficeTask t : list) {
            byPriority.merge(t.getPriority(), 1L, Long::sum);
            byStatus.merge(t.getStatus(), 1L, Long::sum);
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("totalTasks", list.size());
        result.put("completedTasks", completed);
        result.put("overdueTasks", overdue);
        result.put("completionRate", list.isEmpty() ? 0.0 : Math.round((completed * 1000.0) / list.size()) / 10.0);
        result.put("byPriority", byPriority);
        result.put("byStatus", byStatus);
        return result;
    }

    @Transactional
    public byte[] exportCsvReport(String title, String period, boolean superAdmin, String actor) {
        return exportCsvReport(title, period, superAdmin, null, "SUMMARY", actor);
    }

    @Transactional
    public byte[] exportCsvReport(String title, String period, boolean superAdmin, String officeId, String reportType, String actor) {
        String type = reportType == null || reportType.isBlank() ? "SUMMARY" : reportType.trim().toUpperCase(Locale.ROOT);
        StringBuilder csv = new StringBuilder();
        LocalDate cutoff = resolvePeriodStart(period);

        switch (type) {
            case "ATTENDANCE" -> {
                csv.append("Date,User,Office,CheckIn,CheckOut,WorkMinutes,LateMinutes,Status,Source\n");
                for (AttendanceRecord a : attendanceRepository.findForPeriod(officeId, cutoff, LocalDate.now())) {
                    csv.append(escape(String.valueOf(a.getWorkDate()))).append(',')
                       .append(escape(a.getUser() != null ? a.getUser().getFullName() : "")).append(',')
                       .append(escape(a.getOffice() != null ? a.getOffice().getName() : "")).append(',')
                       .append(escape(String.valueOf(a.getCheckInTime()))).append(',')
                       .append(escape(String.valueOf(a.getCheckOutTime()))).append(',')
                       .append(a.getWorkMinutes()).append(',')
                       .append(a.getLateMinutes()).append(',')
                       .append(escape(a.getStatus())).append(',')
                       .append(escape(a.getSyncSource())).append('\n');
                }
            }
            case "LEAVES" -> {
                csv.append("User,Office,LeaveType,StartDate,EndDate,Days,Status,ReviewedBy\n");
                for (LeaveRequest l : leaveRepository.findForPeriod(officeId, cutoff)) {
                    csv.append(escape(l.getUser() != null ? l.getUser().getFullName() : "")).append(',')
                       .append(escape(l.getOffice() != null ? l.getOffice().getName() : "")).append(',')
                       .append(escape(l.getLeaveType())).append(',')
                       .append(escape(String.valueOf(l.getStartDate()))).append(',')
                       .append(escape(String.valueOf(l.getEndDate()))).append(',')
                       .append(l.getDaysCount()).append(',')
                       .append(escape(l.getStatus())).append(',')
                       .append(escape(l.getReviewedBy())).append('\n');
                }
            }
            case "TASKS" -> {
                csv.append("Title,Office,Assignee,Priority,DueDate,Status\n");
                List<OfficeTask> tasks = (officeId != null && !officeId.isBlank())
                        ? taskRepository.findByOfficeIdOrderByCreatedAtDesc(officeId, PageRequest.of(0, 1000)).getContent()
                        : taskRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 1000)).getContent();
                for (OfficeTask t : tasks) {
                    csv.append(escape(t.getTitle())).append(',')
                       .append(escape(t.getOffice() != null ? t.getOffice().getName() : "")).append(',')
                       .append(escape(t.getAssignedTo() != null ? t.getAssignedTo().getFullName() : "")).append(',')
                       .append(escape(t.getPriority())).append(',')
                       .append(escape(String.valueOf(t.getDueDate()))).append(',')
                       .append(escape(t.getStatus())).append('\n');
                }
            }
            default -> {
                csv.append("Report Title,Period,Record Type,Code/Username,Name,Location/Department,Status\n");
                for (Office o : officeRepository.findAll()) {
                    if (officeId != null && !officeId.isBlank() && !officeId.equals(o.getId())) continue;
                    csv.append(escape(title)).append(',').append(escape(period)).append(',')
                       .append("Office").append(',').append(escape(o.getCode())).append(',')
                       .append(escape(o.getName())).append(',').append(escape(o.getLocation())).append(',')
                       .append(escape(o.getStatus())).append('\n');
                }
                List<Employee> emps = (officeId != null && !officeId.isBlank())
                        ? employeeRepository.findByOfficeId(officeId) : employeeRepository.findAll();
                for (Employee e : emps) {
                    csv.append(escape(title)).append(',').append(escape(period)).append(',')
                       .append("Employee").append(',').append(escape(e.getEmployeeCode())).append(',')
                       .append(escape(e.getFullName())).append(',').append(escape(e.getDepartment())).append(',')
                       .append(escape(e.getStatus())).append('\n');
                }
            }
        }

        activityService.log("Report exported (" + type + ")", title + " (" + period + ")",
                actor, "report", superAdmin ? "SUPER_ADMIN" : "OFFICE", null);
        return csv.toString().getBytes(StandardCharsets.UTF_8);
    }

    @Transactional(readOnly = true)
    public PunctualityReportDto getPunctualityReport(String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        LocalDate cutoff = resolvePeriodStart(resolvedPeriod);
        List<AttendanceRecord> filtered = attendanceRepository.findForPeriod(officeId, cutoff, LocalDate.now());
        long onTime = filtered.stream().filter(a -> "On Time".equalsIgnoreCase(a.getStatus()) || "Present".equalsIgnoreCase(a.getStatus())).count();
        long late = filtered.stream().filter(a -> "Late".equalsIgnoreCase(a.getStatus())).count();
        long halfDay = filtered.stream().filter(a -> "Half-Day".equalsIgnoreCase(a.getStatus())).count();
        long total = filtered.size();
        double rate = total == 0 ? 100.0 : Math.round(((double) onTime / total) * 1000.0) / 10.0;
        return new PunctualityReportDto(resolvedPeriod, total, onTime, late, halfDay, rate);
    }

    @Transactional(readOnly = true)
    public LeaveUtilizationReportDto getLeaveUtilizationReport(String period, String officeId) {
        String resolvedPeriod = (period == null || period.isBlank()) ? "This Month" : period;
        LocalDate cutoff = resolvePeriodStart(resolvedPeriod);
        List<LeaveRequest> filtered = leaveRepository.findForPeriod(officeId, cutoff);
        Map<String, long[]> grouped = new LinkedHashMap<>();
        long totalApprovedDays = 0;
        for (LeaveRequest l : filtered) {
            String type = (l.getLeaveType() == null || l.getLeaveType().isBlank()) ? "Other" : l.getLeaveType();
            long[] acc = grouped.computeIfAbsent(type, k -> new long[3]);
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
                .map(e -> new LeaveUtilizationItem(e.getKey(), e.getValue()[0], e.getValue()[1], e.getValue()[2])).toList();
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
        lines.add("PUNCTUALITY:");
        lines.add(String.format(Locale.ROOT, "  Total Punches: %d | On Time: %d | Late: %d | Half-Day: %d | Rate: %.1f%%",
                punctuality.totalPunches(), punctuality.onTimeCount(), punctuality.lateCount(),
                punctuality.halfDayCount(), punctuality.punctualityRate()));
        lines.add("----------------------------------------------------------------------");
        lines.add("LEAVE UTILIZATION:");
        lines.add(String.format(Locale.ROOT, "  Total Requests: %d | Total Approved Days: %d",
                leaveUtil.totalRequests(), leaveUtil.totalApprovedDays()));
        for (LeaveUtilizationItem item : leaveUtil.byType()) {
            lines.add(String.format(Locale.ROOT, "  * %s: %d reqs (%d approved days, %d pending days)",
                    item.leaveType(), item.requestsCount(), item.approvedDays(), item.pendingDays()));
        }
        lines.add("----------------------------------------------------------------------");
        List<Office> offices = officeRepository.findAll();
        lines.add("OFFICES (" + offices.size() + "):");
        for (Office o : offices) {
            lines.add("  - [" + o.getCode() + "] " + o.getName() + " (" + o.getLocation() + ") - " + o.getStatus());
        }
        List<Employee> employees = (officeId != null && !officeId.isBlank())
                ? employeeRepository.findByOfficeId(officeId) : employeeRepository.findAll();
        lines.add("EMPLOYEES (" + employees.size() + "):");
        for (Employee e : employees) {
            lines.add("  - " + e.getEmployeeCode() + " | " + e.getFullName() + " | " + e.getDepartment() + " | " + e.getStatus());
        }

        Office resolvedOffice = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId).orElse(null) : null;
        activityService.log("PDF Report exported", resolvedTitle + " (" + resolvedPeriod + ")",
                actor != null ? actor : "system", "report", superAdmin ? "SUPER_ADMIN" : "OFFICE", resolvedOffice);
        return buildMultiPagePdf(lines);
    }

    private double calculateUptimeRatio(int days) {
        Instant since = Instant.now().minus(days, ChronoUnit.DAYS);
        long total = uptimeCheckRepository.countByCheckedAtAfter(since);
        if (total == 0) {
            return 1.0;
        }
        long up = uptimeCheckRepository.countByCheckedAtAfterAndStatusIgnoreCase(since, "UP");
        return (double) up / total;
    }

    private String calculateUptimePercentLabel(int days) {
        Instant since = Instant.now().minus(days, ChronoUnit.DAYS);
        long total = uptimeCheckRepository.countByCheckedAtAfter(since);
        if (total == 0) {
            return "N/A (no SLA checks recorded)";
        }
        long up = uptimeCheckRepository.countByCheckedAtAfterAndStatusIgnoreCase(since, "UP");
        return String.format(Locale.ROOT, "%.2f%%", (up * 100.0) / total);
    }

    private LocalDate resolvePeriodStart(String period) {
        if (period == null) return null;
        String lower = period.toLowerCase(Locale.ROOT);
        LocalDate now = LocalDate.now();
        if (lower.contains("month")) return now.withDayOfMonth(1);
        if (lower.contains("quarter")) return now.minusMonths(3);
        if (lower.contains("year")) return now.withDayOfYear(1);
        return null;
    }

    private byte[] buildMultiPagePdf(List<String> lines) {
        int linesPerPage = 48;
        List<List<String>> pages = new ArrayList<>();
        for (int i = 0; i < lines.size(); i += linesPerPage) {
            pages.add(lines.subList(i, Math.min(lines.size(), i + linesPerPage)));
        }
        if (pages.isEmpty()) {
            pages.add(List.of("OMS Enterprise - Empty Report"));
        }

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        List<Integer> offsets = new ArrayList<>();
        writeAscii(out, "%PDF-1.4\n");

        int pageCount = pages.size();
        // Obj 1: Catalog, Obj 2: Pages, Obj 3: Font, then pairs (Page, Content) starting at 4
        offsets.add(out.size());
        writeAscii(out, "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

        StringBuilder kids = new StringBuilder();
        for (int i = 0; i < pageCount; i++) {
            if (i > 0) kids.append(' ');
            kids.append(4 + i * 2).append(" 0 R");
        }
        offsets.add(out.size());
        writeAscii(out, "2 0 obj\n<< /Type /Pages /Kids [" + kids + "] /Count " + pageCount + " >>\nendobj\n");

        offsets.add(out.size());
        writeAscii(out, "3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n");

        for (int i = 0; i < pageCount; i++) {
            int pageObj = 4 + i * 2;
            int contentObj = pageObj + 1;
            List<String> pageLines = pages.get(i);
            StringBuilder stream = new StringBuilder("BT\n/F1 10 Tf\n40 760 Td\n14 TL\n");
            for (int j = 0; j < pageLines.size(); j++) {
                String sanitized = sanitizePdfText(pageLines.get(j));
                stream.append(j == 0 ? "(" : "T* (").append(sanitized).append(") Tj\n");
            }
            stream.append("ET\n");
            byte[] streamBytes = stream.toString().getBytes(StandardCharsets.US_ASCII);

            offsets.add(out.size());
            writeAscii(out, pageObj + " 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
                    + "/Resources << /Font << /F1 3 0 R >> >> /Contents " + contentObj + " 0 R >>\nendobj\n");

            offsets.add(out.size());
            writeAscii(out, contentObj + " 0 obj\n<< /Length " + streamBytes.length + " >>\nstream\n");
            out.writeBytes(streamBytes);
            writeAscii(out, "\nendstream\nendobj\n");
        }

        int totalObjects = offsets.size() + 1;
        int xrefOffset = out.size();
        writeAscii(out, "xref\n0 " + totalObjects + "\n0000000000 65535 f \n");
        for (Integer offset : offsets) {
            writeAscii(out, String.format(Locale.ROOT, "%010d 00000 n \n", offset));
        }
        writeAscii(out, "trailer\n<< /Size " + totalObjects + " /Root 1 0 R >>\nstartxref\n" + xrefOffset + "\n%%EOF\n");
        return out.toByteArray();
    }

    private String sanitizePdfText(String text) {
        if (text == null) return "";
        StringBuilder sb = new StringBuilder();
        for (char c : text.toCharArray()) {
            if (c == '\\' || c == '(' || c == ')') sb.append('\\').append(c);
            else if (c >= 32 && c <= 126) sb.append(c);
            else sb.append(' ');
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
