package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.RecruitmentOrgTravelService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class RecruitmentOrgTravelController {

    private final RecruitmentOrgTravelService service;

    public RecruitmentOrgTravelController(RecruitmentOrgTravelService service) {
        this.service = service;
    }

    public record JobReq(@NotBlank String officeId, @NotBlank String jobCode, @NotBlank String title, @NotBlank String department, String employmentType, String location, int openings, String description, LocalDate closingDate) {}
    public record CandidateReq(@NotBlank String fullName, @NotBlank String email, String phone, String currentCompany, BigDecimal experienceYears, String resumeUrl, String skills, String source) {}
    public record ApplyReq(@NotBlank String jobPostingId, @NotBlank String candidateId, String notes) {}
    public record InterviewReq(@NotBlank String applicationId, @NotBlank String interviewerUsername, @NotBlank String roundName, @NotNull Instant scheduledAt, String meetingLink) {}
    public record TravelReq(String officeId, @NotBlank String origin, @NotBlank String destination, @NotNull LocalDate departureDate, @NotNull LocalDate returnDate, @NotBlank String purpose, BigDecimal estimatedBudget, String travelMode) {}
    public record VehicleReq(@NotBlank String officeId, @NotBlank String registrationNumber, @NotBlank String vehicleType, @NotBlank String makeModel, int capacity, int odometerKm, LocalDate insuranceExpiry) {}
    public record VehicleAssignReq(String travelRequestId, String driverName, String assignedToUserId, @NotNull LocalDate startDate, @NotNull LocalDate endDate) {}

    // --- Module 36: Recruitment & ATS ---
    @GetMapping("/ats/jobs")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listJobs(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listJobPostings(officeId)));
    }

    @PostMapping("/ats/jobs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createJob(@Valid @RequestBody JobReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Job posting created",
                service.createJobPosting(req.officeId(), req.jobCode(), req.title(), req.department(),
                        req.employmentType(), req.location(), req.openings(), req.description(), req.closingDate())));
    }

    @GetMapping("/ats/candidates")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listCandidates() {
        return ResponseEntity.ok(ApiResponse.ok(service.listCandidates()));
    }

    @PostMapping("/ats/candidates")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createCandidate(@Valid @RequestBody CandidateReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Candidate added",
                service.createCandidate(req.fullName(), req.email(), req.phone(), req.currentCompany(),
                        req.experienceYears(), req.resumeUrl(), req.skills(), req.source())));
    }

    @PostMapping("/ats/applications")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> apply(@Valid @RequestBody ApplyReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Application recorded",
                service.applyToJob(req.jobPostingId(), req.candidateId(), req.notes())));
    }

    @GetMapping("/ats/applications")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listApplications(@RequestParam(required = false) String jobPostingId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listApplications(jobPostingId)));
    }

    @PatchMapping("/ats/applications/{id}/stage")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateStage(@PathVariable String id, @RequestBody Map<String, Object> body) {
        Integer rating = body.get("rating") instanceof Number n ? n.intValue() : null;
        return ResponseEntity.ok(ApiResponse.ok("Stage updated",
                service.updateApplicationStage(id, String.valueOf(body.getOrDefault("stage", "Screening")),
                        rating, body.get("notes") != null ? String.valueOf(body.get("notes")) : null)));
    }

    @PostMapping("/ats/interviews")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> scheduleInterview(@Valid @RequestBody InterviewReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Interview scheduled",
                service.scheduleInterview(req.applicationId(), req.interviewerUsername(), req.roundName(), req.scheduledAt(), req.meetingLink())));
    }

    @GetMapping("/ats/pipeline")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> pipeline() {
        return ResponseEntity.ok(ApiResponse.ok(service.getPipelineSummary()));
    }

    @PostMapping("/ats/applications/{id}/convert-to-onboarding")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> convertToOnboarding(
            @PathVariable String id,
            @RequestBody(required = false) Map<String, String> body,
            Authentication auth) {
        LocalDate target = (body != null && body.get("targetDate") != null && !body.get("targetDate").isBlank())
                ? LocalDate.parse(body.get("targetDate")) : LocalDate.now().plusDays(7);
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Candidate converted to onboarding",
                service.convertApplicationToOnboarding(id, target, auth != null ? auth.getName() : "admin")));
    }

    // --- Module 37: Org Chart & Hierarchy Visualizer ---
    @GetMapping("/org-chart")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getOrgChart(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getOrgChart(officeId)));
    }

    @GetMapping("/org-chart/direct-reports/{managerEmployeeId}")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> getDirectReports(@PathVariable String managerEmployeeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getDirectReports(managerEmployeeId)));
    }

    // --- Module 38: Travel & Fleet Desk ---
    @PostMapping("/travel/requests")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createTravel(@Valid @RequestBody TravelReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Travel request submitted",
                service.createTravelRequest(auth.getName(), req.officeId(), req.origin(), req.destination(),
                        req.departureDate(), req.returnDate(), req.purpose(), req.estimatedBudget(), req.travelMode())));
    }

    @GetMapping("/travel/requests")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listTravel(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listTravelRequests(officeId)));
    }

    @PatchMapping("/travel/requests/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reviewTravel(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Travel request updated",
                service.reviewTravelRequest(id, body.getOrDefault("status", "Approved"), body.get("remarks"), auth.getName())));
    }

    @GetMapping("/fleet/vehicles")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listVehicles(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listVehicles(officeId)));
    }

    @PostMapping("/fleet/vehicles")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createVehicle(@Valid @RequestBody VehicleReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Vehicle registered",
                service.createVehicle(req.officeId(), req.registrationNumber(), req.vehicleType(),
                        req.makeModel(), req.capacity(), req.odometerKm(), req.insuranceExpiry())));
    }

    @PostMapping("/fleet/vehicles/{vehicleId}/assign")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> assignVehicle(
            @PathVariable String vehicleId, @Valid @RequestBody VehicleAssignReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Vehicle assigned",
                service.assignVehicle(vehicleId, req.travelRequestId(), req.driverName(),
                        req.assignedToUserId(), req.startDate(), req.endDate())));
    }
}
