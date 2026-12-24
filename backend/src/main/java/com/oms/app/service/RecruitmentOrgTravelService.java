package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Employee;
import com.oms.app.repository.EmployeeRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

@Service
public class RecruitmentOrgTravelService {

    private final JdbcTemplate jdbc;
    private final EmployeeRepository employeeRepository;

    public RecruitmentOrgTravelService(JdbcTemplate jdbc, EmployeeRepository employeeRepository) {
        this.jdbc = jdbc;
        this.employeeRepository = employeeRepository;
    }

    // --- Module 36: Recruitment & ATS ---
    @Transactional
    public Map<String, Object> createJobPosting(String officeId, String jobCode, String title, String department,
                                                String employmentType, String location, int openings, String description, LocalDate closingDate) {
        String code = jobCode.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM job_postings WHERE UPPER(job_code) = ?", Integer.class, code);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Job code already exists: " + code);
        String id = "job-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO job_postings (id, office_id, job_code, title, department, employment_type, location, openings, description, status, closing_date)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'Open', ?)
                """, id, officeId, code, title.trim(), department.trim(),
                employmentType != null ? employmentType : "Full-Time", location, Math.max(1, openings), description, closingDate);
        return jdbc.queryForMap("SELECT * FROM job_postings WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listJobPostings(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM job_postings WHERE office_id = ? ORDER BY posted_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM job_postings ORDER BY posted_at DESC");
    }

    @Transactional
    public Map<String, Object> createCandidate(String fullName, String email, String phone, String currentCompany,
                                               BigDecimal experienceYears, String resumeUrl, String skills, String source) {
        String cleanEmail = email.trim().toLowerCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM candidates WHERE LOWER(email) = ?", Integer.class, cleanEmail);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Candidate email already exists: " + cleanEmail);
        String id = "cnd-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO candidates (id, full_name, email, phone, current_company, experience_years, resume_url, skills, source)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, fullName.trim(), cleanEmail, phone, currentCompany,
                experienceYears != null ? experienceYears : BigDecimal.ZERO, resumeUrl, skills, source != null ? source : "Direct");
        return jdbc.queryForMap("SELECT * FROM candidates WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listCandidates() {
        return jdbc.queryForList("SELECT * FROM candidates ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> applyToJob(String jobPostingId, String candidateId, String notes) {
        Integer dup = jdbc.queryForObject(
                "SELECT COUNT(*) FROM job_applications WHERE job_posting_id = ? AND candidate_id = ?", Integer.class, jobPostingId, candidateId);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Candidate has already applied to this job.");
        String id = "app-" + UUID.randomUUID();
        jdbc.update("INSERT INTO job_applications (id, job_posting_id, candidate_id, stage, notes) VALUES (?, ?, ?, 'Applied', ?)",
                id, jobPostingId, candidateId, notes);
        return jdbc.queryForMap("SELECT * FROM job_applications WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateApplicationStage(String applicationId, String stage, Integer rating, String notes) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM job_applications WHERE id = ?", applicationId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Application not found: " + applicationId);
        jdbc.update("UPDATE job_applications SET stage = ?, rating = COALESCE(?, rating), notes = COALESCE(?, notes), updated_at = NOW() WHERE id = ?",
                stage.trim(), rating, notes, applicationId);
        return jdbc.queryForMap("SELECT * FROM job_applications WHERE id = ?", applicationId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listApplications(String jobPostingId) {
        if (jobPostingId != null && !jobPostingId.isBlank()) {
            return jdbc.queryForList("""
                    SELECT a.*, c.full_name AS candidate_name, c.email AS candidate_email
                    FROM job_applications a JOIN candidates c ON c.id = a.candidate_id
                    WHERE a.job_posting_id = ? ORDER BY a.applied_at DESC
                    """, jobPostingId);
        }
        return jdbc.queryForList("""
                SELECT a.*, c.full_name AS candidate_name, j.title AS job_title
                FROM job_applications a
                JOIN candidates c ON c.id = a.candidate_id
                JOIN job_postings j ON j.id = a.job_posting_id
                ORDER BY a.applied_at DESC LIMIT 200
                """);
    }

    @Transactional
    public Map<String, Object> scheduleInterview(String applicationId, String interviewerUsername, String roundName, Instant scheduledAt, String meetingLink) {
        String id = "itv-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO interviews (id, application_id, interviewer_username, round_name, scheduled_at, meeting_link, status)
                VALUES (?, ?, ?, ?, ?, ?, 'Scheduled')
                """, id, applicationId, interviewerUsername.trim(), roundName.trim(), java.sql.Timestamp.from(scheduledAt), meetingLink);
        jdbc.update("UPDATE job_applications SET stage = 'Interview', updated_at = NOW() WHERE id = ?", applicationId);
        return jdbc.queryForMap("SELECT * FROM interviews WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getPipelineSummary() {
        return jdbc.queryForList("SELECT stage, COUNT(*) AS count FROM job_applications GROUP BY stage ORDER BY count DESC");
    }

    @Transactional
    public Map<String, Object> convertApplicationToOnboarding(String applicationId, LocalDate targetDate, String actor) {
        List<Map<String, Object>> apps = jdbc.queryForList("""
                SELECT a.*, c.full_name, c.email, c.phone, j.office_id, j.department, j.title AS job_title
                FROM job_applications a
                JOIN candidates c ON c.id = a.candidate_id
                JOIN job_postings j ON j.id = a.job_posting_id
                WHERE a.id = ?
                """, applicationId);
        if (apps.isEmpty()) throw new ResourceNotFoundException("Application not found: " + applicationId);
        Map<String, Object> app = apps.get(0);
        String officeId = String.valueOf(app.get("office_id"));
        String email = String.valueOf(app.get("email"));

        List<Map<String, Object>> existingEmps = jdbc.queryForList("SELECT id FROM employees WHERE LOWER(email) = LOWER(?)", email);
        String empId;
        if (existingEmps.isEmpty()) {
            empId = "emp-" + UUID.randomUUID();
            String code = "EMP-" + Math.abs(email.hashCode() % 90000 + 10000);
            jdbc.update("""
                    INSERT INTO employees (id, employee_code, full_name, email, phone, department, designation, office_id, status, joined_on)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Onboarding', ?)
                    """, empId, code, app.get("full_name"), email, app.get("phone"),
                    app.get("department"), app.get("job_title"), officeId, targetDate != null ? targetDate : LocalDate.now());
            jdbc.update("UPDATE offices SET employee_count = employee_count + 1 WHERE id = ?", officeId);
        } else {
            empId = String.valueOf(existingEmps.get(0).get("id"));
        }

        String wfId = "onb-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO onboarding_workflows (id, employee_id, office_id, workflow_type, target_date, owner_username, status, progress_percent, notes)
                VALUES (?, ?, ?, 'ONBOARDING', ?, ?, 'In Progress', 0, ?)
                """, wfId, empId, officeId, targetDate != null ? targetDate : LocalDate.now().plusDays(7),
                actor, "Converted from ATS application " + applicationId);
        jdbc.update("UPDATE job_applications SET stage = 'Hired', updated_at = NOW() WHERE id = ?", applicationId);
        return Map.of("employeeId", empId, "workflowId", wfId, "applicationId", applicationId, "stage", "Hired");
    }

    // --- Module 37: Org Chart & Hierarchy Visualizer ---
    @Transactional(readOnly = true)
    public Map<String, Object> getOrgChart(String officeId) {
        List<Employee> employees = (officeId != null && !officeId.isBlank())
                ? employeeRepository.findByOfficeId(officeId) : employeeRepository.findAll();

        Map<String, List<Employee>> byManager = new HashMap<>();
        Set<String> existingIds = new HashSet<>();
        employees.forEach(e -> existingIds.add(e.getId()));

        List<Employee> roots = new ArrayList<>();
        for (Employee e : employees) {
            if (e.getReportingManagerId() == null || e.getReportingManagerId().isBlank() || !existingIds.contains(e.getReportingManagerId())) {
                roots.add(e);
            } else {
                byManager.computeIfAbsent(e.getReportingManagerId(), k -> new ArrayList<>()).add(e);
            }
        }

        Map<String, Long> byDepartment = new LinkedHashMap<>();
        employees.forEach(e -> byDepartment.merge(e.getDepartment(), 1L, Long::sum));

        List<Map<String, Object>> tree = roots.stream()
                .map(r -> buildNode(r, byManager, new HashSet<>())).toList();
        return Map.of("totalEmployees", employees.size(), "departmentBreakdown", byDepartment, "hierarchy", tree);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getDirectReports(String managerEmployeeId) {
        return employeeRepository.findByReportingManagerIdOrderByFullNameAsc(managerEmployeeId).stream()
                .map(e -> Map.<String, Object>of(
                        "id", e.getId(), "employeeCode", e.getEmployeeCode(), "fullName", e.getFullName(),
                        "designation", e.getDesignation(), "department", e.getDepartment(), "status", e.getStatus()))
                .toList();
    }

    private Map<String, Object> buildNode(Employee emp, Map<String, List<Employee>> byManager, Set<String> visited) {
        Map<String, Object> node = new LinkedHashMap<>();
        node.put("id", emp.getId());
        node.put("employeeCode", emp.getEmployeeCode());
        node.put("fullName", emp.getFullName());
        node.put("designation", emp.getDesignation());
        node.put("department", emp.getDepartment());
        node.put("officeName", emp.getOffice() != null ? emp.getOffice().getName() : null);
        if (visited.add(emp.getId())) {
            List<Map<String, Object>> children = byManager.getOrDefault(emp.getId(), List.of()).stream()
                    .map(c -> buildNode(c, byManager, visited)).toList();
            node.put("directReports", children);
        } else {
            node.put("directReports", List.of());
        }
        return node;
    }

    // --- Module 38: Travel & Fleet Desk Management ---
    @Transactional
    public Map<String, Object> createTravelRequest(String username, String officeId, String origin, String destination,
                                                   LocalDate departureDate, LocalDate returnDate, String purpose,
                                                   BigDecimal estimatedBudget, String travelMode) {
        if (returnDate.isBefore(departureDate)) throw new BadRequestException("Return date cannot be before departure date.");
        List<Map<String, Object>> users = jdbc.queryForList(
                "SELECT id, office_id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", username, username);
        if (users.isEmpty()) throw new ResourceNotFoundException("User not found: " + username);
        String userId = String.valueOf(users.get(0).get("id"));
        String resolvedOffice = (officeId != null && !officeId.isBlank()) ? officeId : (String) users.get(0).get("office_id");
        String id = "trv-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO travel_requests (id, user_id, office_id, origin, destination, departure_date, return_date, purpose, estimated_budget, travel_mode, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Pending')
                """, id, userId, resolvedOffice, origin.trim(), destination.trim(), departureDate, returnDate, purpose.trim(),
                estimatedBudget != null ? estimatedBudget : BigDecimal.ZERO, travelMode != null ? travelMode : "Flight");
        return jdbc.queryForMap("SELECT * FROM travel_requests WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listTravelRequests(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM travel_requests WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM travel_requests ORDER BY created_at DESC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> reviewTravelRequest(String id, String status, String remarks, String actor) {
        jdbc.update("UPDATE travel_requests SET status = ?, reviewed_by = ?, reviewer_remarks = ? WHERE id = ?",
                status.trim(), actor, remarks, id);
        return jdbc.queryForMap("SELECT * FROM travel_requests WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> createVehicle(String officeId, String regNumber, String vehicleType, String makeModel,
                                             int capacity, int odometerKm, LocalDate insuranceExpiry) {
        String id = "veh-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO fleet_vehicles (id, office_id, registration_number, vehicle_type, make_model, capacity, odometer_km, status, insurance_expiry)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'Available', ?)
                """, id, officeId, regNumber.trim().toUpperCase(Locale.ROOT), vehicleType.trim(), makeModel.trim(),
                Math.max(1, capacity), Math.max(0, odometerKm), insuranceExpiry);
        return jdbc.queryForMap("SELECT * FROM fleet_vehicles WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listVehicles(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM fleet_vehicles WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM fleet_vehicles ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> assignVehicle(String vehicleId, String travelRequestId, String driverName,
                                             String assignedToUserId, LocalDate startDate, LocalDate endDate) {
        String id = "vas-" + UUID.randomUUID();
        List<Map<String, Object>> vehs = jdbc.queryForList("SELECT odometer_km, status FROM fleet_vehicles WHERE id = ?", vehicleId);
        if (vehs.isEmpty()) throw new ResourceNotFoundException("Vehicle not found: " + vehicleId);
        if (!"Available".equalsIgnoreCase(String.valueOf(vehs.get(0).get("status")))) {
            throw new BadRequestException("Vehicle is not currently available.");
        }
        jdbc.update("""
                INSERT INTO vehicle_assignments (id, vehicle_id, travel_request_id, driver_name, assigned_to_user_id, start_date, end_date, start_odometer, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Assigned')
                """, id, vehicleId, blankToNull(travelRequestId), driverName, blankToNull(assignedToUserId),
                startDate, endDate, vehs.get(0).get("odometer_km"));
        jdbc.update("UPDATE fleet_vehicles SET status = 'In Use' WHERE id = ?", vehicleId);
        return jdbc.queryForMap("SELECT * FROM vehicle_assignments WHERE id = ?", id);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
