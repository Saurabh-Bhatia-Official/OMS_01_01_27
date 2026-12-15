package com.oms.app;

import com.oms.app.config.JwtService;
import com.oms.app.dto.AuthDtos.LoginRequest;
import com.oms.app.dto.AuthDtos.RegisterSuperAdminRequest;
import com.oms.app.dto.OfficeRequest;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.UnauthorizedException;
import com.oms.app.model.Office;
import com.oms.app.model.User;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import com.oms.app.service.ActivityService;
import com.oms.app.service.AuthService;
import com.oms.app.service.CloudinaryService;
import com.oms.app.service.OfficeService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthAndServiceUnitTest {

    @Mock
    private UserRepository userRepository;
    @Mock
    private OfficeRepository officeRepository;
    @Mock
    private ActivityService activityService;
    @Mock
    private CloudinaryService cloudinaryService;

    private PasswordEncoder passwordEncoder;
    private JwtService jwtService;
    private AuthService authService;
    private OfficeService officeService;

    @BeforeEach
    void setUp() {
        passwordEncoder = new BCryptPasswordEncoder();
        jwtService = new JwtService("test-jwt-secret-key-at-least-32-characters-long", 3600000L);
        authService = new AuthService(userRepository, officeRepository, passwordEncoder, jwtService, activityService);
        officeService = new OfficeService(officeRepository, cloudinaryService, activityService);
    }

    @Test
    void registerSuperAdmin_hashesPasswordWithBcryptAndIssuesJwt() {
        Office off = new Office();
        off.setId("off-1");
        off.setName("HQ");
        off.setUserCount(1);

        when(userRepository.existsByUsernameIgnoreCase("newadmin")).thenReturn(false);
        when(userRepository.existsByEmailIgnoreCase("newadmin@oms.com")).thenReturn(false);
        when(officeRepository.findByStatusOrderByCreatedAtDesc("Active")).thenReturn(List.of(off));
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId("usr-new");
            return u;
        });

        var res = authService.registerSuperAdmin(new RegisterSuperAdminRequest(
                "New Admin", "newadmin", "newadmin@oms.com", "Secret@123", null, null));

        assertNotNull(res.token());
        assertEquals("Super Admin", res.user().role());
        assertTrue(jwtService.isTokenValid(res.token(), "newadmin"));
        verify(userRepository).save(argThat(u ->
                !u.getPasswordHash().equals("Secret@123")
                        && passwordEncoder.matches("Secret@123", u.getPasswordHash())));
    }

    @Test
    void login_wrongPassword_throwsUnauthorized() {
        User u = new User();
        u.setId("usr-1");
        u.setUsername("superadmin");
        u.setEmail("admin@oms.com");
        u.setPasswordHash(passwordEncoder.encode("Admin@123"));
        u.setRole("Super Admin");
        u.setStatus("Active");

        when(userRepository.findByUsernameOrEmailIgnoreCase("superadmin")).thenReturn(Optional.of(u));

        assertThrows(UnauthorizedException.class,
                () -> authService.login(new LoginRequest("superadmin", "WrongPass", "SUPER_ADMIN")));
    }

    @Test
    void login_staffTryingSuperAdminPortal_throwsUnauthorized() {
        User u = new User();
        u.setId("usr-4");
        u.setUsername("user@oms.com");
        u.setEmail("user@oms.com");
        u.setPasswordHash(passwordEncoder.encode("User@123"));
        u.setRole("Staff");
        u.setStatus("Active");

        when(userRepository.findByUsernameOrEmailIgnoreCase("user@oms.com")).thenReturn(Optional.of(u));

        assertThrows(UnauthorizedException.class,
                () -> authService.login(new LoginRequest("user@oms.com", "User@123", "SUPER_ADMIN")));
    }

    @Test
    void createOffice_duplicateCode_throwsConflict() {
        when(officeRepository.existsByCode("102488901234")).thenReturn(true);

        OfficeRequest req = new OfficeRequest(
                "Dup", "102488901234", "City", "Mgr", "m@oms.com", "9999999999", "Active", "Branch", 1, 1);

        assertThrows(DuplicateResourceException.class, () -> officeService.create(req, "superadmin"));
    }
}
