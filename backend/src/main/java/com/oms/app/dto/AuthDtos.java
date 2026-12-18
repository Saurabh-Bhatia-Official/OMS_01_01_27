package com.oms.app.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class AuthDtos {

    private AuthDtos() {}

    public record LoginRequest(
            @NotBlank(message = "Username or email is required")
            String username,

            @NotBlank(message = "Password is required")
            String password,

            String loginType, // optional: "SUPER_ADMIN" or "NORMAL"
            String otpCode
    ) {
        public LoginRequest(String username, String password, String loginType) {
            this(username, password, loginType, null);
        }
    }

    public record RegisterSuperAdminRequest(
            @NotBlank(message = "Full name is required")
            @Size(max = 150)
            String fullName,

            @NotBlank(message = "Username is required")
            @Size(min = 3, max = 100)
            String username,

            @NotBlank(message = "Email is required")
            @Email(message = "Enter a valid email address")
            String email,

            @NotBlank(message = "Password is required")
            @Size(min = 6, max = 100, message = "Password must be at least 6 characters")
            String password,

            String officeId,
            String officeName
    ) {}

    public record RegisterUserRequest(
            @NotBlank(message = "Full name is required")
            String fullName,

            @NotBlank(message = "Username is required")
            @Size(min = 3, max = 100)
            String username,

            @NotBlank(message = "Email is required")
            @Email(message = "Enter a valid email address")
            String email,

            @NotBlank(message = "Password is required")
            @Size(min = 6, max = 100)
            String password,

            String officeId
    ) {}

    public record CreateOfficeAccountRequest(
            @NotBlank(message = "Office name is required")
            String name,

            @NotBlank(message = "Location is required")
            String location,

            @NotBlank(message = "Administrator name is required")
            String managerName,

            @NotBlank(message = "Email is required")
            @Email(message = "Enter a valid email address")
            String email,

            @NotBlank(message = "Phone number is required")
            String phone,

            String type
    ) {}

    public record VerifyOfficeCodeRequest(
            @NotBlank(message = "12-digit office code is required")
            @Pattern(regexp = "^\\d{12}$", message = "Code must be exactly 12 numeric digits")
            String code
    ) {}

    public record VerifyOfficeCodeResponse(
            boolean verified,
            OfficeResponse office
    ) {}

    public record AuthResponse(
            String token,
            String tokenType,
            long expiresInMs,
            UserResponse user
    ) {}

    public record UserPreferencesRequest(
            Boolean emailNotifications,
            Boolean autoBackup,
            Boolean shiftReminders,
            Boolean compactMode
    ) {}

    public record UserPreferencesResponse(
            boolean emailNotifications,
            boolean autoBackup,
            boolean shiftReminders,
            boolean compactMode
    ) {}

    public record ForgotPasswordRequest(
            @NotBlank(message = "Email is required")
            @Email(message = "Enter a valid email address")
            String email
    ) {}

    public record UpdateProfileRequest(
            @NotBlank(message = "Full name is required")
            @Size(max = 150)
            String fullName,
            @Size(max = 40)
            String phone,
            @Size(max = 120)
            String jobTitle,
            @Size(max = 150)
            String emergencyContactName,
            @Size(max = 40)
            String emergencyContactPhone
    ) {}

    public record ChangePasswordRequest(
            @NotBlank(message = "Current password is required")
            String currentPassword,
            @NotBlank(message = "New password is required")
            @Size(min = 6, max = 100, message = "New password must be at least 6 characters")
            String newPassword
    ) {}
}
