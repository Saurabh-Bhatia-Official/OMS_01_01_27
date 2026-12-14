package com.oms.app.dto;

import com.oms.app.model.User;

import java.time.Instant;

public record UserResponse(
        String id,
        String fullName,
        String username,
        String email,
        String role,
        String officeId,
        String officeName,
        String status,
        String avatarUrl,
        String avatarPublicId,
        boolean emailNotifications,
        boolean autoBackup,
        boolean shiftReminders,
        boolean compactMode,
        Instant lastLogin
) {
    public static UserResponse from(User user) {
        return new UserResponse(
                user.getId(),
                user.getFullName(),
                user.getUsername(),
                user.getEmail(),
                user.getRole(),
                user.getOffice() != null ? user.getOffice().getId() : null,
                user.getOfficeName(),
                user.getStatus(),
                user.getAvatarUrl(),
                user.getAvatarPublicId(),
                user.isEmailNotifications(),
                user.isAutoBackup(),
                user.isShiftReminders(),
                user.isCompactMode(),
                user.getLastLogin()
        );
    }
}
