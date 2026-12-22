package com.oms.app.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record EmployeeRequest(
        @NotBlank(message = "Employee ID is required")
        String employeeCode,

        @NotBlank(message = "Full name is required")
        String fullName,

        @NotBlank(message = "Designation is required")
        String designation,

        @NotBlank(message = "Department is required")
        String department,

        @NotBlank(message = "Email is required")
        @Email(message = "Enter a valid email address")
        String email,

        @NotBlank(message = "Phone number is required")
        String phone,

        @NotBlank(message = "Shift is required")
        String shift,

        String status,

        @NotBlank(message = "Office ID is required")
        String officeId,

        String reportingManagerId,
        String reportingManagerName
) {
    public EmployeeRequest(
            String employeeCode, String fullName, String designation, String department,
            String email, String phone, String shift, String status, String officeId) {
        this(employeeCode, fullName, designation, department, email, phone, shift, status, officeId, null, null);
    }
}
