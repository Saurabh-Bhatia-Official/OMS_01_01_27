package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.ProjectTimesheetService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class ProjectTimesheetController {

    private final ProjectTimesheetService service;

    public ProjectTimesheetController(ProjectTimesheetService service) {
        this.service = service;
    }

    public record ProjectReq(@NotBlank String officeId, @NotBlank String code, @NotBlank String name,
                             String description, String leadUserId, String teamMembers, LocalDate startDate, LocalDate targetEndDate) {}
    public record SprintReq(@NotBlank String name, String goal, @NotNull LocalDate startDate, @NotNull LocalDate endDate) {}
    public record ProjectTaskReq(String sprintId, String assigneeUserId, @NotBlank String title, String description,
                                 String priority, Integer storyPoints, LocalDate dueDate) {}
    public record TimesheetReq(String officeId, String projectId, @NotNull LocalDate workDate,
                               @NotNull BigDecimal hoursLogged, boolean billable, @NotBlank String description) {}

    // --- Module 20: Projects & Sprints ---
    @GetMapping("/projects")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listProjects(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listProjects(officeId)));
    }

    @PostMapping("/projects")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createProject(@Valid @RequestBody ProjectReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Project created",
                service.createProject(req.officeId(), req.code(), req.name(), req.description(),
                        req.leadUserId(), req.teamMembers(), req.startDate(), req.targetEndDate())));
    }

    @GetMapping("/projects/{id}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getProject(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getProject(id)));
    }

    @PatchMapping("/projects/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateProjectStatus(
            @PathVariable String id, @RequestBody Map<String, String> body) {
        return ResponseEntity.ok(ApiResponse.ok("Project status updated",
                service.updateProjectStatus(id, body.getOrDefault("status", "Active"))));
    }

    @GetMapping("/projects/{projectId}/sprints")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSprints(@PathVariable String projectId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSprints(projectId)));
    }

    @PostMapping("/projects/{projectId}/sprints")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createSprint(
            @PathVariable String projectId, @Valid @RequestBody SprintReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Sprint created",
                service.createSprint(projectId, req.name(), req.goal(), req.startDate(), req.endDate())));
    }

    @PatchMapping("/sprints/{sprintId}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateSprintStatus(
            @PathVariable String sprintId, @RequestBody Map<String, String> body) {
        return ResponseEntity.ok(ApiResponse.ok("Sprint status updated",
                service.updateSprintStatus(sprintId, body.getOrDefault("status", "Active"))));
    }

    @GetMapping("/projects/{projectId}/tasks")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listProjectTasks(
            @PathVariable String projectId, @RequestParam(required = false) String sprintId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listProjectTasks(projectId, sprintId)));
    }

    @PostMapping("/projects/{projectId}/tasks")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createProjectTask(
            @PathVariable String projectId, @Valid @RequestBody ProjectTaskReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Project task created",
                service.createProjectTask(projectId, req.sprintId(), req.assigneeUserId(), req.title(),
                        req.description(), req.priority(), req.storyPoints(), req.dueDate())));
    }

    @PatchMapping("/project-tasks/{taskId}/status")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateTaskStatus(
            @PathVariable String taskId, @RequestBody Map<String, String> body) {
        return ResponseEntity.ok(ApiResponse.ok("Task status updated",
                service.updateProjectTaskStatus(taskId, body.getOrDefault("status", "Done"))));
    }

    // --- Module 21: Timesheets ---
    @PostMapping("/timesheets")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createTimesheet(
            @Valid @RequestBody TimesheetReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Timesheet submitted",
                service.createTimesheet(auth.getName(), req.officeId(), req.projectId(),
                        req.workDate(), req.hoursLogged(), req.billable(), req.description())));
    }

    @GetMapping("/timesheets")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listTimesheets(
            @RequestParam(defaultValue = "false") boolean all,
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String status,
            Authentication auth) {
        boolean includeAll = all && auth.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().contains("ADMIN") || a.getAuthority().contains("MANAGER"));
        return ResponseEntity.ok(ApiResponse.ok(service.listTimesheets(auth.getName(), includeAll, officeId, status)));
    }

    @PatchMapping("/timesheets/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reviewTimesheet(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Timesheet reviewed",
                service.reviewTimesheet(id, body.getOrDefault("status", "Approved"), body.get("remarks"), auth.getName())));
    }

    @GetMapping("/timesheets/summary")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSummary(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getTimesheetSummary(officeId)));
    }
}
