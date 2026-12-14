package com.oms.app.service;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.ReportDtos.*;
import com.oms.app.model.Employee;
import com.oms.app.model.Office;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.util.List;

@Service
public class ReportService {

    private final OfficeRepository officeRepository;
    private final UserRepository userRepository;
    private final EmployeeRepository employeeRepository;
    private final ActivityRepository activityRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final ActivityService activityService;

    public ReportService(
            OfficeRepository officeRepository,
            UserRepository userRepository,
            EmployeeRepository employeeRepository,
            ActivityRepository activityRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            ActivityService activityService) {
        this.officeRepository = officeRepository;
        this.userRepository = userRepository;
        this.employeeRepository = employeeRepository;
        this.activityRepository = activityRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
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

    private String escape(String value) {
        if (value == null) return "\"\"";
        return "\"" + value.replace("\"", "\"\"") + "\"";
    }
}
