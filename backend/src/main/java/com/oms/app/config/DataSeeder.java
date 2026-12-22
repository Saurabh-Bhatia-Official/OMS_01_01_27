package com.oms.app.config;

import com.oms.app.model.*;
import com.oms.app.repository.*;
import com.oms.app.service.RbacService;
import com.oms.app.service.SystemBackupService;
import com.oms.app.service.WorkspaceConfigService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;

@Configuration
public class DataSeeder {

    private static final Logger log = LoggerFactory.getLogger(DataSeeder.class);

    @Bean
    CommandLineRunner seedDatabase(
            OfficeRepository officeRepository,
            UserRepository userRepository,
            EmployeeRepository employeeRepository,
            ActivityRepository activityRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            AttendanceRecordRepository attendanceRepository,
            HolidayRepository holidayRepository,
            ShiftDefinitionRepository shiftRepository,
            ShiftRosterRepository rosterRepository,
            AppNotificationRepository notificationRepository,
            SystemBackupRepository backupRepository,
            WorkspaceConfigService workspaceConfigService,
            RbacService rbacService,
            SystemBackupService systemBackupService,
            PasswordEncoder passwordEncoder) {
        return args -> {
            if (officeRepository.count() == 0) {
                seedInitialData(
                        officeRepository, userRepository, employeeRepository,
                        activityRepository, taskRepository, meetingRepository,
                        noticeRepository, attendanceRepository, passwordEncoder
                );
                log.info("Initialized Neon PostgreSQL OMS baseline records.");
            }
            seedExtendedModules(
                    officeRepository, employeeRepository, holidayRepository,
                    shiftRepository, rosterRepository, notificationRepository,
                    backupRepository, workspaceConfigService, rbacService, systemBackupService
            );
        };
    }

    @Transactional
    protected void seedExtendedModules(
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            HolidayRepository holidayRepository,
            ShiftDefinitionRepository shiftRepository,
            ShiftRosterRepository rosterRepository,
            AppNotificationRepository notificationRepository,
            SystemBackupRepository backupRepository,
            WorkspaceConfigService workspaceConfigService,
            RbacService rbacService,
            SystemBackupService systemBackupService) {

        workspaceConfigService.getOrCreateSettings(null);
        rbacService.ensureDefaultsSeeded();

        Office hq = officeRepository.findById("off-1").orElseGet(() ->
                officeRepository.findAll().stream().findFirst().orElse(null));

        if (holidayRepository.count() == 0) {
            int year = LocalDate.now().getYear();
            holidayRepository.saveAll(List.of(
                    makeHoliday(null, LocalDate.of(year, 1, 26), "Republic Day", "Public", "National Holiday"),
                    makeHoliday(null, LocalDate.of(year, 8, 15), "Independence Day", "Public", "National Holiday"),
                    makeHoliday(null, LocalDate.of(year, 10, 2), "Gandhi Jayanti", "Public", "National Holiday"),
                    makeHoliday(hq, LocalDate.of(year, 11, 1), "Karnataka Rajyotsava", "Regional", "Bengaluru HQ Regional Holiday")
            ));
        }

        if (shiftRepository.count() == 0) {
            ShiftDefinition s1 = makeShift(hq, "Morning Shift", "Standard", "09:00", "17:30", 15, 120);
            ShiftDefinition s2 = makeShift(hq, "General Shift", "Flexible", "10:00", "18:30", 20, 120);
            ShiftDefinition s3 = makeShift(hq, "Evening Rotational", "Rotational", "14:00", "22:30", 15, 120);
            shiftRepository.saveAll(List.of(s1, s2, s3));

            if (hq != null && rosterRepository.count() == 0) {
                List<Employee> emps = employeeRepository.findAll();
                LocalDate today = LocalDate.now();
                if (!emps.isEmpty()) {
                    ShiftRoster r1 = new ShiftRoster();
                    r1.setOffice(hq);
                    r1.setEmployee(emps.get(0));
                    r1.setShift(s1);
                    r1.setRosterDate(today);
                    r1.setCoverageStatus("Confirmed");
                    r1.setNotes("Primary morning lead coverage");
                    rosterRepository.save(r1);
                }
                if (emps.size() > 1) {
                    ShiftRoster r2 = new ShiftRoster();
                    r2.setOffice(hq);
                    r2.setEmployee(emps.get(1));
                    r2.setShift(s2);
                    r2.setRosterDate(today);
                    r2.setCoverageStatus("Scheduled");
                    r2.setNotes("HR & Ops floor coverage");
                    rosterRepository.save(r2);
                }
            }
        }

        if (notificationRepository.count() == 0) {
            AppNotification n1 = new AppNotification();
            n1.setOffice(hq);
            n1.setTitle("Workspace Calendar Active");
            n1.setMessage("Organization working days, grace-period rules, and holiday calendar are synced.");
            n1.setCategory("SYSTEM");
            AppNotification n2 = new AppNotification();
            n2.setOffice(hq);
            n2.setTitle("Monthly Reports Available");
            n2.setMessage("Punctuality and Leave Utilization PDF/CSV reports are ready.");
            n2.setCategory("REPORT");
            notificationRepository.saveAll(List.of(n1, n2));
        }

        if (backupRepository.count() == 0) {
            systemBackupService.createBackup("SCHEDULED", "oms-init");
        }
    }

    @Transactional
    protected void seedInitialData(
            OfficeRepository officeRepository,
            UserRepository userRepository,
            EmployeeRepository employeeRepository,
            ActivityRepository activityRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            AttendanceRecordRepository attendanceRepository,
            PasswordEncoder passwordEncoder) {

        Instant now = Instant.now();

        Office off1 = makeOffice("off-1", "Headquarters (India)", "102488901234", "Bengaluru, Karnataka", "Aarav Sharma", "hq@oms-enterprise.in", "+91 80 4421 8900", 68, 3250, "Active", "Headquarters", now.minus(320, ChronoUnit.DAYS));
        Office off2 = makeOffice("off-2", "Mumbai Branch Office", "482910374651", "Mumbai, Maharashtra", "Priya Nair", "mumbai@oms-enterprise.in", "+91 22 6120 4500", 36, 940, "Active", "Branch", now.minus(265, ChronoUnit.DAYS));
        Office off3 = makeOffice("off-3", "Client Regional Office", "990123456789", "Hyderabad, Telangana", "Rohan Mehta", "regional@oms-enterprise.in", "+91 40 3012 7788", 28, 615, "Active", "Regional", now.minus(210, ChronoUnit.DAYS));
        Office off4 = makeOffice("off-4", "Delhi NCR Operations Hub", "331209485712", "Gurugram, Haryana", "Vikram Malhotra", "ncr@oms-enterprise.in", "+91 124 419 2200", 24, 510, "Active", "Regional", now.minus(190, ChronoUnit.DAYS));
        Office off5 = makeOffice("off-5", "Chennai Tech Center", "554012938471", "Chennai, Tamil Nadu", "Divya Krishnan", "chennai@oms-enterprise.in", "+91 44 2815 9034", 22, 480, "Active", "Branch", now.minus(175, ChronoUnit.DAYS));
        Office off6 = makeOffice("off-6", "Pune Delivery Office", "672019384756", "Pune, Maharashtra", "Siddharth Kulkarni", "pune@oms-enterprise.in", "+91 20 6721 1140", 16, 390, "Active", "Branch", now.minus(150, ChronoUnit.DAYS));
        Office off7 = makeOffice("off-7", "Kolkata East Zone Office", "719283746501", "Kolkata, West Bengal", "Ananya Chatterjee", "kolkata@oms-enterprise.in", "+91 33 4002 5890", 14, 275, "Active", "Regional", now.minus(120, ChronoUnit.DAYS));
        Office off8 = makeOffice("off-8", "Ahmedabad West Hub", "810293847562", "Ahmedabad, Gujarat", "Karan Patel", "ahmedabad@oms-enterprise.in", "+91 79 2640 8821", 11, 220, "Active", "Branch", now.minus(95, ChronoUnit.DAYS));
        Office off9 = makeOffice("off-9", "Kochi Coastal Branch", "920183746123", "Kochi, Kerala", "Meera Menon", "kochi@oms-enterprise.in", "+91 484 239 4410", 8, 165, "Active", "Branch", now.minus(70, ChronoUnit.DAYS));
        Office off10 = makeOffice("off-10", "Jaipur North Support", "112233445566", "Jaipur, Rajasthan", "Devendra Rathore", "jaipur@oms-enterprise.in", "+91 141 274 3309", 7, 140, "Inactive", "Branch", now.minus(55, ChronoUnit.DAYS));
        Office off11 = makeOffice("off-11", "Chandigarh Satellite Office", "223344556677", "Chandigarh, Punjab", "Simran Gill", "chandigarh@oms-enterprise.in", "+91 172 501 2948", 6, 110, "Active", "Branch", now.minus(35, ChronoUnit.DAYS));
        Office off12 = makeOffice("off-12", "Indore Central Desk", "334455667788", "Indore, Madhya Pradesh", "Nikhil Verma", "indore@oms-enterprise.in", "+91 731 408 7123", 5, 95, "Active", "Branch", now.minus(18, ChronoUnit.DAYS));

        officeRepository.saveAll(List.of(off1, off2, off3, off4, off5, off6, off7, off8, off9, off10, off11, off12));

        String adminHash = passwordEncoder.encode("Admin@123");
        String userHash = passwordEncoder.encode("User@123");

        User u1 = makeUser("usr-1", "Aarav Sharma", "superadmin", "aarav.sharma@oms-enterprise.in", adminHash, "Super Admin", off1, "Active", now.minus(12, ChronoUnit.MINUTES));
        User u2 = makeUser("usr-2", "Priya Nair", "priya.nair", "priya.nair@oms-enterprise.in", adminHash, "Office Admin", off2, "Active", now.minus(45, ChronoUnit.MINUTES));
        User u3 = makeUser("usr-3", "Rohan Mehta", "rohan.mehta", "rohan.mehta@oms-enterprise.in", userHash, "Manager", off3, "Active", now.minus(2, ChronoUnit.HOURS));
        User u4 = makeUser("usr-4", "Sneha Kapoor", "user@oms.com", "user@oms.com", userHash, "Staff", off1, "Active", now.minus(3, ChronoUnit.HOURS));
        User u5 = makeUser("usr-5", "Vikram Malhotra", "vikram.m", "vikram.malhotra@oms-enterprise.in", adminHash, "Office Admin", off4, "Active", now.minus(5, ChronoUnit.HOURS));
        User u6 = makeUser("usr-6", "Divya Krishnan", "divya.k", "divya.krishnan@oms-enterprise.in", userHash, "Manager", off5, "Active", now.minus(1, ChronoUnit.DAYS));
        User u7 = makeUser("usr-7", "Siddharth Kulkarni", "siddharth.k", "siddharth.k@oms-enterprise.in", userHash, "Manager", off6, "Active", now.minus(28, ChronoUnit.HOURS));
        User u8 = makeUser("usr-8", "Ananya Chatterjee", "ananya.c", "ananya.c@oms-enterprise.in", adminHash, "Office Admin", off7, "Active", now.minus(2, ChronoUnit.DAYS));
        User u9 = makeUser("usr-9", "Devendra Rathore", "devendra.r", "devendra.r@oms-enterprise.in", userHash, "Staff", off10, "Suspended", now.minus(14, ChronoUnit.DAYS));
        User u10 = makeUser("usr-10", "Meera Menon", "meera.m", "meera.menon@oms-enterprise.in", userHash, "Manager", off9, "Active", now.minus(9, ChronoUnit.HOURS));

        userRepository.saveAll(List.of(u1, u2, u3, u4, u5, u6, u7, u8, u9, u10));

        employeeRepository.saveAll(List.of(
                makeEmployee("emp-1", "EMP-1001", "Arjun Deshmukh", "Senior Operations Lead", "Operations", "arjun.d@oms-enterprise.in", "+91 98201 11223", "Morning (09:00 - 17:30)", "Active", off1),
                makeEmployee("emp-2", "EMP-1002", "Neha Verma", "HR Business Partner", "Human Resources", "neha.v@oms-enterprise.in", "+91 98201 22334", "General (10:00 - 18:30)", "Active", off1),
                makeEmployee("emp-3", "EMP-1003", "Rahul Subramanian", "Lead Systems Engineer", "Engineering", "rahul.s@oms-enterprise.in", "+91 98201 33445", "Morning (09:00 - 17:30)", "Active", off1),
                makeEmployee("emp-4", "EMP-1004", "Pooja Joshi", "Financial Controller", "Finance", "pooja.j@oms-enterprise.in", "+91 98201 44556", "General (10:00 - 18:30)", "On Leave", off1),
                makeEmployee("emp-5", "EMP-1005", "Kabir Khanna", "Facility Coordinator", "Administration", "kabir.k@oms-enterprise.in", "+91 98201 55667", "Evening (14:00 - 22:30)", "Active", off1),
                makeEmployee("emp-6", "EMP-1006", "Ishita Banerjee", "Product Analyst", "Engineering", "ishita.b@oms-enterprise.in", "+91 98201 66778", "Morning (09:00 - 17:30)", "Active", off1),
                makeEmployee("emp-7", "EMP-2001", "Ritesh Sawant", "Branch Operations Specialist", "Operations", "ritesh.s@oms-enterprise.in", "+91 98202 77889", "Morning (09:00 - 17:30)", "Active", off2),
                makeEmployee("emp-8", "EMP-2002", "Sanya Mirza", "Client Success Manager", "Client Relations", "sanya.m@oms-enterprise.in", "+91 98202 88990", "General (10:00 - 18:30)", "Active", off2),
                makeEmployee("emp-9", "EMP-3001", "Tarun Reddy", "Regional Account Lead", "Client Relations", "tarun.r@oms-enterprise.in", "+91 98203 99001", "Morning (09:00 - 17:30)", "Active", off3),
                makeEmployee("emp-10", "EMP-3002", "Lakshmi Prasad", "Payroll Executive", "Finance", "lakshmi.p@oms-enterprise.in", "+91 98203 10112", "General (10:00 - 18:30)", "Inactive", off3)
        ));

        activityRepository.saveAll(List.of(
                makeActivity("act-1", "New office registered", "Indore Central Desk (Code: 3344-5566-7788) activated", "Aarav Sharma", "office", "SUPER_ADMIN", off12, now.minus(18, ChronoUnit.MINUTES)),
                makeActivity("act-2", "Role permissions updated", "Priya Nair assigned Office Admin for Mumbai Branch Office", "System Admin", "user", "SUPER_ADMIN", off2, now.minus(70, ChronoUnit.MINUTES)),
                makeActivity("act-3", "Monthly compliance report generated", "Q4 Multi-Branch Attendance & Uptime summary exported", "Automated Scheduler", "report", "SUPER_ADMIN", null, now.minus(3, ChronoUnit.HOURS)),
                makeActivity("act-4", "System health check completed", "All 12 office nodes synchronized in Neon PostgreSQL", "OMS Monitor", "system", "SUPER_ADMIN", null, now.minus(6, ChronoUnit.HOURS)),
                makeActivity("oact-1", "Morning shift attendance finalized", "Employees checked in across Operations & Engineering", "Arjun Deshmukh", "employee", "OFFICE", off1, now.minus(25, ChronoUnit.MINUTES)),
                makeActivity("oact-2", "Weekly leadership sync scheduled", "Conference Room A • 14 attendees confirmed", "Neha Verma", "system", "OFFICE", off1, now.minus(2, ChronoUnit.HOURS))
        ));

        LocalDate today = LocalDate.now();
        taskRepository.saveAll(List.of(
                makeTask("tsk-1", off1, u4, "Submit weekly report", "Compile weekly operations metrics", today, "High", "Pending"),
                makeTask("tsk-2", off1, u4, "Update project documentation", "Review API integration notes", today.plusDays(2), "Medium", "Pending"),
                makeTask("tsk-3", off1, u4, "Review team proposal", "Approve branch staffing plan", today.plusDays(4), "Low", "Pending")
        ));

        meetingRepository.saveAll(List.of(
                makeMeeting("mtg-1", off1, "Team Stand-up Meeting", "10:30 AM – 11:00 AM", "Conference Room A", today, true),
                makeMeeting("mtg-2", off1, "Client Review Call", "02:00 PM – 03:00 PM", "4 Participants", today, false),
                makeMeeting("mtg-3", off1, "Sprint Planning", "04:00 PM – 05:00 PM", "Today", today, false)
        ));

        noticeRepository.saveAll(List.of(
                makeNotice("ntc-1", null, "Holiday Notice", "Office will remain closed on the upcoming regional holiday.", now),
                makeNotice("ntc-2", off1, "Policy Update", "Updated hybrid WFH policy is now available in HR Portal.", now.minus(1, ChronoUnit.DAYS)),
                makeNotice("ntc-3", off1, "Training Session", "Mandatory security & compliance training scheduled this month.", now.minus(2, ChronoUnit.DAYS))
        ));

        AttendanceRecord rec = new AttendanceRecord();
        rec.setId("att-seed-1");
        rec.setUser(u4);
        rec.setOffice(off1);
        rec.setWorkDate(today.minusDays(1));
        rec.setCheckInTime(now.minus(1, ChronoUnit.DAYS));
        rec.setCheckOutTime(now.minus(16, ChronoUnit.HOURS));
        rec.setStatus("On Time");
        attendanceRepository.save(rec);
    }

    private Holiday makeHoliday(Office office, LocalDate date, String name, String type, String desc) {
        Holiday h = new Holiday();
        h.setOffice(office);
        h.setHolidayDate(date);
        h.setName(name);
        h.setHolidayType(type);
        h.setDescription(desc);
        return h;
    }

    private ShiftDefinition makeShift(Office office, String name, String type, String start, String end, int grace, int halfDay) {
        ShiftDefinition s = new ShiftDefinition();
        s.setOffice(office);
        s.setName(name);
        s.setShiftType(type);
        s.setStartTime(start);
        s.setEndTime(end);
        s.setGracePeriodMinutes(grace);
        s.setHalfDayThresholdMinutes(halfDay);
        return s;
    }

    private Office makeOffice(String id, String name, String code, String location, String manager,
                              String email, String phone, int userCount, int employeeCount,
                              String status, String type, Instant createdAt) {
        Office o = new Office();
        o.setId(id);
        o.setName(name);
        o.setCode(code);
        o.setLocation(location);
        o.setManagerName(manager);
        o.setEmail(email);
        o.setPhone(phone);
        o.setUserCount(userCount);
        o.setEmployeeCount(employeeCount);
        o.setStatus(status);
        o.setType(type);
        o.setCreatedAt(createdAt);
        o.setUpdatedAt(createdAt);
        return o;
    }

    private User makeUser(String id, String fullName, String username, String email, String hash,
                          String role, Office office, String status, Instant lastLogin) {
        User u = new User();
        u.setId(id);
        u.setFullName(fullName);
        u.setUsername(username);
        u.setEmail(email);
        u.setPasswordHash(hash);
        u.setRole(role);
        u.setOffice(office);
        u.setOfficeName(office.getName());
        u.setStatus(status);
        u.setLastLogin(lastLogin);
        return u;
    }

    private Employee makeEmployee(String id, String code, String fullName, String designation,
                                  String department, String email, String phone, String shift,
                                  String status, Office office) {
        Employee e = new Employee();
        e.setId(id);
        e.setEmployeeCode(code);
        e.setFullName(fullName);
        e.setDesignation(designation);
        e.setDepartment(department);
        e.setEmail(email);
        e.setPhone(phone);
        e.setShift(shift);
        e.setStatus(status);
        e.setOffice(office);
        return e;
    }

    private Activity makeActivity(String id, String title, String subtitle, String actor,
                                  String category, String scope, Office office, Instant createdAt) {
        Activity a = new Activity();
        a.setId(id);
        a.setTitle(title);
        a.setSubtitle(subtitle);
        a.setActor(actor);
        a.setCategory(category);
        a.setScope(scope);
        a.setOffice(office);
        a.setCreatedAt(createdAt);
        return a;
    }

    private OfficeTask makeTask(String id, Office office, User assignedTo, String title,
                                String desc, LocalDate dueDate, String priority, String status) {
        OfficeTask t = new OfficeTask();
        t.setId(id);
        t.setOffice(office);
        t.setAssignedTo(assignedTo);
        t.setTitle(title);
        t.setDescription(desc);
        t.setDueDate(dueDate);
        t.setPriority(priority);
        t.setStatus(status);
        return t;
    }

    private OfficeMeeting makeMeeting(String id, Office office, String title, String timeSlot,
                                      String detail, LocalDate date, boolean highlighted) {
        OfficeMeeting m = new OfficeMeeting();
        m.setId(id);
        m.setOffice(office);
        m.setTitle(title);
        m.setTimeSlot(timeSlot);
        m.setLocationOrDetail(detail);
        m.setMeetingDate(date);
        m.setHighlighted(highlighted);
        return m;
    }

    private OfficeNotice makeNotice(String id, Office office, String title, String detail, Instant publishedAt) {
        OfficeNotice n = new OfficeNotice();
        n.setId(id);
        n.setOffice(office);
        n.setTitle(title);
        n.setDetail(detail);
        n.setPublishedAt(publishedAt);
        return n;
    }
}
