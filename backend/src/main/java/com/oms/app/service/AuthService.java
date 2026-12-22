package com.oms.app.service;

import com.oms.app.config.JwtService;
import com.oms.app.dto.AuthDtos.*;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.UserResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.exception.UnauthorizedException;
import com.oms.app.model.Office;
import com.oms.app.model.User;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.Locale;

@Service
public class AuthService {

    private static final SecureRandom RANDOM = new SecureRandom();

    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final ActivityService activityService;

    public AuthService(
            UserRepository userRepository,
            OfficeRepository officeRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            ActivityService activityService) {
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.activityService = activityService;
    }

    @Transactional
    public AuthResponse login(LoginRequest request) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(request.username().trim())
                .orElseThrow(() -> new UnauthorizedException("Invalid username or password."));

        if (!passwordEncoder.matches(request.password(), user.getPasswordHash())) {
            throw new UnauthorizedException("Invalid username or password.");
        }

        if (!"Active".equalsIgnoreCase(user.getStatus())) {
            throw new UnauthorizedException("Your account is suspended. Please contact your administrator.");
        }

        if ("SUPER_ADMIN".equalsIgnoreCase(request.loginType())
                && !"Super Admin".equalsIgnoreCase(user.getRole())) {
            throw new UnauthorizedException("This portal requires Super Admin privileges.");
        }

        user.setLastLogin(Instant.now());
        User saved = userRepository.save(user);

        String token = jwtService.generateToken(saved);
        return new AuthResponse(token, "Bearer", jwtService.getExpirationMs(), UserResponse.from(saved));
    }

    @Transactional
    public AuthResponse registerSuperAdmin(RegisterSuperAdminRequest request) {
        return createUserWithRole(
                request.fullName(),
                request.username(),
                request.email(),
                request.password(),
                "Super Admin",
                request.officeId(),
                request.officeName()
        );
    }

    @Transactional
    public AuthResponse registerUser(RegisterUserRequest request) {
        return createUserWithRole(
                request.fullName(),
                request.username(),
                request.email(),
                request.password(),
                "Staff",
                request.officeId(),
                null
        );
    }

    @Transactional
    public OfficeResponse createOfficeAccount(CreateOfficeAccountRequest request) {
        Office office = new Office();
        office.setName(request.name().trim());
        office.setCode(generateUnique12DigitCode());
        office.setLocation(request.location().trim());
        office.setManagerName(request.managerName().trim());
        office.setEmail(request.email().trim().toLowerCase(Locale.ROOT));
        office.setPhone(request.phone().trim());
        office.setType(request.type() != null && !request.type().isBlank() ? request.type().trim() : "Branch");
        office.setStatus("Active");
        office.setUserCount(1);
        office.setEmployeeCount(1);

        Office saved = officeRepository.save(office);
        activityService.log(
                "New office account created",
                saved.getName() + " (" + saved.getLocation() + ")",
                saved.getManagerName(),
                "office",
                "SUPER_ADMIN",
                saved
        );
        return OfficeResponse.from(saved);
    }

    @Transactional
    public VerifyOfficeCodeResponse verifyOfficeCode(String rawCode) {
        String clean = rawCode == null ? "" : rawCode.replaceAll("[\\s-]", "").trim();
        if (!clean.matches("^\\d{12}$")) {
            throw new BadRequestException("Code must be exactly 12 numeric digits.");
        }

        Office office = officeRepository.findByCode(clean)
                .orElseThrow(() -> new ResourceNotFoundException("No registered office found for code " + clean));

        if (!"Active".equalsIgnoreCase(office.getStatus())) {
            throw new BadRequestException("This office workspace is currently inactive.");
        }

        activityService.log(
                "Office linked with 12-digit code",
                "Verified code " + clean.substring(0, 4) + "-****-" + clean.substring(8) + " (" + office.getName() + ")",
                "Onboarding Flow",
                "office",
                "SUPER_ADMIN",
                office
        );
        return new VerifyOfficeCodeResponse(true, OfficeResponse.from(office));
    }

    @Transactional(readOnly = true)
    public UserResponse getCurrentUser(String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("Authenticated user not found."));
        return UserResponse.from(user);
    }

    @Transactional
    public UserPreferencesResponse updatePreferences(String username, UserPreferencesRequest request) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("Authenticated user not found."));

        if (request.emailNotifications() != null) {
            user.setEmailNotifications(request.emailNotifications());
        }
        if (request.autoBackup() != null) {
            user.setAutoBackup(request.autoBackup());
        }
        if (request.shiftReminders() != null) {
            user.setShiftReminders(request.shiftReminders());
        }
        if (request.compactMode() != null) {
            user.setCompactMode(request.compactMode());
        }

        User saved = userRepository.save(user);
        return new UserPreferencesResponse(
                saved.isEmailNotifications(),
                saved.isAutoBackup(),
                saved.isShiftReminders(),
                saved.isCompactMode()
        );
    }

    @Transactional
    public UserResponse updateProfile(String username, UpdateProfileRequest request) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("Authenticated user not found."));
        user.setFullName(request.fullName().trim());
        user.setPhone(request.phone() != null ? request.phone().trim() : null);
        user.setJobTitle(request.jobTitle() != null ? request.jobTitle().trim() : null);
        user.setEmergencyContactName(request.emergencyContactName() != null ? request.emergencyContactName().trim() : null);
        user.setEmergencyContactPhone(request.emergencyContactPhone() != null ? request.emergencyContactPhone().trim() : null);
        return UserResponse.from(userRepository.save(user));
    }

    @Transactional
    public void changePassword(String username, ChangePasswordRequest request) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("Authenticated user not found."));
        if (!passwordEncoder.matches(request.currentPassword(), user.getPasswordHash())) {
            throw new BadRequestException("Current password is incorrect.");
        }
        user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
        user.setPasswordUpdatedAt(Instant.now());
        userRepository.save(user);
        activityService.log(
                "Password changed",
                user.getFullName() + " updated account password",
                user.getUsername(),
                "user",
                "SUPER_ADMIN",
                user.getOffice()
        );
    }

    public String requestPasswordReset(ForgotPasswordRequest request) {
        return "If an account exists for " + request.email().trim()
                + ", password reset instructions have been queued by your administrator.";
    }

    private AuthResponse createUserWithRole(
            String fullName,
            String username,
            String email,
            String password,
            String role,
            String officeId,
            String fallbackOfficeName) {
        String normalizedUsername = username.trim().toLowerCase(Locale.ROOT);
        String normalizedEmail = email.trim().toLowerCase(Locale.ROOT);

        if (userRepository.existsByUsernameIgnoreCase(normalizedUsername)) {
            throw new DuplicateResourceException("Username is already taken: " + normalizedUsername);
        }
        if (userRepository.existsByEmailIgnoreCase(normalizedEmail)) {
            throw new DuplicateResourceException("Email is already registered: " + normalizedEmail);
        }

        Office office = resolveOffice(officeId, fallbackOfficeName);

        User user = new User();
        user.setFullName(fullName.trim());
        user.setUsername(normalizedUsername);
        user.setEmail(normalizedEmail);
        user.setPasswordHash(passwordEncoder.encode(password));
        user.setRole(role);
        user.setOffice(office);
        user.setOfficeName(office != null
                ? office.getName()
                : (fallbackOfficeName != null && !fallbackOfficeName.isBlank()
                    ? fallbackOfficeName.trim()
                    : "Headquarters (India)"));
        user.setStatus("Active");
        user.setLastLogin(Instant.now());

        User saved = userRepository.save(user);
        if (office != null) {
            office.setUserCount(office.getUserCount() + 1);
            officeRepository.save(office);
        }

        activityService.log(
                role + " account created",
                saved.getFullName() + " (" + saved.getUsername() + ") registered for " + saved.getOfficeName(),
                saved.getFullName(),
                "user",
                "SUPER_ADMIN",
                office
        );

        String token = jwtService.generateToken(saved);
        return new AuthResponse(token, "Bearer", jwtService.getExpirationMs(), UserResponse.from(saved));
    }

    private Office resolveOffice(String officeId, String officeName) {
        if (officeId != null && !officeId.isBlank()) {
            return officeRepository.findById(officeId)
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        }
        if (officeName != null && !officeName.isBlank()) {
            return officeRepository.findByStatusOrderByCreatedAtDesc("Active").stream()
                    .filter(o -> o.getName().equalsIgnoreCase(officeName.trim()))
                    .findFirst()
                    .orElse(null);
        }
        return officeRepository.findByStatusOrderByCreatedAtDesc("Active").stream().findFirst().orElse(null);
    }

    private String generateUnique12DigitCode() {
        for (int attempt = 0; attempt < 25; attempt++) {
            StringBuilder sb = new StringBuilder(12);
            sb.append(RANDOM.nextInt(9) + 1);
            for (int i = 1; i < 12; i++) {
                sb.append(RANDOM.nextInt(10));
            }
            String candidate = sb.toString();
            if (!officeRepository.existsByCode(candidate)) {
                return candidate;
            }
        }
        throw new IllegalStateException("Unable to generate a unique 12-digit office code.");
    }
}
