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
            String syncSource,
            int workMinutes,
            String correctedBy,
            String workMode,
            Boolean withinGeofence
    ) {
        public AttendanceDto(
                String id,
                LocalDate workDate,
                Instant checkInTime,
                Instant checkOutTime,
                String status,
                String notes
        ) {
            this(id, workDate, checkInTime, checkOutTime, status, notes,
                    null, null, null, null, 0, "ONLINE", 0, null, "OFFICE", null);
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
                    r.getSyncSource(),
                    r.getWorkMinutes(),
                    r.getCorrectedBy(),
                    r.getWorkMode(),
                    r.getWithinGeofence()
            );
        }
    }

    public record AttendanceCorrectionRequest(
            Instant checkInTime,
            Instant checkOutTime,
            String status,
            @NotBlank(message = "Correction reason is required")
            String reason
    ) {}

    public record OfflinePunchItem(
            String clientPunchId,
            String officeId,
            String action, // CHECK_IN or CHECK_OUT
            LocalDate workDate,
            Instant timestamp
    ) {}

    public record OfflineSyncRequest(
            String deviceId,
            List<OfflinePunchItem> punches
    ) {
        public OfflineSyncRequest(List<OfflinePunchItem> punches) {
            this(null, punches);
        }
    }

    public record OfflineSyncConflictItem(
            String clientPunchId,
            LocalDate workDate,
            String action,
            String reason
    ) {}

    public record OfflineSyncResultDto(
            int syncedCount,
            int skippedCount,
            List<AttendanceDto> records,
            int conflictCount,
            List<OfflineSyncConflictItem> conflicts,
            String syncLogId
    ) {
        public OfflineSyncResultDto(int syncedCount, int skippedCount, List<AttendanceDto> records) {
            this(syncedCount, skippedCount, records, 0, List.of(), null);
        }
    }

    public record OfflineSyncLogDto(
            String id,
            String userId,
            String userName,
            String deviceId,
            int totalPunches,
            int syncedCount,
            int duplicateCount,
            int conflictCount,
            Instant syncedAt
    ) {
        public static OfflineSyncLogDto from(OfflineSyncLog l) {
            return new OfflineSyncLogDto(
                    l.getId(),
                    l.getUser().getId(),
                    l.getUser().getFullName(),
                    l.getDeviceId(),
                    l.getTotalPunches(),
                    l.getSyncedCount(),
                    l.getDuplicateCount(),
                    l.getConflictCount(),
                    l.getSyncedAt()
            );
        }
    }

    public record LeaveBalanceDto(
            int casualUsed,
            int casualTotal,
            int sickUsed,
            int sickTotal
    ) {}

    public record LeaveTypeRequest(
            String officeId,
            @NotBlank(message = "Leave type name is required")
            String name,
            @NotBlank(message = "Leave code is required")
            String code,
            int defaultDaysPerYear,
            boolean paid,
            boolean carryForwardAllowed,
            int maxCarryForwardDays,
            boolean requiresAttachment
    ) {}

    public record LeaveTypeDto(
            String id,
            String officeId,
            String name,
            String code,
            int defaultDaysPerYear,
            boolean paid,
            boolean carryForwardAllowed,
            int maxCarryForwardDays,
            boolean requiresAttachment,
            boolean active
    ) {
        public static LeaveTypeDto from(LeaveType t) {
            return new LeaveTypeDto(
                    t.getId(),
                    t.getOffice() != null ? t.getOffice().getId() : null,
                    t.getName(),
                    t.getCode(),
                    t.getDefaultDaysPerYear(),
                    t.isPaid(),
                    t.isCarryForwardAllowed(),
                    t.getMaxCarryForwardDays(),
                    t.isRequiresAttachment(),
                    t.isActive()
            );
        }
    }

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
            String reviewedBy,
            String reviewerRemarks,
            Instant reviewedAt,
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
                    l.getReviewedBy(),
                    l.getReviewerRemarks(),
                    l.getReviewedAt(),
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
            String priority,
            String assignedToUserId
    ) {
        public TaskCreateRequest(String officeId, String title, String description, LocalDate dueDate, String priority) {
            this(officeId, title, description, dueDate, priority, null);
        }
    }

    public record TaskDto(
            String id,
            String officeId,
            String officeName,
            String assignedToUserId,
            String assignedToName,
            String title,
            String description,
            LocalDate dueDate,
            String priority,
            String status,
            Instant completedAt,
            Instant createdAt
    ) {
        public static TaskDto from(OfficeTask t) {
            return new TaskDto(
                    t.getId(),
                    t.getOffice().getId(),
                    t.getOffice().getName(),
                    t.getAssignedTo() != null ? t.getAssignedTo().getId() : null,
                    t.getAssignedTo() != null ? t.getAssignedTo().getFullName() : null,
                    t.getTitle(),
                    t.getDescription(),
                    t.getDueDate(),
                    t.getPriority(),
                    t.getStatus(),
                    t.getCompletedAt(),
                    t.getCreatedAt()
            );
        }
    }

    public record TaskHistoryDto(
            String id,
            String taskId,
            String changedBy,
            String fieldName,
            String oldValue,
            String newValue,
            Instant createdAt
    ) {
        public static TaskHistoryDto from(TaskHistory h) {
            return new TaskHistoryDto(
                    h.getId(), h.getTask().getId(), h.getChangedBy(),
                    h.getFieldName(), h.getOldValue(), h.getNewValue(), h.getCreatedAt());
        }
    }

    public record MeetingRoomRequest(
            @NotBlank(message = "Office ID is required")
            String officeId,
            @NotBlank(message = "Room name is required")
            String name,
            String floorOrWing,
            int capacity,
            String amenities
    ) {}

    public record MeetingRoomDto(
            String id,
            String officeId,
            String officeName,
            String name,
            String floorOrWing,
            int capacity,
            String amenities,
            boolean active
    ) {
        public static MeetingRoomDto from(MeetingRoom r) {
            return new MeetingRoomDto(
                    r.getId(), r.getOffice().getId(), r.getOffice().getName(),
                    r.getName(), r.getFloorOrWing(), r.getCapacity(), r.getAmenities(), r.isActive());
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
            Integer reminderMinutes,
            String roomId,
            String startTime,
            String endTime,
            String status
    ) {
        public MeetingCreateRequest(
                String officeId, String title, String timeSlot, String locationOrDetail,
                LocalDate meetingDate, boolean highlighted, String meetingType,
                String videoLink, String participants, Integer participantCount, Integer reminderMinutes) {
            this(officeId, title, timeSlot, locationOrDetail, meetingDate, highlighted,
                    meetingType, videoLink, participants, participantCount, reminderMinutes,
                    null, null, null, "Scheduled");
        }
    }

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
            int reminderMinutes,
            String roomId,
            String startTime,
            String endTime,
            String status,
            String organizerUsername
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
                    m.getReminderMinutes(),
                    m.getRoomId(),
                    m.getStartTime(),
                    m.getEndTime(),
                    m.getStatus(),
                    m.getOrganizerUsername()
            );
        }
    }

    public record NoticeCreateRequest(
            String officeId,

            @NotBlank(message = "Notice title is required")
            String title,

            @NotBlank(message = "Notice detail is required")
            String detail,

            String category,
            String status,
            Boolean pinned,
            Instant expiresAt,
            String visibility
    ) {
        public NoticeCreateRequest(String officeId, String title, String detail, String category) {
            this(officeId, title, detail, category, "Published", false, null, "ALL");
        }
    }

    public record NoticeDto(
            String id,
            String officeId,
            String officeName,
            String title,
            String detail,
            String category,
            String attachmentUrl,
            String attachmentPublicId,
            String status,
            boolean pinned,
            Instant expiresAt,
            String visibility,
            String createdBy,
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
                    n.getStatus(),
                    n.isPinned(),
                    n.getExpiresAt(),
                    n.getVisibility(),
                    n.getCreatedBy(),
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
            List<NoticeDto> recentNotices,
            long officeEmployeeCount,
            long pendingTaskCount,
            long upcomingMeetingCount,
            long unreadNotificationCount,
            List<ActivityResponse> recentActivities
    ) {
        public OfficeDashboardSummaryDto(
                String officeId, String officeName, AttendanceDto todayAttendance,
                int attendancePercentage, LeaveBalanceDto leaveBalance,
                List<TaskDto> pendingTasks, List<MeetingDto> upcomingMeetings,
                List<NoticeDto> recentNotices) {
            this(officeId, officeName, todayAttendance, attendancePercentage, leaveBalance,
                    pendingTasks, upcomingMeetings, recentNotices, 0, 0, 0, 0, List.of());
        }
    }
}
