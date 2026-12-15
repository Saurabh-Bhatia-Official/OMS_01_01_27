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
            String notes
    ) {
        public static AttendanceDto from(AttendanceRecord r) {
            return new AttendanceDto(
                    r.getId(), r.getWorkDate(), r.getCheckInTime(), r.getCheckOutTime(), r.getStatus(), r.getNotes());
        }
    }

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

            boolean highlighted
    ) {}

    public record MeetingDto(
            String id,
            String officeId,
            String title,
            String timeSlot,
            String locationOrDetail,
            LocalDate meetingDate,
            boolean highlighted
    ) {
        public static MeetingDto from(OfficeMeeting m) {
            return new MeetingDto(
                    m.getId(),
                    m.getOffice().getId(),
                    m.getTitle(),
                    m.getTimeSlot(),
                    m.getLocationOrDetail(),
                    m.getMeetingDate(),
                    m.isHighlighted()
            );
        }
    }

    public record NoticeCreateRequest(
            String officeId,

            @NotBlank(message = "Notice title is required")
            String title,

            @NotBlank(message = "Notice detail is required")
            String detail
    ) {}

    public record NoticeDto(
            String id,
            String officeId,
            String title,
            String detail,
            String attachmentUrl,
            String attachmentPublicId,
            Instant publishedAt
    ) {
        public static NoticeDto from(OfficeNotice n) {
            return new NoticeDto(
                    n.getId(),
                    n.getOffice() != null ? n.getOffice().getId() : null,
                    n.getTitle(),
                    n.getDetail(),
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
