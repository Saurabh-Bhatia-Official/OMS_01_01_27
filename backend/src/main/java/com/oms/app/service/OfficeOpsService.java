package com.oms.app.service;

import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.*;
import java.util.ArrayList;
import java.util.List;

@Service
public class OfficeOpsService {

    private final AttendanceRecordRepository attendanceRepository;
    private final LeaveRequestRepository leaveRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final OfficeNoticeRepository noticeRepository;
    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;
    private final CloudinaryService cloudinaryService;
    private final ActivityService activityService;
    private final WorkspaceConfigService workspaceConfigService;
    private final NotificationService notificationService;

    public OfficeOpsService(
            AttendanceRecordRepository attendanceRepository,
            LeaveRequestRepository leaveRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            UserRepository userRepository,
            OfficeRepository officeRepository,
            CloudinaryService cloudinaryService,
            ActivityService activityService,
            WorkspaceConfigService workspaceConfigService,
            NotificationService notificationService) {
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.noticeRepository = noticeRepository;
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
        this.workspaceConfigService = workspaceConfigService;
        this.notificationService = notificationService;
    }

    @Transactional
    public OfficeDashboardSummaryDto getDashboardSummary(String username, String officeId) {
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());

        LocalDate today = LocalDate.now();
        AttendanceDto todayAttendance = attendanceRepository.findByUserIdAndWorkDate(user.getId(), today)
                .map(AttendanceDto::from)
                .orElse(null);

        LocalDate monthStart = today.withDayOfMonth(1);
        long presentDays = attendanceRepository.countByUserIdAndWorkDateBetween(user.getId(), monthStart, today);
        int elapsedWorkDays = Math.max(1, countWeekdaysUpTo(monthStart, today));
        int attendancePct = (int) Math.min(100, Math.round((presentDays * 100.0) / elapsedWorkDays));

        int casualUsed = leaveRepository.sumUsedDaysByUserAndType(user.getId(), "Casual Leave");
        int sickUsed = leaveRepository.sumUsedDaysByUserAndType(user.getId(), "Sick Leave");
        LeaveBalanceDto balance = new LeaveBalanceDto(
                casualUsed, settings.getDefaultCasualLeaves(),
                sickUsed, settings.getDefaultSickLeaves());

        List<TaskDto> tasks = taskRepository.findByOfficeIdOrderByCreatedAtDesc(office.getId(), PageRequest.of(0, 6))
                .getContent().stream().map(TaskDto::from).toList();
        List<MeetingDto> meetings = meetingRepository.findByOfficeIdOrderByMeetingDateAsc(office.getId(), PageRequest.of(0, 6))
                .getContent().stream().map(MeetingDto::from).toList();
        List<NoticeDto> notices = noticeRepository.findGlobalAndOfficeNotices(office.getId(), PageRequest.of(0, 6))
                .getContent().stream().map(NoticeDto::from).toList();

        return new OfficeDashboardSummaryDto(
                office.getId(),
                office.getName(),
                todayAttendance,
                attendancePct,
                balance,
                tasks,
                meetings,
                notices
        );
    }

    @Transactional
    public AttendanceDto checkIn(String username, String officeId) {
        return checkIn(username, officeId, null, null, "MANUAL", null);
    }

    @Transactional
    public AttendanceDto checkIn(String username, String officeId, Double latitude, Double longitude,
                                 String punchMethod, String biometricDeviceId) {
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);
        LocalDate today = LocalDate.now();
        Instant now = Instant.now();

        AttendanceRecord record = attendanceRepository.findByUserIdAndWorkDate(user.getId(), today)
                .orElseGet(() -> {
                    AttendanceRecord created = new AttendanceRecord();
                    created.setUser(user);
                    created.setOffice(office);
                    created.setWorkDate(today);
                    return created;
                });

        if (record.getCheckInTime() != null) {
            throw new BadRequestException("Already checked in for today.");
        }
        applyCheckInPunctuality(record, office, today, now, "ONLINE", null);
        record.setLatitude(latitude);
        record.setLongitude(longitude);
        record.setPunchMethod(punchMethod != null && !punchMethod.isBlank() ? punchMethod : "MANUAL");
        record.setBiometricDeviceId(biometricDeviceId);
        AttendanceRecord saved = attendanceRepository.save(record);

        activityService.log(
                "Employee checked in (" + saved.getStatus() + ")",
                user.getFullName() + " checked in at " + office.getName(),
                user.getFullName(),
                "employee",
                "OFFICE",
                office
        );
        return AttendanceDto.from(saved);
    }

    @Transactional
    public AttendanceDto checkOut(String username, String officeId) {
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);
        LocalDate today = LocalDate.now();

        AttendanceRecord record = attendanceRepository.findByUserIdAndWorkDate(user.getId(), today)
                .orElseThrow(() -> new BadRequestException("Please check in before checking out."));

        if (record.getCheckOutTime() != null) {
            throw new BadRequestException("Already checked out for today.");
        }
        record.setCheckOutTime(Instant.now());
        AttendanceRecord saved = attendanceRepository.save(record);

        activityService.log(
                "Employee checked out",
                user.getFullName() + " completed shift at " + office.getName(),
                user.getFullName(),
                "employee",
                "OFFICE",
                office
        );
        return AttendanceDto.from(saved);
    }

    @Transactional
    public OfflineSyncResultDto syncOfflinePunches(String username, OfflineSyncRequest req) {
        User user = findUser(username);
        List<OfflinePunchItem> punches = req != null && req.punches() != null ? req.punches() : List.of();
        int synced = 0;
        int skipped = 0;
        List<AttendanceDto> updated = new ArrayList<>();

        for (OfflinePunchItem item : punches) {
            Office office = resolveOffice(item.officeId(), user);
            LocalDate workDate = item.workDate() != null ? item.workDate() : LocalDate.now();
            Instant punchTime = item.timestamp() != null ? item.timestamp() : Instant.now();
            String action = item.action() != null ? item.action().trim().toUpperCase() : "CHECK_IN";

            AttendanceRecord record = attendanceRepository.findByUserIdAndWorkDate(user.getId(), workDate)
                    .orElseGet(() -> {
                        AttendanceRecord created = new AttendanceRecord();
                        created.setUser(user);
                        created.setOffice(office);
                        created.setWorkDate(workDate);
                        return created;
                    });

            if ("CHECK_IN".equals(action)) {
                if (record.getCheckInTime() != null) {
                    skipped++;
                    continue;
                }
                applyCheckInPunctuality(record, office, workDate, punchTime, "OFFLINE_SYNC", item.clientPunchId());
                record.setLatitude(item.latitude());
                record.setLongitude(item.longitude());
                record.setIpAddress(item.ipAddress());
                record.setPunchMethod(item.punchMethod() != null ? item.punchMethod() : "OFFLINE");
                record.setBiometricDeviceId(item.biometricDeviceId());
                AttendanceRecord saved = attendanceRepository.save(record);
                updated.add(AttendanceDto.from(saved));
                synced++;
            } else if ("CHECK_OUT".equals(action)) {
                if (record.getCheckInTime() == null || record.getCheckOutTime() != null) {
                    skipped++;
                    continue;
                }
                record.setCheckOutTime(punchTime);
                record.setSyncSource("OFFLINE_SYNC");
                if (item.clientPunchId() != null) {
                    record.setClientPunchId(item.clientPunchId());
                }
                AttendanceRecord saved = attendanceRepository.save(record);
                updated.add(AttendanceDto.from(saved));
                synced++;
            } else {
                skipped++;
            }
        }

        if (synced > 0) {
            activityService.log(
                    "Offline attendance synced",
                    user.getFullName() + " synced " + synced + " offline punch(es)",
                    user.getFullName(),
                    "employee",
                    "OFFICE",
                    user.getOffice()
            );
        }
        return new OfflineSyncResultDto(synced, skipped, updated);
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAttendance(String username, int page, int size) {
        User user = findUser(username);
        return PagedResponse.from(attendanceRepository
                .findByUserIdOrderByWorkDateDesc(user.getId(), PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
                .map(AttendanceDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAllAttendance(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(attendanceRepository
                    .findByOfficeIdOrderByWorkDateDesc(officeId, pageable)
                    .map(AttendanceDto::from));
        }
        return PagedResponse.from(attendanceRepository
                .findAllByOrderByWorkDateDesc(pageable)
                .map(AttendanceDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listLeaves(String username, int page, int size) {
        User user = findUser(username);
        return PagedResponse.from(leaveRepository
                .findByUserIdOrderByCreatedAtDesc(user.getId(), PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
                .map(LeaveRequestDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listAllLeaves(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(leaveRepository
                    .findByOfficeIdOrderByCreatedAtDesc(officeId, pageable)
                    .map(LeaveRequestDto::from));
        }
        return PagedResponse.from(leaveRepository
                .findAllByOrderByCreatedAtDesc(pageable)
                .map(LeaveRequestDto::from));
    }

    @Transactional
    public LeaveRequestDto applyLeave(String username, LeaveRequestCreate req) {
        if (req.endDate().isBefore(req.startDate())) {
            throw new BadRequestException("End date cannot be before start date.");
        }
        User user = findUser(username);
        Office office = resolveOffice(req.officeId(), user);
        int days = workspaceConfigService.calculateWorkingLeaveDays(office.getId(), req.startDate(), req.endDate());

        LeaveRequest leave = new LeaveRequest();
        leave.setUser(user);
        leave.setOffice(office);
        leave.setLeaveType(req.leaveType().trim());
        leave.setStartDate(req.startDate());
        leave.setEndDate(req.endDate());
        leave.setDaysCount(days);
        leave.setReason(req.reason().trim());
        leave.setStatus("Pending");

        LeaveRequest saved = leaveRepository.save(leave);
        activityService.log(
                "Leave request submitted",
                user.getFullName() + " applied for " + days + " working day(s) of " + saved.getLeaveType(),
                user.getFullName(),
                "employee",
                "OFFICE",
                office
        );
        return LeaveRequestDto.from(saved);
    }

    @Transactional
    public LeaveRequestDto updateLeaveStatus(String leaveId, String status, String actor) {
        LeaveRequest leave = leaveRepository.findById(leaveId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave request not found: " + leaveId));
        String normalized = switch (status == null ? "" : status.trim().toLowerCase()) {
            case "approved" -> "Approved";
            case "rejected" -> "Rejected";
            default -> "Pending";
        };
        leave.setStatus(normalized);
        LeaveRequest saved = leaveRepository.save(leave);
        activityService.log(
                "Leave request " + normalized.toLowerCase(),
                leave.getUser().getFullName() + " (" + leave.getLeaveType() + ") marked " + normalized,
                actor,
                "employee",
                "OFFICE",
                leave.getOffice()
        );
        notificationService.notify(
                leave.getUser(),
                leave.getOffice(),
                "Leave " + normalized,
                "Your " + leave.getLeaveType() + " request (" + leave.getStartDate() + " to " + leave.getEndDate() + ") was " + normalized + " by " + actor + ".",
                "LEAVE",
                "LEAVE",
                saved.getId()
        );
        return LeaveRequestDto.from(saved);
    }

    @Transactional
    public LeaveRequestDto uploadLeaveAttachment(String leaveId, MultipartFile file, String actor) {
        LeaveRequest leave = leaveRepository.findById(leaveId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave request not found: " + leaveId));
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                leave.getAttachmentPublicId(),
                false,
                file,
                "oms/leaves/documents",
                "LEAVE",
                leave.getId(),
                actor
        );
        leave.setAttachmentUrl(uploaded.secureUrl());
        leave.setAttachmentPublicId(uploaded.publicId());
        return LeaveRequestDto.from(leaveRepository.save(leave));
    }

    @Transactional(readOnly = true)
    public PagedResponse<TaskDto> listTasks(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(taskRepository
                    .findByOfficeIdOrderByCreatedAtDesc(officeId, pageable)
                    .map(TaskDto::from));
        }
        return PagedResponse.from(taskRepository
                .findAllByOrderByCreatedAtDesc(pageable)
                .map(TaskDto::from));
    }

    @Transactional
    public TaskDto createTask(TaskCreateRequest req, String username) {
        User user = findUser(username);
        Office office = resolveOffice(req.officeId(), user);
        OfficeTask task = new OfficeTask();
        task.setOffice(office);
        task.setAssignedTo(user);
        task.setTitle(req.title().trim());
        task.setDescription(req.description());
        task.setDueDate(req.dueDate() != null ? req.dueDate() : LocalDate.now().plusDays(2));
        task.setPriority(req.priority() != null && !req.priority().isBlank() ? req.priority().trim() : "Medium");
        task.setStatus("Pending");
        OfficeTask saved = taskRepository.save(task);
        notificationService.notify(
                user,
                office,
                "New Task Assigned",
                saved.getTitle() + " (" + saved.getPriority() + " priority, due " + saved.getDueDate() + ")",
                "TASK",
                "TASK",
                saved.getId()
        );
        return TaskDto.from(saved);
    }

    @Transactional
    public TaskDto updateTaskStatus(String taskId, String status) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        task.setStatus(status);
        return TaskDto.from(taskRepository.save(task));
    }

    @Transactional
    public void deleteTask(String taskId) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        taskRepository.delete(task);
    }

    @Transactional(readOnly = true)
    public PagedResponse<MeetingDto> listMeetings(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(meetingRepository
                    .findByOfficeIdOrderByMeetingDateAsc(officeId, pageable)
                    .map(MeetingDto::from));
        }
        return PagedResponse.from(meetingRepository
                .findAllByOrderByMeetingDateAsc(pageable)
                .map(MeetingDto::from));
    }

    @Transactional
    public MeetingDto createMeeting(MeetingCreateRequest req) {
        Office office = officeRepository.findById(req.officeId())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()));
        OfficeMeeting meeting = new OfficeMeeting();
        meeting.setOffice(office);
        meeting.setTitle(req.title().trim());
        meeting.setTimeSlot(req.timeSlot().trim());
        meeting.setLocationOrDetail(req.locationOrDetail().trim());
        meeting.setMeetingDate(req.meetingDate());
        meeting.setHighlighted(req.highlighted());
        meeting.setMeetingType(req.meetingType() != null && !req.meetingType().isBlank()
                ? req.meetingType().trim() : "In-Person");
        meeting.setVideoLink(req.videoLink() != null && !req.videoLink().isBlank()
                ? req.videoLink().trim() : null);
        meeting.setParticipants(req.participants() != null ? req.participants().trim() : null);
        int count = req.participantCount() != null ? Math.max(0, req.participantCount())
                : (req.participants() != null && !req.participants().isBlank()
                    ? req.participants().split(",").length : 0);
        meeting.setParticipantCount(count);
        meeting.setReminderMinutes(req.reminderMinutes() != null ? Math.max(0, req.reminderMinutes()) : 15);
        OfficeMeeting saved = meetingRepository.save(meeting);

        notificationService.notify(
                null,
                office,
                "Meeting Scheduled: " + saved.getTitle(),
                saved.getMeetingDate() + " • " + saved.getTimeSlot() + " (" + saved.getMeetingType() + ")",
                "MEETING",
                "MEETING",
                saved.getId()
        );
        return MeetingDto.from(saved);
    }

    @Transactional
    public void deleteMeeting(String meetingId) {
        OfficeMeeting meeting = meetingRepository.findById(meetingId)
                .orElseThrow(() -> new ResourceNotFoundException("Meeting not found: " + meetingId));
        meetingRepository.delete(meeting);
    }

    @Transactional(readOnly = true)
    public PagedResponse<NoticeDto> listNotices(String officeId, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(noticeRepository
                    .findGlobalAndOfficeNotices(officeId, pageable)
                    .map(NoticeDto::from));
        }
        return PagedResponse.from(noticeRepository
                .findAllByOrderByPublishedAtDesc(pageable)
                .map(NoticeDto::from));
    }

    @Transactional
    public NoticeDto createNotice(NoticeCreateRequest req) {
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        OfficeNotice notice = new OfficeNotice();
        notice.setOffice(office);
        notice.setTitle(req.title().trim());
        notice.setDetail(req.detail().trim());
        notice.setCategory(req.category() != null && !req.category().isBlank() ? req.category().trim() : "General");
        OfficeNotice saved = noticeRepository.save(notice);

        notificationService.notify(
                null,
                office,
                "[" + saved.getCategory() + "] " + saved.getTitle(),
                saved.getDetail(),
                "NOTICE",
                "NOTICE",
                saved.getId()
        );
        return NoticeDto.from(saved);
    }

    @Transactional
    public NoticeDto uploadNoticeAttachment(String noticeId, MultipartFile file, String actor) {
        OfficeNotice notice = noticeRepository.findById(noticeId)
                .orElseThrow(() -> new ResourceNotFoundException("Notice not found: " + noticeId));
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                notice.getAttachmentPublicId(),
                false,
                file,
                "oms/notices/documents",
                "NOTICE",
                notice.getId(),
                actor
        );
        notice.setAttachmentUrl(uploaded.secureUrl());
        notice.setAttachmentPublicId(uploaded.publicId());
        return NoticeDto.from(noticeRepository.save(notice));
    }

    @Transactional
    public void deleteNotice(String noticeId) {
        OfficeNotice notice = noticeRepository.findById(noticeId)
                .orElseThrow(() -> new ResourceNotFoundException("Notice not found: " + noticeId));
        if (notice.getAttachmentPublicId() != null) {
            cloudinaryService.deleteByPublicId(notice.getAttachmentPublicId(), "raw");
        }
        noticeRepository.delete(notice);
    }

    private void applyCheckInPunctuality(
            AttendanceRecord record, Office office, LocalDate workDate,
            Instant punchTime, String syncSource, String clientPunchId) {
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        ZoneId zone;
        try {
            zone = ZoneId.of(settings.getTimezone());
        } catch (Exception ex) {
            zone = ZoneId.of("Asia/Kolkata");
        }

        LocalTime shiftStart;
        try {
            shiftStart = LocalTime.parse(settings.getDefaultShiftStart());
        } catch (Exception ex) {
            shiftStart = LocalTime.of(9, 0);
        }

        ZonedDateTime localCheckIn = punchTime.atZone(zone);
        ZonedDateTime shiftCutoff = ZonedDateTime.of(workDate, shiftStart, zone);
        long minutesAfterStart = Duration.between(shiftCutoff, localCheckIn).toMinutes();
        int lateMinutes = (int) Math.max(0, minutesAfterStart);

        String punctualityStatus;
        if (minutesAfterStart <= settings.getGracePeriodMinutes()) {
            punctualityStatus = "On Time";
        } else if (minutesAfterStart <= settings.getHalfDayThresholdMinutes()) {
            punctualityStatus = "Late";
        } else {
            punctualityStatus = "Half-Day";
        }

        record.setCheckInTime(punchTime);
        record.setStatus(punctualityStatus);
        record.setLateMinutes(lateMinutes);
        record.setSyncSource(syncSource);
        if (clientPunchId != null && !clientPunchId.isBlank()) {
            record.setClientPunchId(clientPunchId);
        }
    }

    private User findUser(String username) {
        return userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
    }

    private Office resolveOffice(String officeId, User user) {
        if (officeId != null && !officeId.isBlank()) {
            return officeRepository.findById(officeId)
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        }
        if (user.getOffice() != null) {
            return user.getOffice();
        }
        return officeRepository.findByStatusOrderByCreatedAtDesc("Active").stream()
                .findFirst()
                .orElseThrow(() -> new ResourceNotFoundException("No active office available."));
    }

    private int countWeekdaysUpTo(LocalDate start, LocalDate end) {
        int days = 0;
        LocalDate cur = start;
        while (!cur.isAfter(end)) {
            int dow = cur.getDayOfWeek().getValue();
            if (dow <= 5) {
                days++;
            }
            cur = cur.plusDays(1);
        }
        return days;
    }
}
