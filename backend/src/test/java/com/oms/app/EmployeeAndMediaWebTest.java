package com.oms.app;

import com.oms.app.config.CorsConfig;
import com.oms.app.config.CustomUserDetailsService;
import com.oms.app.config.JwtAuthenticationFilter;
import com.oms.app.config.JwtService;
import com.oms.app.config.SecurityConfig;
import com.oms.app.controller.EmployeeController;
import com.oms.app.controller.MediaController;
import com.oms.app.controller.OfficeOpsController;
import com.oms.app.controller.ReportController;
import com.oms.app.dto.EmployeeResponse;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.OfficeOpsDtos.AttendanceDto;
import com.oms.app.dto.PagedResponse;
import com.oms.app.dto.ReportDtos.SuperAdminDashboardDto;
import com.oms.app.model.User;
import com.oms.app.service.CloudinaryService;
import com.oms.app.service.EmployeeService;
import com.oms.app.service.OfficeOpsService;
import com.oms.app.service.ReportService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(controllers = {
        EmployeeController.class,
        MediaController.class,
        OfficeOpsController.class,
        ReportController.class
})
@Import({SecurityConfig.class, CorsConfig.class, JwtService.class, JwtAuthenticationFilter.class})
@TestPropertySource(properties = {
        "app.jwt.secret=test-jwt-secret-key-at-least-32-characters-long",
        "app.jwt.expiration-ms=3600000"
})
class EmployeeAndMediaWebTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtService jwtService;

    @MockitoBean
    private EmployeeService employeeService;

    @MockitoBean
    private CloudinaryService cloudinaryService;

    @MockitoBean
    private OfficeOpsService officeOpsService;

    @MockitoBean
    private ReportService reportService;

    @MockitoBean
    private CustomUserDetailsService customUserDetailsService;

    private String authToken(String role) {
        User u = new User();
        u.setId("usr-1");
        u.setUsername("superadmin");
        u.setEmail("admin@oms.com");
        u.setRole(role);
        String normalized = "ROLE_" + role.toUpperCase().replace(' ', '_');
        when(customUserDetailsService.loadUserByUsername("superadmin"))
                .thenReturn(new org.springframework.security.core.userdetails.User(
                        "superadmin", "hash", List.of(new SimpleGrantedAuthority(normalized))));
        return jwtService.generateToken(u);
    }

    @Test
    void createEmployee_validPayload_returns201ForOfficeAdminAnd403ForStaff() throws Exception {
        String staffToken = authToken("Staff");
        mockMvc.perform(post("/api/employees")
                        .header("Authorization", "Bearer " + staffToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "employeeCode":"EMP-1001",
                                  "fullName":"Arjun",
                                  "designation":"Lead",
                                  "department":"Operations",
                                  "email":"arjun@oms.com",
                                  "phone":"9876543210",
                                  "shift":"Morning",
                                  "status":"Active",
                                  "officeId":"off-1"
                                }
                                """))
                .andExpect(status().isForbidden());

        String token = authToken("Office Admin");
        EmployeeResponse emp = new EmployeeResponse(
                "emp-1", "EMP-1001", "Arjun", "Lead", "Operations",
                "arjun@oms.com", "9876543210", "Morning", "Active",
                "off-1", "HQ", null, null, null, null, null, Instant.now());
        when(employeeService.create(any(), anyString())).thenReturn(emp);

        mockMvc.perform(post("/api/employees")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "employeeCode":"EMP-1001",
                                  "fullName":"Arjun",
                                  "designation":"Lead",
                                  "department":"Operations",
                                  "email":"arjun@oms.com",
                                  "phone":"9876543210",
                                  "shift":"Morning",
                                  "status":"Active",
                                  "officeId":"off-1"
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.employeeCode").value("EMP-1001"));
    }

    @Test
    void uploadMediaImage_multipart_returns201WithCloudinaryUrl() throws Exception {
        String token = authToken("Super Admin");
        MediaUploadResponse res = new MediaUploadResponse(
                "med-1", "logo.png", "IMAGE", "image/png", 128L,
                "https://res.cloudinary.com/demo/image/upload/v1/logo.png",
                "oms/logo_1", "image", "oms/images", "OFFICE", "off-1",
                "superadmin", Instant.now());
        when(cloudinaryService.uploadImage(any(), any(), anyString(), any(), anyString()))
                .thenReturn(res);

        MockMultipartFile file = new MockMultipartFile("file", "logo.png", "image/png", new byte[]{1, 2, 3});
        mockMvc.perform(multipart("/api/media/upload/image")
                        .file(file)
                        .param("entityType", "OFFICE")
                        .param("entityId", "off-1")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.secureUrl").value("https://res.cloudinary.com/demo/image/upload/v1/logo.png"));
    }

    @Test
    void checkInAndDashboard_returnsExpectedResponses() throws Exception {
        String token = authToken("Super Admin");
        when(officeOpsService.checkIn(anyString(), any()))
                .thenReturn(new AttendanceDto("att-1", LocalDate.now(), Instant.now(), null, "On Time", null));
        when(reportService.getSuperAdminDashboard())
                .thenReturn(new SuperAdminDashboardDto(12, 11, 10, 10, 38, "99.2%", List.of(), List.of()));
        when(employeeService.listEmployees(any(), any(), any(), any(), anyInt(), anyInt(), any(), any()))
                .thenReturn(PagedResponse.from(new PageImpl<>(List.of())));

        mockMvc.perform(post("/api/office-ops/attendance/check-in")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.status").value("On Time"));

        mockMvc.perform(get("/api/dashboard/super-admin")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.totalOffices").value(12));
    }
}
