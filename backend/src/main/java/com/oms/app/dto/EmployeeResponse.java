package com.oms.app.dto;

import com.oms.app.model.Employee;

import java.time.Instant;

public record EmployeeResponse(
        String id,
        String employeeCode,
        String fullName,
        String designation,
        String department,
        String email,
        String phone,
        String shift,
        String status,
        String officeId,
        String officeName,
        String photoUrl,
        String photoPublicId,
        String documentUrl,
        String documentPublicId,
        String documentName,
        String reportingManagerId,
        String reportingManagerName,
        Instant createdAt
) {
    public EmployeeResponse(
            String id, String employeeCode, String fullName, String designation,
            String department, String email, String phone, String shift, String status,
            String officeId, String officeName, String photoUrl, String photoPublicId,
            String documentUrl, String documentPublicId, String documentName, Instant createdAt) {
        this(id, employeeCode, fullName, designation, department, email, phone, shift, status,
                officeId, officeName, photoUrl, photoPublicId, documentUrl, documentPublicId,
                documentName, null, null, createdAt);
    }

    public static EmployeeResponse from(Employee employee) {
        return new EmployeeResponse(
                employee.getId(),
                employee.getEmployeeCode(),
                employee.getFullName(),
                employee.getDesignation(),
                employee.getDepartment(),
                employee.getEmail(),
                employee.getPhone(),
                employee.getShift(),
                employee.getStatus(),
                employee.getOffice().getId(),
                employee.getOffice().getName(),
                employee.getPhotoUrl(),
                employee.getPhotoPublicId(),
                employee.getDocumentUrl(),
                employee.getDocumentPublicId(),
                employee.getDocumentName(),
                employee.getReportingManagerId(),
                employee.getReportingManagerName(),
                employee.getCreatedAt()
        );
    }
}
