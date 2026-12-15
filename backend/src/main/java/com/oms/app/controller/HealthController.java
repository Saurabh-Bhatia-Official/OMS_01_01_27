package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.CloudinaryService;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/api/health")
public class HealthController {

    private final JdbcTemplate jdbcTemplate;
    private final CloudinaryService cloudinaryService;

    public HealthController(JdbcTemplate jdbcTemplate, CloudinaryService cloudinaryService) {
        this.jdbcTemplate = jdbcTemplate;
        this.cloudinaryService = cloudinaryService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<Map<String, Object>>> health() {
        boolean dbConnected;
        try {
            Integer result = jdbcTemplate.queryForObject("SELECT 1", Integer.class);
            dbConnected = result != null && result == 1;
        } catch (Exception ex) {
            dbConnected = false;
        }

        return ResponseEntity.ok(ApiResponse.ok(Map.of(
                "status", dbConnected ? "UP" : "DEGRADED",
                "database", dbConnected ? "CONNECTED" : "DISCONNECTED",
                "cloudinaryConfigured", cloudinaryService.isCloudinaryConfigured()
        )));
    }
}
