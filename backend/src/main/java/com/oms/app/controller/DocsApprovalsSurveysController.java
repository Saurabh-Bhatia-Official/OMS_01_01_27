package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.DocsApprovalsSurveysService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class DocsApprovalsSurveysController {

    private final DocsApprovalsSurveysService service;

    public DocsApprovalsSurveysController(DocsApprovalsSurveysService service) {
        this.service = service;
    }

    public record DocVersionReq(@NotBlank String fileName, @NotBlank String secureUrl, String publicId, long fileSize, String changeSummary) {}
    public record SigReq(@NotBlank String mediaFileId, String officeId, @NotBlank String signerName, @NotBlank String signerEmail, String provider, String message, Instant expiresAt) {}
    public record WorkflowReq(String officeId, @NotBlank String name, @NotBlank String moduleName, List<Map<String, Object>> steps) {}
    public record StartApprovalReq(@NotBlank String workflowId, String officeId, @NotBlank String referenceId, String summary) {}
    public record SurveyReq(String officeId, @NotBlank String title, String description, boolean anonymous, LocalDate closesAt, List<Map<String, Object>> questions) {}

    // --- Module 33: Document Versioning & E-Signatures ---
    @GetMapping("/documents/{mediaFileId}/details")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getDocumentDetails(@PathVariable String mediaFileId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getDocumentDetails(mediaFileId)));
    }

    @PostMapping(value = "/documents/{mediaFileId}/versions/upload", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> uploadVersion(
            @PathVariable String mediaFileId,
            @RequestPart("file") MultipartFile file,
            @RequestParam(required = false, defaultValue = "Uploaded new version") String changeSummary,
            Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("New document version uploaded",
                service.uploadDocumentVersion(mediaFileId, file, changeSummary, auth.getName())));
    }

    @PostMapping("/documents/{mediaFileId}/versions")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createVersion(
            @PathVariable String mediaFileId, @Valid @RequestBody DocVersionReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Document version created",
                service.createDocumentVersion(mediaFileId, req.fileName(), req.secureUrl(), req.publicId(),
                        req.fileSize(), req.changeSummary(), auth.getName())));
    }

    @GetMapping("/documents/{mediaFileId}/versions")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listVersions(@PathVariable String mediaFileId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listDocumentVersions(mediaFileId)));
    }

    @PostMapping("/signatures")
    public ResponseEntity<ApiResponse<Map<String, Object>>> requestSignature(@Valid @RequestBody SigReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Signature request created",
                service.requestSignature(req.mediaFileId(), req.officeId(), req.signerName(), req.signerEmail(),
                        req.provider(), req.message(), req.expiresAt(), auth.getName())));
    }

    @GetMapping("/signatures")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSignatures(@RequestParam(required = false) String mediaFileId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSignatureRequests(mediaFileId)));
    }

    @PatchMapping("/signatures/{id}/status")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateSignatureStatus(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Signature status updated",
                service.updateSignatureStatus(id, body.getOrDefault("status", "SIGNED"), auth != null ? auth.getName() : "system")));
    }

    // --- Module 34: Multi-Level Approval Workflows ---
    @PostMapping("/approvals/workflows")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createWorkflow(@Valid @RequestBody WorkflowReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Approval workflow created",
                service.createWorkflow(req.officeId(), req.name(), req.moduleName(), req.steps(), auth.getName())));
    }

    @GetMapping("/approvals/workflows")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listWorkflows(@RequestParam(required = false) String moduleName) {
        return ResponseEntity.ok(ApiResponse.ok(service.listWorkflows(moduleName)));
    }

    @PostMapping("/approvals/instances")
    public ResponseEntity<ApiResponse<Map<String, Object>>> startInstance(@Valid @RequestBody StartApprovalReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Approval instance started",
                service.startApprovalInstance(req.workflowId(), req.officeId(), req.referenceId(), req.summary(), auth.getName())));
    }

    @GetMapping("/approvals/instances")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listInstances(@RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listApprovalInstances(status)));
    }

    @PostMapping("/approvals/instances/{id}/action")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> actOnInstance(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Approval action recorded",
                service.actOnApprovalInstance(id, body.getOrDefault("decision", "Approved"), body.get("comments"), auth.getName())));
    }

    // --- Module 35: Pulse Surveys ---
    @PostMapping("/surveys")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createSurvey(@Valid @RequestBody SurveyReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Survey created",
                service.createSurvey(req.officeId(), req.title(), req.description(), req.anonymous(),
                        req.closesAt(), req.questions(), auth.getName())));
    }

    @GetMapping("/surveys")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSurveys(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSurveys(officeId)));
    }

    @GetMapping("/surveys/{id}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSurvey(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getSurveyWithQuestions(id)));
    }

    @PostMapping("/surveys/{id}/responses")
    public ResponseEntity<ApiResponse<Map<String, Object>>> submitResponses(
            @PathVariable String id, @RequestBody List<Map<String, Object>> answers, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Survey response submitted",
                service.submitSurveyResponses(id, auth.getName(), answers)));
    }

    @GetMapping("/surveys/{id}/results")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getResults(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getSurveyResults(id)));
    }
}
