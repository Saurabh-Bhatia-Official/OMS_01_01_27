package com.oms.app.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record OfficeRequest(
        @NotBlank(message = "Office name is required")
        String name,

        @NotBlank(message = "12-digit office code is required")
        @Pattern(regexp = "^\\d{12}$", message = "Code must be exactly 12 numeric digits")
        String code,

        @NotBlank(message = "Location is required")
        String location,

        @NotBlank(message = "Manager name is required")
        String managerName,

        @NotBlank(message = "Email is required")
        @Email(message = "Enter a valid email address")
        String email,

        @NotBlank(message = "Phone number is required")
        String phone,

        String status,
        String type,
        Integer userCount,
        Integer employeeCount
) {}
