package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

@Service
public class ProjectTimesheetService {

    private final JdbcTemplate jdbc;

    public ProjectTimesheetService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // --- Module 20: Projects & Sprints ---
    @Transactional(readOnly = true)
    public List<Map<String, Object>> listProjects(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM projects WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM projects ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> createProject(String officeId, String code, String name, String description,
                                             String leadUserId, String teamMembers, LocalDate startDate, LocalDate targetEndDate) {
        String cleanCode = code.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM projects WHERE UPPER(code) = ?", Integer.class, cleanCode);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Project code already exists: " + cleanCode);
        String id = "prj-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO projects (id, office_id, code, name, description, lead_user_id, team_members, status, start_date, target_end_date, progress_percent)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'Active', ?, ?, 0)
                """, id, officeId, cleanCode, name.trim(), description, blankToNull(leadUserId), teamMembers, startDate, targetEndDate);
        return getProject(id);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getProject(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM projects WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Project not found: " + id);
        return rows.get(0);
    }

    @Transactional
    public Map<String, Object> updateProjectStatus(String id, String status) {
        getProject(id);
        jdbc.update("UPDATE projects SET status = ?, updated_at = NOW() WHERE id = ?", status.trim(), id);
        return getProject(id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSprints(String projectId) {
        return jdbc.queryForList("SELECT * FROM sprints WHERE project_id = ? ORDER BY start_date ASC", projectId);
    }

    @Transactional
    public Map<String, Object> createSprint(String projectId, String name, String goal, LocalDate startDate, LocalDate endDate) {
        getProject(projectId);
        if (endDate.isBefore(startDate)) throw new BadRequestException("Sprint end date cannot be before start date.");
        String id = "spr-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sprints (id, project_id, name, goal, start_date, end_date, status)
                VALUES (?, ?, ?, ?, ?, ?, 'Planned')
                """, id, projectId, name.trim(), goal, startDate, endDate);
        return jdbc.queryForMap("SELECT * FROM sprints WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateSprintStatus(String sprintId, String status) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM sprints WHERE id = ?", sprintId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Sprint not found: " + sprintId);
        jdbc.update("UPDATE sprints SET status = ? WHERE id = ?", status.trim(), sprintId);
        return jdbc.queryForMap("SELECT * FROM sprints WHERE id = ?", sprintId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listProjectTasks(String projectId, String sprintId) {
        if (sprintId != null && !sprintId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM project_tasks WHERE project_id = ? AND sprint_id = ? ORDER BY created_at DESC", projectId, sprintId);
        }
        return jdbc.queryForList("SELECT * FROM project_tasks WHERE project_id = ? ORDER BY created_at DESC", projectId);
    }

    @Transactional
    public Map<String, Object> createProjectTask(String projectId, String sprintId, String assigneeUserId,
                                                 String title, String description, String priority, Integer storyPoints, LocalDate dueDate) {
        getProject(projectId);
        String id = "ptk-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO project_tasks (id, project_id, sprint_id, assignee_user_id, title, description, priority, status, story_points, due_date)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'Todo', ?, ?)
                """, id, projectId, blankToNull(sprintId), blankToNull(assigneeUserId), title.trim(),
                description, priority != null && !priority.isBlank() ? priority.trim() : "Medium",
                storyPoints != null ? Math.max(0, storyPoints) : 1, dueDate);
        recalculateProjectProgress(projectId);
        return jdbc.queryForMap("SELECT * FROM project_tasks WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateProjectTaskStatus(String taskId, String status) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM project_tasks WHERE id = ?", taskId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Project task not found: " + taskId);
        String projectId = String.valueOf(rows.get(0).get("project_id"));
        jdbc.update("UPDATE project_tasks SET status = ?, updated_at = NOW() WHERE id = ?", status.trim(), taskId);
        recalculateProjectProgress(projectId);
        return jdbc.queryForMap("SELECT * FROM project_tasks WHERE id = ?", taskId);
    }

    private void recalculateProjectProgress(String projectId) {
        Integer total = jdbc.queryForObject("SELECT COUNT(*) FROM project_tasks WHERE project_id = ?", Integer.class, projectId);
        Integer done = jdbc.queryForObject("SELECT COUNT(*) FROM project_tasks WHERE project_id = ? AND LOWER(status) IN ('done','completed')", Integer.class, projectId);
        int pct = (total == null || total == 0) ? 0 : (int) Math.round(((done == null ? 0 : done) * 100.0) / total);
        jdbc.update("UPDATE projects SET progress_percent = ?, updated_at = NOW() WHERE id = ?", pct, projectId);
    }

    // --- Module 21: Timesheets & Work-Hour Logging ---
    @Transactional
    public Map<String, Object> createTimesheet(String username, String officeId, String projectId,
                                               LocalDate workDate, BigDecimal hoursLogged, boolean billable, String description) {
        if (hoursLogged == null || hoursLogged.compareTo(BigDecimal.ZERO) <= 0 || hoursLogged.compareTo(BigDecimal.valueOf(24)) > 0) {
            throw new BadRequestException("Hours logged must be between 0.1 and 24.");
        }
        Map<String, Object> user = findUserByUsername(username);
        String userId = String.valueOf(user.get("id"));
        String resolvedOffice = (officeId != null && !officeId.isBlank()) ? officeId : (String) user.get("office_id");
        if (resolvedOffice == null) throw new BadRequestException("Office ID is required.");

        BigDecimal dayTotal = jdbc.queryForObject(
                "SELECT COALESCE(SUM(hours_logged), 0) FROM timesheets WHERE user_id = ? AND work_date = ? AND status <> 'Rejected'",
                BigDecimal.class, userId, workDate);
        if (dayTotal != null && dayTotal.add(hoursLogged).compareTo(BigDecimal.valueOf(24)) > 0) {
            throw new BadRequestException("Total logged hours for " + workDate + " cannot exceed 24 hours.");
        }

        String id = "tms-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO timesheets (id, user_id, office_id, project_id, work_date, hours_logged, billable, description, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Submitted')
                """, id, userId, resolvedOffice, blankToNull(projectId), workDate, hoursLogged, billable, description.trim());
        return jdbc.queryForMap("SELECT * FROM timesheets WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listTimesheets(String username, boolean all, String officeId, String status) {
        if (!all) {
            Map<String, Object> user = findUserByUsername(username);
            return jdbc.queryForList("SELECT * FROM timesheets WHERE user_id = ? ORDER BY work_date DESC, created_at DESC", user.get("id"));
        }
        if (officeId != null && !officeId.isBlank() && status != null && !status.isBlank()) {
            return jdbc.queryForList("SELECT * FROM timesheets WHERE office_id = ? AND LOWER(status) = LOWER(?) ORDER BY work_date DESC", officeId, status);
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM timesheets WHERE office_id = ? ORDER BY work_date DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM timesheets ORDER BY work_date DESC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> reviewTimesheet(String id, String status, String remarks, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM timesheets WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Timesheet not found: " + id);
        String normalized = "approved".equalsIgnoreCase(status) ? "Approved"
                : ("rejected".equalsIgnoreCase(status) ? "Rejected" : "Submitted");
        jdbc.update("UPDATE timesheets SET status = ?, approved_by = ?, reviewer_remarks = ?, reviewed_at = NOW(), updated_at = NOW() WHERE id = ?",
                normalized, actor, remarks, id);
        return jdbc.queryForMap("SELECT * FROM timesheets WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getTimesheetSummary(String officeId) {
        String filter = (officeId != null && !officeId.isBlank()) ? " WHERE office_id = ?" : "";
        Object[] args = (officeId != null && !officeId.isBlank()) ? new Object[]{officeId} : new Object[]{};
        return jdbc.queryForMap("""
                SELECT COUNT(*) AS entry_count,
                       COALESCE(SUM(hours_logged), 0) AS total_hours,
                       COALESCE(SUM(CASE WHEN billable THEN hours_logged ELSE 0 END), 0) AS billable_hours,
                       COALESCE(SUM(CASE WHEN status = 'Approved' THEN hours_logged ELSE 0 END), 0) AS approved_hours
                FROM timesheets
                """ + filter, args);
    }

    private Map<String, Object> findUserByUsername(String username) {
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT id, office_id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", username, username);
        if (rows.isEmpty()) throw new ResourceNotFoundException("User not found: " + username);
        return rows.get(0);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
