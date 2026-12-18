package com.oms.app.dto;

import com.oms.app.model.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public final class OfficeOpsDtos {

    private OfficeOpsDtos() {}

    public record AttendanceDto(
            String id,
            LocalDate workDate,
            Instant checkInTime,
            Instant checkOutTime,
            String status,
            String notes,
            String userId,
            String userName,
            String officeId,
            String officeName,
            int lateMinutes,
            String syncSource
    ) {
        public AttendanceDto(
                String id,
                LocalDate workDate,
                Instant checkInTime,
                Instant checkOutTime,
                String status,
                String notes
        ) {
            this(id, workDate, checkInTime, checkOutTime, status, notes, null, null, null, null, 0, "ONLINE");
        }

        public static AttendanceDto from(AttendanceRecord r) {
            return new AttendanceDto(
                    r.getId(),
                    r.getWorkDate(),
                    r.getCheckInTime(),
                    r.getCheckOutTime(),
                    r.getStatus(),
                    r.getNotes(),
                    r.getUser() != null ? r.getUser().getId() : null,
                    r.getUser() != null ? r.getUser().getFullName() : null,
                    r.getOffice() != null ? r.getOffice().getId() : null,
                    r.getOffice() != null ? r.getOffice().getName() : null,
                    r.getLateMinutes(),
                    r.getSyncSource()
            );
        }
    }

    public record OfflinePunchItem(
            String clientPunchId,
            String officeId,
            String action, // CHECK_IN or CHECK_OUT
            LocalDate workDate,
            Instant timestamp,
            Double latitude,
            Double longitude,
            String ipAddress,
            String punchMethod,
            String biometricDeviceId
    ) {}

    public record OfflineSyncRequest(
            List<OfflinePunchItem> punches
    ) {}

    public record OfflineSyncResultDto(
            int syncedCount,
            int skippedCount,
            List<AttendanceDto> records
    ) {}

    public record LeaveBalanceDto(
            int casualUsed,
            int casualTotal,
            int sickUsed,
            int sickTotal
    ) {}

    public record LeaveRequestCreate(
            @NotBlank(message = "Office ID is required")
            String officeId,

            @NotBlank(message = "Leave type is required")
            String leaveType,

            @NotNull(message = "Start date is required")
            LocalDate startDate,

            @NotNull(message = "End date is required")
            LocalDate endDate,

            @NotBlank(message = "Reason is required")
            String reason
    ) {}

    public record LeaveRequestDto(
            String id,
            String officeId,
            String officeName,
            String userId,
            String userName,
            String leaveType,
            LocalDate startDate,
            LocalDate endDate,
            int daysCount,
            String reason,
            String status,
            String attachmentUrl,
            String attachmentPublicId,
            Instant createdAt
    ) {
        public static LeaveRequestDto from(LeaveRequest l) {
            return new LeaveRequestDto(
                    l.getId(),
                    l.getOffice().getId(),
                    l.getOffice().getName(),
                    l.getUser().getId(),
                    l.getUser().getFullName(),
                    l.getLeaveType(),
                    l.getStartDate(),
                    l.getEndDate(),
                    l.getDaysCount(),
                    l.getReason(),
                    l.getStatus(),
                    l.getAttachmentUrl(),
                    l.getAttachmentPublicId(),
                    l.getCreatedAt()
            );
        }
    }

    public record TaskCreateRequest(
            @NotBlank(message = "Office ID is required")
            String officeId,

            @NotBlank(message = "Task title is required")
            String title,

            String description,
            LocalDate dueDate,
            String priority
    ) {}

    public record TaskDto(
            String id,
            String officeId,
            String officeName,
            String assignedToName,
            String title,
            String description,
            LocalDate dueDate,
            String priority,
            String status,
            Instant createdAt
    ) {
        public static TaskDto from(OfficeTask t) {
            return new TaskDto(
                    t.getId(),
                    t.getOffice().getId(),
                    t.getOffice().getName(),
                    t.getAssignedTo() != null ? t.getAssignedTo().getFullName() : null,
                    t.getTitle(),
                    t.getDescription(),
                    t.getDueDate(),
                    t.getPriority(),
                    t.getStatus(),
                    t.getCreatedAt()
            );
        }
    }

    public record MeetingCreateRequest(
            @NotBlank(message = "Office ID is required")
            String officeId,

            @NotBlank(message = "Meeting title is required")
            String title,

            @NotBlank(message = "Time slot is required")
            String timeSlot,

            @NotBlank(message = "Location or detail is required")
            String locationOrDetail,

            @NotNull(message = "Meeting date is required")
            LocalDate meetingDate,

            boolean highlighted,
            String meetingType,
            String videoLink,
            String participants,
            Integer participantCount,
            Integer reminderMinutes
    ) {}

    public record MeetingDto(
            String id,
            String officeId,
            String officeName,
            String title,
            String timeSlot,
            String locationOrDetail,
            LocalDate meetingDate,
            boolean highlighted,
            String meetingType,
            String videoLink,
            String participants,
            int participantCount,
            int reminderMinutes
    ) {
        public static MeetingDto from(OfficeMeeting m) {
            return new MeetingDto(
                    m.getId(),
                    m.getOffice().getId(),
                    m.getOffice().getName(),
                    m.getTitle(),
                    m.getTimeSlot(),
                    m.getLocationOrDetail(),
                    m.getMeetingDate(),
                    m.isHighlighted(),
                    m.getMeetingType(),
                    m.getVideoLink(),
                    m.getParticipants(),
                    m.getParticipantCount(),
                    m.getReminderMinutes()
            );
        }
    }

    public record NoticeCreateRequest(
            String officeId,

            @NotBlank(message = "Notice title is required")
            String title,

            @NotBlank(message = "Notice detail is required")
            String detail,

            String category
    ) {}

    public record NoticeDto(
            String id,
            String officeId,
            String officeName,
            String title,
            String detail,
            String category,
            String attachmentUrl,
            String attachmentPublicId,
            Instant publishedAt
    ) {
        public static NoticeDto from(OfficeNotice n) {
            return new NoticeDto(
                    n.getId(),
                    n.getOffice() != null ? n.getOffice().getId() : null,
                    n.getOffice() != null ? n.getOffice().getName() : "All Offices",
                    n.getTitle(),
                    n.getDetail(),
                    n.getCategory(),
                    n.getAttachmentUrl(),
                    n.getAttachmentPublicId(),
                    n.getPublishedAt()
            );
        }
    }

    public record OfficeDashboardSummaryDto(
            String officeId,
            String officeName,
            AttendanceDto todayAttendance,
            int attendancePercentage,
            LeaveBalanceDto leaveBalance,
            List<TaskDto> pendingTasks,
            List<MeetingDto> upcomingMeetings,
            List<NoticeDto> recentNotices
    ) {}
}
