package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.AuthDtos.*;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.UserResponse;
import com.oms.app.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<AuthResponse>> login(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Login successful", authService.login(request)));
    }

    @PostMapping("/register-super-admin")
    public ResponseEntity<ApiResponse<AuthResponse>> registerSuperAdmin(
            @Valid @RequestBody RegisterSuperAdminRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Super Admin account created", authService.registerSuperAdmin(request)));
    }

    @PostMapping("/register")
    public ResponseEntity<ApiResponse<AuthResponse>> registerUser(
            @Valid @RequestBody RegisterUserRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("User account created", authService.registerUser(request)));
    }

    @PostMapping("/create-office-account")
    public ResponseEntity<ApiResponse<OfficeResponse>> createOfficeAccount(
            @Valid @RequestBody CreateOfficeAccountRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Office account created", authService.createOfficeAccount(request)));
    }

    @PostMapping("/verify-office-code")
    public ResponseEntity<ApiResponse<VerifyOfficeCodeResponse>> verifyOfficeCode(
            @Valid @RequestBody VerifyOfficeCodeRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Office code verified", authService.verifyOfficeCode(request.code())));
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<UserResponse>> getCurrentUser(Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(authService.getCurrentUser(authentication.getName())));
    }

    @PatchMapping("/preferences")
    public ResponseEntity<ApiResponse<UserPreferencesResponse>> updatePreferences(
            Authentication authentication,
            @RequestBody UserPreferencesRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Preferences updated",
                authService.updatePreferences(authentication.getName(), request)));
    }

    @PatchMapping("/profile")
    public ResponseEntity<ApiResponse<UserResponse>> updateProfile(
            Authentication authentication,
            @Valid @RequestBody UpdateProfileRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Profile updated",
                authService.updateProfile(authentication.getName(), request)));
    }

    @PostMapping("/change-password")
    public ResponseEntity<ApiResponse<Void>> changePassword(
            Authentication authentication,
            @Valid @RequestBody ChangePasswordRequest request) {
        authService.changePassword(authentication.getName(), request);
        return ResponseEntity.ok(ApiResponse.ok("Password updated successfully", null));
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<ApiResponse<String>> forgotPassword(@Valid @RequestBody ForgotPasswordRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(authService.requestPasswordReset(request)));
    }

    @PostMapping("/2fa/setup")
    public ResponseEntity<ApiResponse<Map<String, String>>> setupTwoFactor(Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Two-factor secret generated",
                authService.setupTwoFactor(authentication.getName())));
    }

    @PostMapping("/2fa/enable")
    public ResponseEntity<ApiResponse<UserResponse>> enableTwoFactor(
            Authentication authentication,
            @RequestBody Map<String, String> body) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Two-factor authentication enabled",
                authService.enableTwoFactor(authentication.getName(), body.get("otpCode"))));
    }

    @PostMapping("/2fa/disable")
    public ResponseEntity<ApiResponse<UserResponse>> disableTwoFactor(Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Two-factor authentication disabled",
                authService.disableTwoFactor(authentication.getName())));
    }
}
