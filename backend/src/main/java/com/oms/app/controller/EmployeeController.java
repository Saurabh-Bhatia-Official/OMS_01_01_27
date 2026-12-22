package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.EmployeeRequest;
import com.oms.app.dto.EmployeeResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.EmployeeService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/api/employees")
public class EmployeeController {

    private final EmployeeService employeeService;

    public EmployeeController(EmployeeService employeeService) {
        this.employeeService = employeeService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<PagedResponse<EmployeeResponse>>> listEmployees(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String search,
            @RequestParam(required = false, defaultValue = "All") String department,
            @RequestParam(required = false, defaultValue = "All") String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size,
            @RequestParam(defaultValue = "createdAt") String sortBy,
            @RequestParam(defaultValue = "desc") String sortDir) {
        return ResponseEntity.ok(ApiResponse.ok(
                employeeService.listEmployees(officeId, search, department, status, page, size, sortBy, sortDir)));
    }

    @GetMapping("/departments")
    public ResponseEntity<ApiResponse<List<String>>> listDepartments(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(employeeService.listDepartments(officeId)));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<EmployeeResponse>> getEmployee(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(employeeService.getById(id)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> createEmployee(
            @Valid @RequestBody EmployeeRequest request,
            Authentication authentication) {
        EmployeeResponse created = employeeService.create(request, authentication.getName());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Employee added successfully", created));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> updateEmployee(
            @PathVariable String id,
            @Valid @RequestBody EmployeeRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Employee updated successfully",
                employeeService.update(id, request, authentication.getName())));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteEmployee(
            @PathVariable String id,
            Authentication authentication) {
        employeeService.delete(id, authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("Employee deleted successfully", null));
    }

    @PostMapping(value = "/{id}/photo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> uploadPhoto(
            @PathVariable String id,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Employee photo uploaded successfully",
                employeeService.uploadPhoto(id, file, authentication.getName())));
    }

    @DeleteMapping("/{id}/photo")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> deletePhoto(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Employee photo deleted successfully",
                employeeService.deletePhoto(id)));
    }

    @PostMapping(value = "/{id}/document", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> uploadDocument(
            @PathVariable String id,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Employee document uploaded successfully",
                employeeService.uploadDocument(id, file, authentication.getName())));
    }

    @DeleteMapping("/{id}/document")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<EmployeeResponse>> deleteDocument(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Employee document deleted successfully",
                employeeService.deleteDocument(id)));
    }
}
