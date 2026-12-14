package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.OfficeRequest;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.OfficeService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/offices")
public class OfficeController {

    private final OfficeService officeService;

    public OfficeController(OfficeService officeService) {
        this.officeService = officeService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<PagedResponse<OfficeResponse>>> listOffices(
            @RequestParam(required = false) String search,
            @RequestParam(required = false, defaultValue = "All") String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size,
            @RequestParam(defaultValue = "createdAt") String sortBy,
            @RequestParam(defaultValue = "desc") String sortDir) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeService.listOffices(search, status, page, size, sortBy, sortDir)));
    }

    @GetMapping("/selectable")
    public ResponseEntity<ApiResponse<List<OfficeResponse>>> listSelectableOffices() {
        return ResponseEntity.ok(ApiResponse.ok(officeService.listSelectableActiveOffices()));
    }

    @GetMapping("/verify-code/{code}")
    public ResponseEntity<ApiResponse<OfficeResponse>> verifyCode(@PathVariable String code) {
        return ResponseEntity.ok(ApiResponse.ok(officeService.getByCode(code)));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<OfficeResponse>> getOffice(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(officeService.getById(id)));
    }

    @PostMapping
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<OfficeResponse>> createOffice(
            @Valid @RequestBody OfficeRequest request,
            Authentication authentication) {
        OfficeResponse created = officeService.create(request, authentication.getName());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Office added successfully", created));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<OfficeResponse>> updateOffice(
            @PathVariable String id,
            @Valid @RequestBody OfficeRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Office updated successfully",
                officeService.update(id, request, authentication.getName())));
    }

    @PatchMapping("/{id}/status")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<OfficeResponse>> updateStatus(
            @PathVariable String id,
            @RequestBody Map<String, String> body,
            Authentication authentication) {
        String status = body.getOrDefault("status", "Active");
        return ResponseEntity.ok(ApiResponse.ok(
                "Office status updated",
                officeService.updateStatus(id, status, authentication.getName())));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteOffice(
            @PathVariable String id,
            Authentication authentication) {
        officeService.delete(id, authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("Office deleted successfully", null));
    }

    @PostMapping(value = "/{id}/logo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<OfficeResponse>> uploadLogo(
            @PathVariable String id,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Office logo uploaded successfully",
                officeService.uploadLogo(id, file, authentication.getName())));
    }

    @DeleteMapping("/{id}/logo")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<OfficeResponse>> deleteLogo(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Office logo deleted successfully",
                officeService.deleteLogo(id)));
    }
}
