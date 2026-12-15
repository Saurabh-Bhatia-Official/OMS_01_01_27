package com.oms.app;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.config.CorsConfig;
import com.oms.app.config.CustomUserDetailsService;
import com.oms.app.config.JwtAuthenticationFilter;
import com.oms.app.config.JwtService;
import com.oms.app.config.SecurityConfig;
import com.oms.app.controller.AuthController;
import com.oms.app.controller.OfficeController;
import com.oms.app.dto.AuthDtos.*;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.dto.UserResponse;
import com.oms.app.model.User;
import com.oms.app.service.AuthService;
import com.oms.app.service.OfficeService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(controllers = {AuthController.class, OfficeController.class})
@Import({SecurityConfig.class, CorsConfig.class, JwtService.class, JwtAuthenticationFilter.class})
@TestPropertySource(properties = {
        "app.jwt.secret=test-jwt-secret-key-at-least-32-characters-long",
        "app.jwt.expiration-ms=3600000"
})
class AuthAndSecurityWebTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private JwtService jwtService;

    @MockitoBean
    private AuthService authService;

    @MockitoBean
    private OfficeService officeService;

    @MockitoBean
    private CustomUserDetailsService customUserDetailsService;

    @Test
    void login_validCredentials_returns200WithJwt() throws Exception {
        UserResponse user = new UserResponse(
                "usr-1", "Aarav Sharma", "superadmin", "aarav@oms.com",
                "Super Admin", "off-1", "HQ", "Active", null, null,
                true, true, true, false, Instant.now());
        when(authService.login(any())).thenReturn(new AuthResponse("jwt-token", "Bearer", 3600000L, user));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest("superadmin", "Admin@123", "SUPER_ADMIN"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.token").value("jwt-token"))
                .andExpect(jsonPath("$.data.user.username").value("superadmin"));
    }

    @Test
    void verifyOfficeCode_invalidFormat_returns400ValidationError() throws Exception {
        mockMvc.perform(post("/api/auth/verify-office-code")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"123\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.fieldErrors.code").exists());
    }

    @Test
    void protectedEndpoint_withoutJwt_returns401() throws Exception {
        mockMvc.perform(get("/api/offices"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void createOffice_withStaffJwt_returns403Forbidden() throws Exception {
        User staff = new User();
        staff.setId("usr-4");
        staff.setUsername("user@oms.com");
        staff.setEmail("user@oms.com");
        staff.setRole("Staff");
        String token = jwtService.generateToken(staff);

        when(customUserDetailsService.loadUserByUsername("user@oms.com"))
                .thenReturn(new org.springframework.security.core.userdetails.User(
                        "user@oms.com", "hash", List.of(new SimpleGrantedAuthority("ROLE_STAFF"))));

        mockMvc.perform(post("/api/offices")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name":"New Branch",
                                  "code":"123456789012",
                                  "location":"Pune",
                                  "managerName":"Rohan",
                                  "email":"pune@oms.com",
                                  "phone":"+91 9876543210"
                                }
                                """))
                .andExpect(status().isForbidden());
    }

    @Test
    void listOffices_withSuperAdminJwt_returns200() throws Exception {
        User admin = new User();
        admin.setId("usr-1");
        admin.setUsername("superadmin");
        admin.setEmail("admin@oms.com");
        admin.setRole("Super Admin");
        String token = jwtService.generateToken(admin);

        when(customUserDetailsService.loadUserByUsername("superadmin"))
                .thenReturn(new org.springframework.security.core.userdetails.User(
                        "superadmin", "hash", List.of(new SimpleGrantedAuthority("ROLE_SUPER_ADMIN"))));

        OfficeResponse off = new OfficeResponse(
                "off-1", "Headquarters", "102488901234", "Bengaluru",
                "Aarav", "hq@oms.com", "9999999999", 10, 100, "Active", "Headquarters",
                null, null, Instant.now());
        when(officeService.listOffices(any(), any(), anyInt(), anyInt(), any(), any()))
                .thenReturn(PagedResponse.from(new PageImpl<>(List.of(off))));

        mockMvc.perform(get("/api/offices")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.items[0].name").value("Headquarters"));
    }
}
