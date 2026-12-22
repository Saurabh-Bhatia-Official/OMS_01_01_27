package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.AssetHelpdeskVisitorService;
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
public class AssetHelpdeskVisitorController {

    private final AssetHelpdeskVisitorService service;

    public AssetHelpdeskVisitorController(AssetHelpdeskVisitorService service) {
        this.service = service;
    }

    public record AssetReq(@NotBlank String officeId, @NotBlank String assetTag, String serialNumber,
                           @NotBlank String name, @NotBlank String category, String brand, String model,
                           LocalDate purchaseDate, BigDecimal purchaseCost, LocalDate warrantyExpiry, String notes) {}
    public record AssignAssetReq(@NotBlank String employeeId, String notes) {}
    public record MaintenanceReq(@NotBlank String issueSummary, String vendorName, @NotNull LocalDate serviceDate, BigDecimal cost, String notes) {}
    public record TicketReq(String officeId, @NotBlank String category, String priority, @NotBlank String subject, @NotBlank String description) {}
    public record TicketUpdateReq(String assignedToUserId, String status, String resolutionNotes) {}
    public record CommentReq(@NotBlank String body, boolean internal) {}
    public record VisitorReq(@NotBlank String officeId, @NotBlank String visitorName, String company, String email,
                             @NotBlank String phone, @NotBlank String purpose, String hostEmployeeId, String hostName, String badgeCode, String notes) {}

    // --- Module 27: Assets ---
    @GetMapping("/assets")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listAssets(
            @RequestParam(required = false) String officeId, @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listAssets(officeId, status)));
    }

    @PostMapping("/assets")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createAsset(@Valid @RequestBody AssetReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Asset registered",
                service.createAsset(req.officeId(), req.assetTag(), req.serialNumber(), req.name(),
                        req.category(), req.brand(), req.model(), req.purchaseDate(), req.purchaseCost(), req.warrantyExpiry(), req.notes())));
    }

    @PostMapping("/assets/{assetId}/assign")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> assignAsset(
            @PathVariable String assetId, @Valid @RequestBody AssignAssetReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Asset assigned", service.assignAsset(assetId, req.employeeId(), req.notes(), auth.getName())));
    }

    @PostMapping("/assets/{assetId}/return")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> returnAsset(
            @PathVariable String assetId, @RequestBody(required = false) Map<String, String> body) {
        return ResponseEntity.ok(ApiResponse.ok("Asset returned", service.returnAsset(assetId, body != null ? body.get("notes") : null)));
    }

    @PostMapping("/assets/{assetId}/maintenance")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> addMaintenance(
            @PathVariable String assetId, @Valid @RequestBody MaintenanceReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Maintenance scheduled",
                service.addAssetMaintenance(assetId, req.issueSummary(), req.vendorName(), req.serviceDate(), req.cost(), req.notes())));
    }

    // --- Module 28: Helpdesk ---
    @PostMapping("/helpdesk/tickets")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createTicket(@Valid @RequestBody TicketReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Ticket created",
                service.createTicket(auth.getName(), req.officeId(), req.category(), req.priority(), req.subject(), req.description())));
    }

    @GetMapping("/helpdesk/tickets")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listTickets(
            @RequestParam(required = false) String officeId, @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listTickets(officeId, status)));
    }

    @PatchMapping("/helpdesk/tickets/{ticketId}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateTicket(
            @PathVariable String ticketId, @RequestBody TicketUpdateReq req) {
        return ResponseEntity.ok(ApiResponse.ok("Ticket updated",
                service.updateTicket(ticketId, req.assignedToUserId(), req.status(), req.resolutionNotes())));
    }

    @GetMapping("/helpdesk/tickets/{ticketId}/comments")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listComments(@PathVariable String ticketId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listTicketComments(ticketId)));
    }

    @PostMapping("/helpdesk/tickets/{ticketId}/comments")
    public ResponseEntity<ApiResponse<Map<String, Object>>> addComment(
            @PathVariable String ticketId, @Valid @RequestBody CommentReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Comment added",
                service.addTicketComment(ticketId, auth.getName(), req.body(), req.internal())));
    }

    // --- Module 29: Visitors ---
    @PostMapping("/visitors/check-in")
    public ResponseEntity<ApiResponse<Map<String, Object>>> checkInVisitor(@Valid @RequestBody VisitorReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Visitor checked in",
                service.checkInVisitor(req.officeId(), req.visitorName(), req.company(), req.email(),
                        req.phone(), req.purpose(), req.hostEmployeeId(), req.hostName(), req.badgeCode(), req.notes())));
    }

    @PostMapping("/visitors/{id}/check-out")
    public ResponseEntity<ApiResponse<Map<String, Object>>> checkOutVisitor(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok("Visitor checked out", service.checkOutVisitor(id)));
    }

    @GetMapping("/visitors")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listVisitors(
            @RequestParam(required = false) String officeId, @RequestParam(defaultValue = "false") boolean activeOnly) {
        return ResponseEntity.ok(ApiResponse.ok(service.listVisitors(officeId, activeOnly)));
    }
}
