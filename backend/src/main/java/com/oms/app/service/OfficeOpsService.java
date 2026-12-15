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

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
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

    public OfficeOpsService(
            AttendanceRecordRepository attendanceRepository,
            LeaveRequestRepository leaveRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            UserRepository userRepository,
            OfficeRepository officeRepository,
            CloudinaryService cloudinaryService,
            ActivityService activityService) {
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.noticeRepository = noticeRepository;
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
    }

    @Transactional(readOnly = true)
    public OfficeDashboardSummaryDto getDashboardSummary(String username, String officeId) {
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);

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
        LeaveBalanceDto balance = new LeaveBalanceDto(casualUsed, 10, sickUsed, 6);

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
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);
        LocalDate today = LocalDate.now();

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
        record.setCheckInTime(Instant.now());
        record.setStatus("On Time");
        AttendanceRecord saved = attendanceRepository.save(record);

        activityService.log(
                "Employee checked in",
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

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAttendance(String username, int page, int size) {
        User user = findUser(username);
        return PagedResponse.from(attendanceRepository
                .findByUserIdOrderByWorkDateDesc(user.getId(), PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
                .map(AttendanceDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listLeaves(String username, int page, int size) {
        User user = findUser(username);
        return PagedResponse.from(leaveRepository
                .findByUserIdOrderByCreatedAtDesc(user.getId(), PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
                .map(LeaveRequestDto::from));
    }

    @Transactional
    public LeaveRequestDto applyLeave(String username, LeaveRequestCreate req) {
        if (req.endDate().isBefore(req.startDate())) {
            throw new BadRequestException("End date cannot be before start date.");
        }
        User user = findUser(username);
        Office office = resolveOffice(req.officeId(), user);
        int days = (int) ChronoUnit.DAYS.between(req.startDate(), req.endDate()) + 1;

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
                user.getFullName() + " applied for " + days + " day(s) of " + saved.getLeaveType(),
                user.getFullName(),
                "employee",
                "OFFICE",
                office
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
        return PagedResponse.from(taskRepository
                .findByOfficeIdOrderByCreatedAtDesc(officeId, PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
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
        return TaskDto.from(taskRepository.save(task));
    }

    @Transactional
    public TaskDto updateTaskStatus(String taskId, String status) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        task.setStatus(status);
        return TaskDto.from(taskRepository.save(task));
    }

    @Transactional(readOnly = true)
    public PagedResponse<MeetingDto> listMeetings(String officeId, int page, int size) {
        return PagedResponse.from(meetingRepository
                .findByOfficeIdOrderByMeetingDateAsc(officeId, PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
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
        return MeetingDto.from(meetingRepository.save(meeting));
    }

    @Transactional(readOnly = true)
    public PagedResponse<NoticeDto> listNotices(String officeId, int page, int size) {
        return PagedResponse.from(noticeRepository
                .findGlobalAndOfficeNotices(officeId, PageRequest.of(Math.max(0, page), Math.min(50, Math.max(1, size))))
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
        return NoticeDto.from(noticeRepository.save(notice));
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
