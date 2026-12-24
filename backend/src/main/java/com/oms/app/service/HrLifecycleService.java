package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.*;

@Service
public class HrLifecycleService {

    private final JdbcTemplate jdbc;

    public HrLifecycleService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // --- Module 22: Onboarding & Offboarding ---
    @Transactional
    public Map<String, Object> createWorkflow(String employeeId, String officeId, String workflowType,
                                              LocalDate targetDate, String ownerUsername, String notes) {
        String id = "onb-" + UUID.randomUUID();
        String type = workflowType != null ? workflowType.trim().toUpperCase(Locale.ROOT) : "ONBOARDING";
        jdbc.update("""
                INSERT INTO onboarding_workflows (id, employee_id, office_id, workflow_type, target_date, owner_username, status, progress_percent, notes)
                VALUES (?, ?, ?, ?, ?, ?, 'In Progress', 0, ?)
                """, id, employeeId, officeId, type, targetDate, ownerUsername, notes);
        return jdbc.queryForMap("SELECT * FROM onboarding_workflows WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listWorkflows(String officeId, String type) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM onboarding_workflows WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        if (type != null && !type.isBlank()) {
            return jdbc.queryForList("SELECT * FROM onboarding_workflows WHERE UPPER(workflow_type) = UPPER(?) ORDER BY created_at DESC", type);
        }
        return jdbc.queryForList("SELECT * FROM onboarding_workflows ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> addChecklistTask(String workflowId, String title, String category, String assignedTo, LocalDate dueDate) {
        String id = "obt-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO onboarding_tasks (id, workflow_id, title, category, assigned_to, due_date, is_completed)
                VALUES (?, ?, ?, ?, ?, ?, FALSE)
                """, id, workflowId, title.trim(), category != null ? category.trim() : "HR", assignedTo, dueDate);
        recalcOnboardingProgress(workflowId);
        return jdbc.queryForMap("SELECT * FROM onboarding_tasks WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> toggleChecklistTask(String taskId, boolean completed, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT workflow_id FROM onboarding_tasks WHERE id = ?", taskId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Checklist task not found: " + taskId);
        String wfId = String.valueOf(rows.get(0).get("workflow_id"));
        jdbc.update("UPDATE onboarding_tasks SET is_completed = ?, completed_by = ?, completed_at = CASE WHEN ? THEN NOW() ELSE NULL END WHERE id = ?",
                completed, completed ? actor : null, completed, taskId);
        recalcOnboardingProgress(wfId);
        return jdbc.queryForMap("SELECT * FROM onboarding_tasks WHERE id = ?", taskId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listChecklistTasks(String workflowId) {
        return jdbc.queryForList("SELECT * FROM onboarding_tasks WHERE workflow_id = ? ORDER BY created_at ASC", workflowId);
    }

    private void recalcOnboardingProgress(String wfId) {
        Integer total = jdbc.queryForObject("SELECT COUNT(*) FROM onboarding_tasks WHERE workflow_id = ?", Integer.class, wfId);
        Integer done = jdbc.queryForObject("SELECT COUNT(*) FROM onboarding_tasks WHERE workflow_id = ? AND is_completed = TRUE", Integer.class, wfId);
        int pct = (total == null || total == 0) ? 0 : (int) Math.round(((done == null ? 0 : done) * 100.0) / total);
        String status = pct == 100 ? "Completed" : "In Progress";
        jdbc.update("UPDATE onboarding_workflows SET progress_percent = ?, status = ?, updated_at = NOW() WHERE id = ?", pct, status, wfId);
    }

    @Transactional
    public Map<String, Object> createOffboarding(String employeeId, String officeId, LocalDate resignationDate, LocalDate lastWorkingDay, String reason) {
        if (lastWorkingDay.isBefore(resignationDate)) throw new BadRequestException("Last working day cannot be before resignation date.");
        String id = "offb-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO offboarding_records (id, employee_id, office_id, resignation_date, last_working_day, reason, status)
                VALUES (?, ?, ?, ?, ?, ?, 'Initiated')
                """, id, employeeId, officeId, resignationDate, lastWorkingDay, reason);
        return jdbc.queryForMap("SELECT * FROM offboarding_records WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateOffboardingClearance(String id, Boolean assetClearance, Boolean itRevoked, Boolean settlementDone, String notes, String status) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM offboarding_records WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Offboarding record not found: " + id);
        Map<String, Object> cur = rows.get(0);
        boolean asset = assetClearance != null ? assetClearance : Boolean.TRUE.equals(cur.get("asset_clearance_done"));
        boolean it = itRevoked != null ? itRevoked : Boolean.TRUE.equals(cur.get("it_access_revoked"));
        boolean settlement = settlementDone != null ? settlementDone : Boolean.TRUE.equals(cur.get("final_settlement_done"));
        String nextStatus = status != null && !status.isBlank() ? status.trim()
                : (asset && it && settlement ? "Completed" : "In Progress");
        jdbc.update("""
                UPDATE offboarding_records
                SET asset_clearance_done = ?, it_access_revoked = ?, final_settlement_done = ?,
                    exit_interview_notes = COALESCE(?, exit_interview_notes), status = ?, updated_at = NOW()
                WHERE id = ?
                """, asset, it, settlement, notes, nextStatus, id);

        // Cross-module integration: Offboarding -> Asset Return & IT Access Revocation
        String employeeId = String.valueOf(cur.get("employee_id"));
        if (asset) {
            jdbc.update("""
                    UPDATE assets
                    SET status = 'Available', assigned_to_employee_id = NULL, assigned_at = NULL, updated_at = NOW()
                    WHERE assigned_to_employee_id = ?
                    """, employeeId);
        }
        if (it) {
            jdbc.update("""
                    UPDATE user_sessions SET is_active = FALSE, revoked_at = NOW()
                    WHERE user_id IN (
                        SELECT u.id FROM users u JOIN employees e ON LOWER(u.email) = LOWER(e.email) WHERE e.id = ?
                    ) AND is_active = TRUE
                    """, employeeId);
        }
        if ("Completed".equalsIgnoreCase(nextStatus)) {
            jdbc.update("UPDATE employees SET status = 'Exited', updated_at = NOW() WHERE id = ?", employeeId);
        }
        return jdbc.queryForMap("SELECT * FROM offboarding_records WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listOffboardings(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM offboarding_records WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM offboarding_records ORDER BY created_at DESC");
    }

    // --- Module 23: Performance Appraisals & OKRs ---
    @Transactional
    public Map<String, Object> createReview(String employeeId, String officeId, String reviewerUsername,
                                            String cycleName, BigDecimal selfRating, BigDecimal managerRating,
                                            String strengths, String improvementAreas, String comments) {
        String id = "rev-" + UUID.randomUUID();
        BigDecimal finalRating = (selfRating != null && managerRating != null)
                ? selfRating.multiply(BigDecimal.valueOf(0.3)).add(managerRating.multiply(BigDecimal.valueOf(0.7))).setScale(2, RoundingMode.HALF_UP)
                : managerRating;
        String status = managerRating != null ? "Reviewed" : "Draft";
        jdbc.update("""
                INSERT INTO performance_reviews (id, employee_id, office_id, reviewer_username, cycle_name,
                    self_rating, manager_rating, final_rating, strengths, improvement_areas, comments, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, employeeId, officeId, reviewerUsername, cycleName.trim(),
                selfRating, managerRating, finalRating, strengths, improvementAreas, comments, status);
        return jdbc.queryForMap("SELECT * FROM performance_reviews WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listReviews(String officeId, String employeeId) {
        if (employeeId != null && !employeeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM performance_reviews WHERE employee_id = ? ORDER BY created_at DESC", employeeId);
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM performance_reviews WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM performance_reviews ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> createObjective(String officeId, String employeeId, String title, String description, String periodLabel) {
        String id = "okr-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO okr_objectives (id, office_id, employee_id, title, description, period_label, progress_percent, status)
                VALUES (?, ?, ?, ?, ?, ?, 0, 'On Track')
                """, id, officeId, blankToNull(employeeId), title.trim(), description, periodLabel.trim());
        return jdbc.queryForMap("SELECT * FROM okr_objectives WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listObjectives(String officeId) {
        List<Map<String, Object>> objs = (officeId != null && !officeId.isBlank())
                ? jdbc.queryForList("SELECT * FROM okr_objectives WHERE office_id = ? ORDER BY created_at DESC", officeId)
                : jdbc.queryForList("SELECT * FROM okr_objectives ORDER BY created_at DESC");
        List<Map<String, Object>> out = new ArrayList<>();
        for (Map<String, Object> o : objs) {
            Map<String, Object> copy = new LinkedHashMap<>(o);
            copy.put("keyResults", jdbc.queryForList("SELECT * FROM okr_key_results WHERE objective_id = ?", o.get("id")));
            out.add(copy);
        }
        return out;
    }

    @Transactional
    public Map<String, Object> addKeyResult(String objectiveId, String title, BigDecimal targetValue, BigDecimal currentValue, String unit) {
        String id = "kr-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO okr_key_results (id, objective_id, title, target_value, current_value, unit)
                VALUES (?, ?, ?, ?, ?, ?)
                """, id, objectiveId, title.trim(), targetValue, currentValue != null ? currentValue : BigDecimal.ZERO,
                unit != null ? unit.trim() : "%");
        recalcOkrProgress(objectiveId);
        return jdbc.queryForMap("SELECT * FROM okr_key_results WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateKeyResultProgress(String krId, BigDecimal currentValue) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT objective_id FROM okr_key_results WHERE id = ?", krId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Key result not found: " + krId);
        String objId = String.valueOf(rows.get(0).get("objective_id"));
        jdbc.update("UPDATE okr_key_results SET current_value = ?, updated_at = NOW() WHERE id = ?", currentValue, krId);
        recalcOkrProgress(objId);
        return jdbc.queryForMap("SELECT * FROM okr_key_results WHERE id = ?", krId);
    }

    private void recalcOkrProgress(String objId) {
        List<Map<String, Object>> krs = jdbc.queryForList("SELECT target_value, current_value FROM okr_key_results WHERE objective_id = ?", objId);
        if (krs.isEmpty()) return;
        double sum = 0;
        for (Map<String, Object> kr : krs) {
            double target = ((Number) kr.get("target_value")).doubleValue();
            double cur = ((Number) kr.get("current_value")).doubleValue();
            double pct = target <= 0 ? 0 : Math.min(100.0, Math.max(0, (cur / target) * 100.0));
            sum += pct;
        }
        int avg = (int) Math.round(sum / krs.size());
        String status = avg >= 100 ? "Completed" : (avg >= 70 ? "On Track" : (avg >= 40 ? "At Risk" : "Behind"));
        jdbc.update("UPDATE okr_objectives SET progress_percent = ?, status = ?, updated_at = NOW() WHERE id = ?", avg, status, objId);
    }

    // --- Module 24: Training & Compliance Learning ---
    @Transactional
    public Map<String, Object> createCourse(String officeId, String code, String title, String description,
                                            String category, BigDecimal durationHours, boolean mandatory, int passScore, String contentUrl) {
        String cleanCode = code.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM training_courses WHERE UPPER(code) = ?", Integer.class, cleanCode);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Course code already exists: " + cleanCode);
        String id = "crs-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO training_courses (id, office_id, code, title, description, category, duration_hours, is_mandatory, pass_score, content_url, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, TRUE)
                """, id, blankToNull(officeId), cleanCode, title.trim(), description,
                category != null ? category.trim() : "Compliance",
                durationHours != null ? durationHours : BigDecimal.ONE,
                mandatory, Math.max(1, Math.min(100, passScore)), contentUrl);
        return jdbc.queryForMap("SELECT * FROM training_courses WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listCourses(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM training_courses WHERE office_id IS NULL OR office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM training_courses ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> enrollEmployee(String courseId, String employeeId, LocalDate dueDate) {
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM training_enrollments WHERE course_id = ? AND employee_id = ?", Integer.class, courseId, employeeId);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Employee is already enrolled in this course.");
        String id = "enr-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO training_enrollments (id, course_id, employee_id, status, progress_percent, due_date)
                VALUES (?, ?, ?, 'Enrolled', 0, ?)
                """, id, courseId, employeeId, dueDate);
        return jdbc.queryForMap("SELECT * FROM training_enrollments WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateEnrollment(String enrollmentId, int progressPercent, Integer assessmentScore) {
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT e.course_id, c.pass_score FROM training_enrollments e JOIN training_courses c ON c.id = e.course_id WHERE e.id = ?", enrollmentId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Enrollment not found: " + enrollmentId);
        int passScore = ((Number) rows.get(0).get("pass_score")).intValue();
        int pct = Math.max(0, Math.min(100, progressPercent));
        String status = "In Progress";
        boolean completed = false;
        if (assessmentScore != null) {
            if (assessmentScore >= passScore) {
                status = "Completed";
                pct = 100;
                completed = true;
            } else {
                status = "Failed";
            }
        } else if (pct == 100) {
            status = "Completed";
            completed = true;
        }
        jdbc.update("""
                UPDATE training_enrollments
                SET progress_percent = ?, assessment_score = COALESCE(?, assessment_score), status = ?,
                    completed_at = CASE WHEN ? THEN NOW() ELSE completed_at END
                WHERE id = ?
                """, pct, assessmentScore, status, completed, enrollmentId);
        return jdbc.queryForMap("SELECT * FROM training_enrollments WHERE id = ?", enrollmentId);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> complianceSummary() {
        return jdbc.queryForMap("""
                SELECT COUNT(*) AS total_enrollments,
                       COALESCE(SUM(CASE WHEN status = 'Completed' THEN 1 ELSE 0 END), 0) AS completed_count,
                       COALESCE(SUM(CASE WHEN status = 'Failed' THEN 1 ELSE 0 END), 0) AS failed_count,
                       COALESCE(SUM(CASE WHEN status <> 'Completed' AND due_date < CURRENT_DATE THEN 1 ELSE 0 END), 0) AS overdue_count
                FROM training_enrollments
                """);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
