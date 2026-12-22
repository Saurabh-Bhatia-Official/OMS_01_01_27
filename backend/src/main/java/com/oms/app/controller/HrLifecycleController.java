package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.HrLifecycleService;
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
public class HrLifecycleController {

    private final HrLifecycleService service;

    public HrLifecycleController(HrLifecycleService service) {
        this.service = service;
    }

    public record WorkflowReq(@NotBlank String employeeId, @NotBlank String officeId, String workflowType, @NotNull LocalDate targetDate, String notes) {}
    public record ChecklistTaskReq(@NotBlank String title, String category, String assignedTo, LocalDate dueDate) {}
    public record OffboardingReq(@NotBlank String employeeId, @NotBlank String officeId, @NotNull LocalDate resignationDate, @NotNull LocalDate lastWorkingDay, String reason) {}
    public record ClearanceReq(Boolean assetClearanceDone, Boolean itAccessRevoked, Boolean finalSettlementDone, String exitInterviewNotes, String status) {}
    public record ReviewReq(@NotBlank String employeeId, @NotBlank String officeId, @NotBlank String cycleName, BigDecimal selfRating, BigDecimal managerRating, String strengths, String improvementAreas, String comments) {}
    public record ObjectiveReq(@NotBlank String officeId, String employeeId, @NotBlank String title, String description, @NotBlank String periodLabel) {}
    public record KeyResultReq(@NotBlank String title, @NotNull BigDecimal targetValue, BigDecimal currentValue, String unit) {}
    public record CourseReq(String officeId, @NotBlank String code, @NotBlank String title, String description, String category, BigDecimal durationHours, boolean mandatory, int passScore, String contentUrl) {}
    public record EnrollReq(@NotBlank String courseId, @NotBlank String employeeId, LocalDate dueDate) {}

    // --- Module 22: Onboarding & Offboarding ---
    @GetMapping("/onboarding/workflows")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listWorkflows(
            @RequestParam(required = false) String officeId, @RequestParam(required = false) String type) {
        return ResponseEntity.ok(ApiResponse.ok(service.listWorkflows(officeId, type)));
    }

    @PostMapping("/onboarding/workflows")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createWorkflow(@Valid @RequestBody WorkflowReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Workflow created",
                service.createWorkflow(req.employeeId(), req.officeId(), req.workflowType(), req.targetDate(), auth.getName(), req.notes())));
    }

    @GetMapping("/onboarding/workflows/{wfId}/tasks")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listChecklist(@PathVariable String wfId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listChecklistTasks(wfId)));
    }

    @PostMapping("/onboarding/workflows/{wfId}/tasks")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> addTask(@PathVariable String wfId, @Valid @RequestBody ChecklistTaskReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Checklist task added",
                service.addChecklistTask(wfId, req.title(), req.category(), req.assignedTo(), req.dueDate())));
    }

    @PatchMapping("/onboarding/tasks/{taskId}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> toggleTask(
            @PathVariable String taskId, @RequestBody Map<String, Boolean> body, Authentication auth) {
        boolean done = Boolean.TRUE.equals(body.get("completed"));
        return ResponseEntity.ok(ApiResponse.ok("Task updated", service.toggleChecklistTask(taskId, done, auth.getName())));
    }

    @GetMapping("/offboarding")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listOffboardings(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listOffboardings(officeId)));
    }

    @PostMapping("/offboarding")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createOffboarding(@Valid @RequestBody OffboardingReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Offboarding initiated",
                service.createOffboarding(req.employeeId(), req.officeId(), req.resignationDate(), req.lastWorkingDay(), req.reason())));
    }

    @PatchMapping("/offboarding/{id}/clearance")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateClearance(@PathVariable String id, @RequestBody ClearanceReq req) {
        return ResponseEntity.ok(ApiResponse.ok("Clearance updated",
                service.updateOffboardingClearance(id, req.assetClearanceDone(), req.itAccessRevoked(),
                        req.finalSettlementDone(), req.exitInterviewNotes(), req.status())));
    }

    // --- Module 23: Performance Appraisals & OKRs ---
    @GetMapping("/performance/reviews")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listReviews(
            @RequestParam(required = false) String officeId, @RequestParam(required = false) String employeeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listReviews(officeId, employeeId)));
    }

    @PostMapping("/performance/reviews")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createReview(@Valid @RequestBody ReviewReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Performance review saved",
                service.createReview(req.employeeId(), req.officeId(), auth.getName(), req.cycleName(),
                        req.selfRating(), req.managerRating(), req.strengths(), req.improvementAreas(), req.comments())));
    }

    @GetMapping("/okrs")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listObjectives(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listObjectives(officeId)));
    }

    @PostMapping("/okrs")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createObjective(@Valid @RequestBody ObjectiveReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("OKR objective created",
                service.createObjective(req.officeId(), req.employeeId(), req.title(), req.description(), req.periodLabel())));
    }

    @PostMapping("/okrs/{objectiveId}/key-results")
    public ResponseEntity<ApiResponse<Map<String, Object>>> addKeyResult(
            @PathVariable String objectiveId, @Valid @RequestBody KeyResultReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Key result added",
                service.addKeyResult(objectiveId, req.title(), req.targetValue(), req.currentValue(), req.unit())));
    }

    @PatchMapping("/okrs/key-results/{krId}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateKeyResult(
            @PathVariable String krId, @RequestBody Map<String, BigDecimal> body) {
        return ResponseEntity.ok(ApiResponse.ok("Key result progress updated",
                service.updateKeyResultProgress(krId, body.getOrDefault("currentValue", BigDecimal.ZERO))));
    }

    // --- Module 24: Training & Compliance Learning ---
    @GetMapping("/training/courses")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listCourses(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listCourses(officeId)));
    }

    @PostMapping("/training/courses")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createCourse(@Valid @RequestBody CourseReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Training course created",
                service.createCourse(req.officeId(), req.code(), req.title(), req.description(),
                        req.category(), req.durationHours(), req.mandatory(), req.passScore() == 0 ? 70 : req.passScore(), req.contentUrl())));
    }

    @PostMapping("/training/enrollments")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> enroll(@Valid @RequestBody EnrollReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Employee enrolled",
                service.enrollEmployee(req.courseId(), req.employeeId(), req.dueDate())));
    }

    @PatchMapping("/training/enrollments/{id}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateEnrollment(
            @PathVariable String id, @RequestBody Map<String, Integer> body) {
        return ResponseEntity.ok(ApiResponse.ok("Enrollment updated",
                service.updateEnrollment(id, body.getOrDefault("progressPercent", 0), body.get("assessmentScore"))));
    }

    @GetMapping("/training/compliance-summary")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> complianceSummary() {
        return ResponseEntity.ok(ApiResponse.ok(service.complianceSummary()));
    }
}
