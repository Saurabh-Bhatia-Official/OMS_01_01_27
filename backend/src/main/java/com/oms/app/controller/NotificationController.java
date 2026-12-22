package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.NotificationDto;
import com.oms.app.dto.ModuleDtos.NotificationsFeedDto;
import com.oms.app.service.NotificationService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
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

    public record BroadcastNotificationRequest(
            String userId,
            String officeId,
            @NotBlank(message = "Title is required") String title,
            @NotBlank(message = "Message is required") String message,
            String category
    ) {}

    @GetMapping
    public ResponseEntity<ApiResponse<NotificationsFeedDto>> getFeed(
            @RequestParam(required = false) String category,
            @RequestParam(defaultValue = "false") boolean unreadOnly,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "25") int limit,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                notificationService.getFeedFiltered(authentication.getName(), category, unreadOnly, page, limit)));
    }

    @PostMapping("/broadcast")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<NotificationDto>> broadcast(
            @Valid @RequestBody BroadcastNotificationRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Notification sent",
                        notificationService.broadcast(req.userId(), req.officeId(), req.title(), req.message(), req.category())));
    }

    @PatchMapping("/{id}/read")
    public ResponseEntity<ApiResponse<NotificationDto>> markRead(
            @PathVariable String id,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok("Marked as read",
                notificationService.markReadForUser(id, authentication.getName())));
    }

    @PostMapping("/read-all")
    public ResponseEntity<ApiResponse<Map<String, Integer>>> markAllRead(Authentication authentication) {
        int updated = notificationService.markAllRead(authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("All notifications marked as read", Map.of("updated", updated)));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteNotification(
            @PathVariable String id,
            Authentication authentication) {
        notificationService.deleteForUser(id, authentication.getName());
        return ResponseEntity.ok(ApiResponse.ok("Notification deleted", null));
    }
}
