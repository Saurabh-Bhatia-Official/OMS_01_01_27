package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.NotificationDto;
import com.oms.app.dto.ModuleDtos.NotificationsFeedDto;
import com.oms.app.service.NotificationService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<NotificationsFeedDto>> getFeed(
            @RequestParam(defaultValue = "25") int limit,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(notificationService.getFeed(authentication.getName(), limit)));
    }

    @PatchMapping("/{id}/read")
    public ResponseEntity<ApiResponse<NotificationDto>> markRead(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok("Marked as read", notificationService.markRead(id)));
    }

    @PostMapping("/read-all")
    public ResponseEntity<ApiResponse<Map<String, Integer>>> markAllRead(Authentication authentication) {
        int updated = notificationService.markAllRead(authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("All notifications marked as read", Map.of("updated", updated)));
    }
}
