package com.oms.app.service;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.exception.UnauthorizedException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.*;
import java.util.*;

@Service
public class OfficeOpsService {

    private final AttendanceRecordRepository attendanceRepository;
    private final LeaveRequestRepository leaveRepository;
    private final LeaveTypeRepository leaveTypeRepository;
    private final OfficeTaskRepository taskRepository;
    private final TaskHistoryRepository taskHistoryRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final MeetingRoomRepository meetingRoomRepository;
    private final OfficeNoticeRepository noticeRepository;
    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;
    private final ShiftRosterRepository shiftRosterRepository;
    private final OfflineSyncLogRepository offlineSyncLogRepository;
    private final AppNotificationRepository notificationRepository;
    private final CloudinaryService cloudinaryService;
    private final ActivityService activityService;
    private final WorkspaceConfigService workspaceConfigService;
    private final NotificationService notificationService;
    private final AuditService auditService;

    public OfficeOpsService(
            AttendanceRecordRepository attendanceRepository,
            LeaveRequestRepository leaveRepository,
            LeaveTypeRepository leaveTypeRepository,
            OfficeTaskRepository taskRepository,
            TaskHistoryRepository taskHistoryRepository,
            OfficeMeetingRepository meetingRepository,
            MeetingRoomRepository meetingRoomRepository,
            OfficeNoticeRepository noticeRepository,
            UserRepository userRepository,
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            ShiftRosterRepository shiftRosterRepository,
            OfflineSyncLogRepository offlineSyncLogRepository,
            AppNotificationRepository notificationRepository,
            CloudinaryService cloudinaryService,
            ActivityService activityService,
            WorkspaceConfigService workspaceConfigService,
            NotificationService notificationService,
            AuditService auditService) {
        this.attendanceRepository = attendanceRepository;
        this.leaveRepository = leaveRepository;
        this.leaveTypeRepository = leaveTypeRepository;
        this.taskRepository = taskRepository;
        this.taskHistoryRepository = taskHistoryRepository;
        this.meetingRepository = meetingRepository;
        this.meetingRoomRepository = meetingRoomRepository;
        this.noticeRepository = noticeRepository;
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
        this.shiftRosterRepository = shiftRosterRepository;
        this.offlineSyncLogRepository = offlineSyncLogRepository;
        this.notificationRepository = notificationRepository;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
        this.workspaceConfigService = workspaceConfigService;
        this.notificationService = notificationService;
        this.auditService = auditService;
    }

    // --- Module 01: Personal & Office Dashboard ---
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
        int elapsedWorkDays = Math.max(1, workspaceConfigService.calculateWorkingLeaveDays(office.getId(), monthStart, today));
        int attendancePct = (int) Math.min(100, Math.round((presentDays * 100.0) / elapsedWorkDays));

        LeaveBalanceDto balance = computeLeaveBalance(user.getId(), office.getId(), settings);

        List<TaskDto> tasks = taskRepository.findByOfficeIdOrderByCreatedAtDesc(office.getId(), PageRequest.of(0, 6))
                .getContent().stream().map(TaskDto::from).toList();
        List<MeetingDto> meetings = meetingRepository.findByOfficeIdOrderByMeetingDateAsc(office.getId(), PageRequest.of(0, 6))
                .getContent().stream().map(MeetingDto::from).toList();
        List<NoticeDto> notices = noticeRepository.findActiveGlobalAndOfficeNotices(office.getId(), Instant.now(), PageRequest.of(0, 6))
                .getContent().stream().map(NoticeDto::from).toList();

        long empCount = employeeRepository.countByOfficeId(office.getId());
        long pendingTaskCount = taskRepository.countByOfficeIdAndStatusNot(office.getId(), "Completed");
        long upcomingMeetingCount = meetingRepository.countByOfficeIdAndMeetingDateGreaterThanEqual(office.getId(), today);
        long unreadNotifs = notificationRepository.countUnreadForUser(user.getId());
        List<ActivityResponse> recentActivities = activityService.getActivities("OFFICE", office.getId(), 0, 8).items();

        return new OfficeDashboardSummaryDto(
                office.getId(), office.getName(), todayAttendance, attendancePct, balance,
                tasks, meetings, notices, empCount, pendingTaskCount, upcomingMeetingCount,
                unreadNotifs, recentActivities
        );
    }

    // --- Module 05: Daily Attendance & Punctuality Tracking ---
    @Transactional
    public AttendanceDto checkIn(String username, String officeId) {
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
        applyCheckInPunctuality(record, user, office, today, now, "ONLINE", null);
        AttendanceRecord saved = attendanceRepository.save(record);

        activityService.log(
                "Employee checked in (" + saved.getStatus() + ")",
                user.getFullName() + " checked in at " + office.getName(),
                user.getFullName(), "employee", "OFFICE", office);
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
        Instant now = Instant.now();
        if (record.getCheckInTime() != null && now.isBefore(record.getCheckInTime())) {
            throw new BadRequestException("Check-out time cannot be earlier than check-in time.");
        }
        record.setCheckOutTime(now);
        record.setWorkMinutes(calculateWorkMinutes(record.getCheckInTime(), now));
        AttendanceRecord saved = attendanceRepository.save(record);

        activityService.log(
                "Employee checked out",
                user.getFullName() + " completed shift (" + saved.getWorkMinutes() + " min) at " + office.getName(),
                user.getFullName(), "employee", "OFFICE", office);
        return AttendanceDto.from(saved);
    }

    @Transactional
    public AttendanceDto correctAttendance(String attendanceId, AttendanceCorrectionRequest req, String actor) {
        AttendanceRecord record = attendanceRepository.findById(attendanceId)
                .orElseThrow(() -> new ResourceNotFoundException("Attendance record not found: " + attendanceId));
        String oldState = record.getStatus() + " in=" + record.getCheckInTime() + " out=" + record.getCheckOutTime();
        if (req.checkInTime() != null) {
            record.setCheckInTime(req.checkInTime());
        }
        if (req.checkOutTime() != null) {
            if (record.getCheckInTime() != null && req.checkOutTime().isBefore(record.getCheckInTime())) {
                throw new BadRequestException("Check-out time cannot be before check-in time.");
            }
            record.setCheckOutTime(req.checkOutTime());
        }
        if (req.status() != null && !req.status().isBlank()) {
            record.setStatus(req.status().trim());
        }
        record.setWorkMinutes(calculateWorkMinutes(record.getCheckInTime(), record.getCheckOutTime()));
        record.setCorrectedBy(actor);
        record.setCorrectionReason(req.reason().trim());
        AttendanceRecord saved = attendanceRepository.save(record);
        auditService.record(actor, "ADMIN", record.getOffice().getId(), "ATTENDANCE", "CORRECT",
                "ATTENDANCE", saved.getId(), "WARNING",
                "Corrected attendance for " + record.getUser().getFullName() + ": " + req.reason(),
                oldState, saved.getStatus() + " in=" + saved.getCheckInTime() + " out=" + saved.getCheckOutTime());
        return AttendanceDto.from(saved);
    }

    // --- Module 47: Mobile App & Offline Check-In Sync ---
    @Transactional
    public OfflineSyncResultDto syncOfflinePunches(String username, OfflineSyncRequest req) {
        User user = findUser(username);
        List<OfflinePunchItem> punches = req != null && req.punches() != null ? req.punches() : List.of();
        int synced = 0;
        int skipped = 0;
        int conflicts = 0;
        List<AttendanceDto> updated = new ArrayList<>();
        List<OfflineSyncConflictItem> conflictItems = new ArrayList<>();

        for (OfflinePunchItem item : punches) {
            if (item.clientPunchId() != null && !item.clientPunchId().isBlank()
                    && attendanceRepository.findByUserIdAndClientPunchId(user.getId(), item.clientPunchId().trim()).isPresent()) {
                skipped++;
                continue;
            }
            Office office = resolveOffice(item.officeId(), user);
            LocalDate workDate = item.workDate() != null ? item.workDate() : LocalDate.now();
            Instant punchTime = item.timestamp() != null ? item.timestamp() : Instant.now();
            String action = item.action() != null ? item.action().trim().toUpperCase(Locale.ROOT) : "CHECK_IN";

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
                    conflicts++;
                    conflictItems.add(new OfflineSyncConflictItem(
                            item.clientPunchId(), workDate, action, "Duplicate check-in already exists for date"));
                    continue;
                }
                applyCheckInPunctuality(record, user, office, workDate, punchTime, "OFFLINE_SYNC", item.clientPunchId());
                AttendanceRecord saved = attendanceRepository.save(record);
                updated.add(AttendanceDto.from(saved));
                synced++;
            } else if ("CHECK_OUT".equals(action)) {
                if (record.getCheckInTime() == null) {
                    skipped++;
                    conflicts++;
                    conflictItems.add(new OfflineSyncConflictItem(
                            item.clientPunchId(), workDate, action, "No matching check-in found for check-out"));
                    continue;
                }
                if (record.getCheckOutTime() != null) {
                    skipped++;
                    conflicts++;
                    conflictItems.add(new OfflineSyncConflictItem(
                            item.clientPunchId(), workDate, action, "Check-out already recorded for date"));
                    continue;
                }
                if (punchTime.isBefore(record.getCheckInTime())) {
                    skipped++;
                    conflicts++;
                    conflictItems.add(new OfflineSyncConflictItem(
                            item.clientPunchId(), workDate, action, "Check-out timestamp precedes check-in"));
                    continue;
                }
                record.setCheckOutTime(punchTime);
                record.setWorkMinutes(calculateWorkMinutes(record.getCheckInTime(), punchTime));
                record.setSyncSource("OFFLINE_SYNC");
                if (item.clientPunchId() != null && !item.clientPunchId().isBlank()) {
                    record.setClientPunchId(item.clientPunchId().trim());
                }
                AttendanceRecord saved = attendanceRepository.save(record);
                updated.add(AttendanceDto.from(saved));
                synced++;
            } else {
                skipped++;
                conflicts++;
                conflictItems.add(new OfflineSyncConflictItem(
                        item.clientPunchId(), workDate, action, "Unsupported punch action: " + action));
            }
        }

        OfflineSyncLog syncLog = new OfflineSyncLog();
        syncLog.setUser(user);
        syncLog.setDeviceId(req != null ? req.deviceId() : null);
        syncLog.setTotalPunches(punches.size());
        syncLog.setSyncedCount(synced);
        syncLog.setDuplicateCount(skipped - conflicts);
        syncLog.setConflictCount(conflicts);
        syncLog.setDetailsJson(conflictItems.isEmpty() ? "[]" : conflictItems.toString());
        OfflineSyncLog savedLog = offlineSyncLogRepository.save(syncLog);

        if (synced > 0) {
            activityService.log(
                    "Offline attendance synced",
                    user.getFullName() + " synced " + synced + " offline punch(es), " + conflicts + " conflict(s)",
                    user.getFullName(), "employee", "OFFICE", user.getOffice());
        }
        return new OfflineSyncResultDto(synced, skipped, updated, conflicts, conflictItems, savedLog.getId());
    }

    @Transactional(readOnly = true)
    public PagedResponse<OfflineSyncLogDto> listSyncHistory(String username, boolean all, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (all) {
            return PagedResponse.from(offlineSyncLogRepository.findAllByOrderBySyncedAtDesc(pageable)
                    .map(OfflineSyncLogDto::from));
        }
        User user = findUser(username);
        return PagedResponse.from(offlineSyncLogRepository.findByUserIdOrderBySyncedAtDesc(user.getId(), pageable)
                .map(OfflineSyncLogDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAttendance(String username, int page, int size) {
        return listAttendanceFiltered(username, null, null, null, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAttendanceFiltered(
            String username, String status, LocalDate startDate, LocalDate endDate, int page, int size) {
        User user = findUser(username);
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if ((status == null || status.isBlank()) && startDate == null && endDate == null) {
            return PagedResponse.from(attendanceRepository
                    .findByUserIdOrderByWorkDateDesc(user.getId(), pageable)
                    .map(AttendanceDto::from));
        }
        return PagedResponse.from(attendanceRepository
                .searchAttendance(null, user.getId(), status, startDate, endDate, pageable)
                .map(AttendanceDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAllAttendance(String officeId, int page, int size) {
        return listAllAttendanceFiltered(officeId, null, null, null, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<AttendanceDto> listAllAttendanceFiltered(
            String officeId, String status, LocalDate startDate, LocalDate endDate, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if ((status == null || status.isBlank()) && startDate == null && endDate == null) {
            if (officeId != null && !officeId.isBlank()) {
                return PagedResponse.from(attendanceRepository
                        .findByOfficeIdOrderByWorkDateDesc(officeId, pageable)
                        .map(AttendanceDto::from));
            }
            return PagedResponse.from(attendanceRepository
                    .findAllByOrderByWorkDateDesc(pageable)
                    .map(AttendanceDto::from));
        }
        return PagedResponse.from(attendanceRepository
                .searchAttendance(officeId, null, status, startDate, endDate, pageable)
                .map(AttendanceDto::from));
    }

    // --- Module 07: Leave Management & Balances ---
    @Transactional(readOnly = true)
    public List<LeaveTypeDto> listLeaveTypes(String officeId) {
        return leaveTypeRepository.findForOfficeOrGlobal(officeId).stream()
                .map(LeaveTypeDto::from).toList();
    }

    @Transactional
    public LeaveTypeDto createLeaveType(LeaveTypeRequest req) {
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        LeaveType lt = new LeaveType();
        lt.setOffice(office);
        lt.setName(req.name().trim());
        lt.setCode(req.code().trim().toUpperCase(Locale.ROOT));
        lt.setDefaultDaysPerYear(Math.max(0, req.defaultDaysPerYear()));
        lt.setPaid(req.paid());
        lt.setCarryForwardAllowed(req.carryForwardAllowed());
        lt.setMaxCarryForwardDays(Math.max(0, req.maxCarryForwardDays()));
        lt.setRequiresAttachment(req.requiresAttachment());
        return LeaveTypeDto.from(leaveTypeRepository.save(lt));
    }

    @Transactional
    public LeaveBalanceDto getLeaveBalance(String username, String officeId) {
        User user = findUser(username);
        Office office = resolveOffice(officeId, user);
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        return computeLeaveBalance(user.getId(), office.getId(), settings);
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listLeaves(String username, int page, int size) {
        return listLeavesFiltered(username, null, null, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listLeavesFiltered(
            String username, String status, String leaveType, int page, int size) {
        User user = findUser(username);
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if ((status == null || status.isBlank()) && (leaveType == null || leaveType.isBlank())) {
            return PagedResponse.from(leaveRepository
                    .findByUserIdOrderByCreatedAtDesc(user.getId(), pageable)
                    .map(LeaveRequestDto::from));
        }
        return PagedResponse.from(leaveRepository
                .searchLeaves(null, user.getId(), status, leaveType, pageable)
                .map(LeaveRequestDto::from));
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listAllLeaves(String officeId, int page, int size) {
        return listAllLeavesFiltered(officeId, null, null, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<LeaveRequestDto> listAllLeavesFiltered(
            String officeId, String status, String leaveType, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if ((status == null || status.isBlank()) && (leaveType == null || leaveType.isBlank())) {
            if (officeId != null && !officeId.isBlank()) {
                return PagedResponse.from(leaveRepository
                        .findByOfficeIdOrderByCreatedAtDesc(officeId, pageable)
                        .map(LeaveRequestDto::from));
            }
            return PagedResponse.from(leaveRepository
                    .findAllByOrderByCreatedAtDesc(pageable)
                    .map(LeaveRequestDto::from));
        }
        return PagedResponse.from(leaveRepository
                .searchLeaves(officeId, null, status, leaveType, pageable)
                .map(LeaveRequestDto::from));
    }

    @Transactional
    public LeaveRequestDto applyLeave(String username, LeaveRequestCreate req) {
        if (req.endDate().isBefore(req.startDate())) {
            throw new BadRequestException("End date cannot be before start date.");
        }
        User user = findUser(username);
        Office office = resolveOffice(req.officeId(), user);

        if (leaveRepository.countOverlappingLeaves(user.getId(), req.startDate(), req.endDate()) > 0) {
            throw new DuplicateResourceException("You already have a leave request overlapping those dates.");
        }

        int days = workspaceConfigService.calculateWorkingLeaveDays(office.getId(), req.startDate(), req.endDate());
        String type = req.leaveType().trim();
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        int used = leaveRepository.sumUsedDaysByUserAndType(user.getId(), type);
        if ("Casual Leave".equalsIgnoreCase(type) && used + days > settings.getDefaultCasualLeaves()) {
            throw new BadRequestException("Insufficient Casual Leave balance. Available: "
                    + Math.max(0, settings.getDefaultCasualLeaves() - used) + " day(s).");
        }
        if ("Sick Leave".equalsIgnoreCase(type) && used + days > settings.getDefaultSickLeaves()) {
            throw new BadRequestException("Insufficient Sick Leave balance. Available: "
                    + Math.max(0, settings.getDefaultSickLeaves() - used) + " day(s).");
        }

        LeaveRequest leave = new LeaveRequest();
        leave.setUser(user);
        leave.setOffice(office);
        leave.setLeaveType(type);
        leave.setStartDate(req.startDate());
        leave.setEndDate(req.endDate());
        leave.setDaysCount(days);
        leave.setReason(req.reason().trim());
        leave.setStatus("Pending");

        LeaveRequest saved = leaveRepository.save(leave);
        activityService.log(
                "Leave request submitted",
                user.getFullName() + " applied for " + days + " working day(s) of " + saved.getLeaveType(),
                user.getFullName(), "employee", "OFFICE", office);
        return LeaveRequestDto.from(saved);
    }

    @Transactional
    public LeaveRequestDto updateLeaveStatus(String leaveId, String status, String actor) {
        return updateLeaveStatus(leaveId, status, null, actor);
    }

    @Transactional
    public LeaveRequestDto updateLeaveStatus(String leaveId, String status, String remarks, String actor) {
        LeaveRequest leave = leaveRepository.findById(leaveId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave request not found: " + leaveId));
        if ("Cancelled".equalsIgnoreCase(leave.getStatus())) {
            throw new BadRequestException("Cancelled leave requests cannot be modified.");
        }
        String normalized = switch (status == null ? "" : status.trim().toLowerCase(Locale.ROOT)) {
            case "approved" -> "Approved";
            case "rejected" -> "Rejected";
            case "cancelled" -> "Cancelled";
            default -> "Pending";
        };
        String oldStatus = leave.getStatus();
        leave.setStatus(normalized);
        leave.setReviewedBy(actor);
        leave.setReviewerRemarks(remarks != null && !remarks.isBlank() ? remarks.trim() : null);
        leave.setReviewedAt(Instant.now());
        LeaveRequest saved = leaveRepository.save(leave);

        if ("Approved".equals(normalized)) {
            LocalDate cur = leave.getStartDate();
            while (!cur.isAfter(leave.getEndDate())) {
                final LocalDate date = cur;
                AttendanceRecord rec = attendanceRepository.findByUserIdAndWorkDate(leave.getUser().getId(), date)
                        .orElseGet(() -> {
                            AttendanceRecord created = new AttendanceRecord();
                            created.setUser(leave.getUser());
                            created.setOffice(leave.getOffice());
                            created.setWorkDate(date);
                            created.setStatus("On Leave");
                            created.setNotes(leave.getLeaveType() + " (Approved)");
                            return created;
                        });
                if (rec.getCheckInTime() == null) {
                    rec.setStatus("On Leave");
                    rec.setNotes(leave.getLeaveType() + " (Approved)");
                    attendanceRepository.save(rec);
                }
                cur = cur.plusDays(1);
            }
        }

        activityService.log(
                "Leave request " + normalized.toLowerCase(Locale.ROOT),
                leave.getUser().getFullName() + " (" + leave.getLeaveType() + ") marked " + normalized,
                actor, "employee", "OFFICE", leave.getOffice());
        auditService.record(actor, "APPROVER", leave.getOffice().getId(), "LEAVES", "STATUS_CHANGE",
                "LEAVE_REQUEST", saved.getId(), "INFO",
                "Leave " + saved.getId() + " changed from " + oldStatus + " to " + normalized,
                oldStatus, normalized);
        notificationService.notify(
                leave.getUser(), leave.getOffice(), "Leave " + normalized,
                "Your " + leave.getLeaveType() + " request (" + leave.getStartDate() + " to " + leave.getEndDate() + ") was " + normalized + " by " + actor + ".",
                "LEAVE", "LEAVE", saved.getId());
        return LeaveRequestDto.from(saved);
    }

    @Transactional
    public LeaveRequestDto cancelLeave(String leaveId, String username) {
        LeaveRequest leave = leaveRepository.findById(leaveId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave request not found: " + leaveId));
        User caller = findUser(username);
        if (!leave.getUser().getId().equals(caller.getId()) && !"Super Admin".equalsIgnoreCase(caller.getRole())) {
            throw new UnauthorizedException("You can only cancel your own leave requests.");
        }
        if ("Cancelled".equalsIgnoreCase(leave.getStatus()) || "Rejected".equalsIgnoreCase(leave.getStatus())) {
            throw new BadRequestException("Leave request is already " + leave.getStatus() + ".");
        }
        leave.setStatus("Cancelled");
        leave.setReviewedBy(username);
        leave.setReviewedAt(Instant.now());
        return LeaveRequestDto.from(leaveRepository.save(leave));
    }

    @Transactional
    public LeaveRequestDto uploadLeaveAttachment(String leaveId, MultipartFile file, String actor) {
        LeaveRequest leave = leaveRepository.findById(leaveId)
                .orElseThrow(() -> new ResourceNotFoundException("Leave request not found: " + leaveId));
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                leave.getAttachmentPublicId(), false, file, "oms/leaves/documents", "LEAVE", leave.getId(), actor);
        leave.setAttachmentUrl(uploaded.secureUrl());
        leave.setAttachmentPublicId(uploaded.publicId());
        return LeaveRequestDto.from(leaveRepository.save(leave));
    }

    // --- Module 08: Task & Deliverable Tracking ---
    @Transactional(readOnly = true)
    public PagedResponse<TaskDto> listTasks(String officeId, int page, int size) {
        return listTasksFiltered(officeId, null, null, null, false, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<TaskDto> listTasksFiltered(
            String officeId, String status, String priority, String assigneeId, boolean overdueOnly, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        boolean hasFilter = (status != null && !status.isBlank()) || (priority != null && !priority.isBlank())
                || (assigneeId != null && !assigneeId.isBlank()) || overdueOnly;
        if (!hasFilter) {
            if (officeId != null && !officeId.isBlank()) {
                return PagedResponse.from(taskRepository.findByOfficeIdOrderByCreatedAtDesc(officeId, pageable).map(TaskDto::from));
            }
            return PagedResponse.from(taskRepository.findAllByOrderByCreatedAtDesc(pageable).map(TaskDto::from));
        }
        return PagedResponse.from(taskRepository
                .searchTasks(officeId, status, priority, assigneeId, overdueOnly, LocalDate.now(), pageable)
                .map(TaskDto::from));
    }

    @Transactional
    public TaskDto createTask(TaskCreateRequest req, String username) {
        User creator = findUser(username);
        User assignee = (req.assignedToUserId() != null && !req.assignedToUserId().isBlank())
                ? userRepository.findById(req.assignedToUserId())
                    .orElseThrow(() -> new ResourceNotFoundException("Assignee not found: " + req.assignedToUserId()))
                : creator;
        Office office = resolveOffice(req.officeId(), creator);
        OfficeTask task = new OfficeTask();
        task.setOffice(office);
        task.setAssignedTo(assignee);
        task.setTitle(req.title().trim());
        task.setDescription(req.description());
        task.setDueDate(req.dueDate() != null ? req.dueDate() : LocalDate.now().plusDays(2));
        task.setPriority(req.priority() != null && !req.priority().isBlank() ? req.priority().trim() : "Medium");
        task.setStatus("Pending");
        OfficeTask saved = taskRepository.save(task);
        logTaskHistory(saved, username, "status", null, "Pending");
        notificationService.notify(
                assignee, office, "New Task Assigned",
                saved.getTitle() + " (" + saved.getPriority() + " priority, due " + saved.getDueDate() + ")",
                "TASK", "TASK", saved.getId());
        return TaskDto.from(saved);
    }

    @Transactional
    public TaskDto updateTask(String taskId, TaskCreateRequest req, String actor) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        if (!task.getTitle().equals(req.title().trim())) {
            logTaskHistory(task, actor, "title", task.getTitle(), req.title().trim());
            task.setTitle(req.title().trim());
        }
        task.setDescription(req.description());
        if (req.dueDate() != null) {
            task.setDueDate(req.dueDate());
        }
        if (req.priority() != null && !req.priority().isBlank() && !req.priority().equalsIgnoreCase(task.getPriority())) {
            logTaskHistory(task, actor, "priority", task.getPriority(), req.priority().trim());
            task.setPriority(req.priority().trim());
        }
        if (req.assignedToUserId() != null && !req.assignedToUserId().isBlank()) {
            User newAssignee = userRepository.findById(req.assignedToUserId())
                    .orElseThrow(() -> new ResourceNotFoundException("Assignee not found: " + req.assignedToUserId()));
            String oldName = task.getAssignedTo() != null ? task.getAssignedTo().getFullName() : null;
            task.setAssignedTo(newAssignee);
            logTaskHistory(task, actor, "assignee", oldName, newAssignee.getFullName());
        }
        return TaskDto.from(taskRepository.save(task));
    }

    @Transactional
    public TaskDto updateTaskStatus(String taskId, String status) {
        return updateTaskStatus(taskId, status, "system");
    }

    @Transactional
    public TaskDto updateTaskStatus(String taskId, String status, String actor) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        String oldStatus = task.getStatus();
        String newStatus = (status == null || status.isBlank()) ? "Completed" : status.trim();
        task.setStatus(newStatus);
        if ("Completed".equalsIgnoreCase(newStatus)) {
            task.setCompletedAt(Instant.now());
        }
        OfficeTask saved = taskRepository.save(task);
        logTaskHistory(saved, actor, "status", oldStatus, newStatus);
        return TaskDto.from(saved);
    }

    @Transactional(readOnly = true)
    public List<TaskHistoryDto> getTaskHistory(String taskId) {
        return taskHistoryRepository.findByTaskIdOrderByCreatedAtDesc(taskId).stream()
                .map(TaskHistoryDto::from).toList();
    }

    @Transactional
    public void deleteTask(String taskId) {
        OfficeTask task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found: " + taskId));
        taskRepository.delete(task);
    }

    // --- Module 09: Meetings & Room Scheduling ---
    @Transactional(readOnly = true)
    public List<MeetingRoomDto> listMeetingRooms(String officeId) {
        List<MeetingRoom> rooms = (officeId != null && !officeId.isBlank())
                ? meetingRoomRepository.findByOfficeIdOrderByNameAsc(officeId)
                : meetingRoomRepository.findByActiveTrueOrderByNameAsc();
        return rooms.stream().map(MeetingRoomDto::from).toList();
    }

    @Transactional
    public MeetingRoomDto createMeetingRoom(MeetingRoomRequest req) {
        Office office = officeRepository.findById(req.officeId())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()));
        if (meetingRoomRepository.existsByOfficeIdAndNameIgnoreCase(office.getId(), req.name().trim())) {
            throw new DuplicateResourceException("Meeting room already exists: " + req.name().trim());
        }
        MeetingRoom r = new MeetingRoom();
        r.setOffice(office);
        r.setName(req.name().trim());
        r.setFloorOrWing(req.floorOrWing());
        r.setCapacity(Math.max(1, req.capacity()));
        r.setAmenities(req.amenities());
        return MeetingRoomDto.from(meetingRoomRepository.save(r));
    }

    @Transactional(readOnly = true)
    public List<MeetingRoomDto> findAvailableRooms(String officeId, LocalDate date, String startTime, String endTime) {
        List<MeetingRoom> rooms = meetingRoomRepository.findByOfficeIdOrderByNameAsc(officeId);
        List<OfficeMeeting> booked = meetingRepository.findByOfficeIdAndMeetingDateAndStatusNotIgnoreCase(officeId, date, "Cancelled");
        return rooms.stream()
                .filter(MeetingRoom::isActive)
                .filter(room -> booked.stream().noneMatch(m ->
                        room.getId().equals(m.getRoomId()) && timesOverlap(startTime, endTime, m.getStartTime(), m.getEndTime())))
                .map(MeetingRoomDto::from)
                .toList();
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
        return createMeeting(req, null);
    }

    @Transactional
    public MeetingDto createMeeting(MeetingCreateRequest req, String organizer) {
        Office office = officeRepository.findById(req.officeId())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()));
        checkRoomConflict(office.getId(), req.roomId(), req.locationOrDetail(),
                req.meetingDate(), req.timeSlot(), req.startTime(), req.endTime(), null);

        OfficeMeeting meeting = new OfficeMeeting();
        meeting.setOffice(office);
        applyMeeting(meeting, req, organizer);
        OfficeMeeting saved = meetingRepository.save(meeting);

        notificationService.notify(
                null, office, "Meeting Scheduled: " + saved.getTitle(),
                saved.getMeetingDate() + " • " + saved.getTimeSlot() + " (" + saved.getMeetingType() + ")",
                "MEETING", "MEETING", saved.getId());
        return MeetingDto.from(saved);
    }

    @Transactional
    public MeetingDto updateMeeting(String meetingId, MeetingCreateRequest req, String actor) {
        OfficeMeeting meeting = meetingRepository.findById(meetingId)
                .orElseThrow(() -> new ResourceNotFoundException("Meeting not found: " + meetingId));
        checkRoomConflict(meeting.getOffice().getId(), req.roomId(), req.locationOrDetail(),
                req.meetingDate(), req.timeSlot(), req.startTime(), req.endTime(), meetingId);
        applyMeeting(meeting, req, meeting.getOrganizerUsername() != null ? meeting.getOrganizerUsername() : actor);
        return MeetingDto.from(meetingRepository.save(meeting));
    }

    @Transactional
    public void deleteMeeting(String meetingId) {
        OfficeMeeting meeting = meetingRepository.findById(meetingId)
                .orElseThrow(() -> new ResourceNotFoundException("Meeting not found: " + meetingId));
        meetingRepository.delete(meeting);
    }

    // --- Module 10: Notice & Announcement Board ---
    @Transactional(readOnly = true)
    public PagedResponse<NoticeDto> listNotices(String officeId, int page, int size) {
        return listNoticesFiltered(officeId, false, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<NoticeDto> listNoticesFiltered(String officeId, boolean includeExpired, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        if (officeId != null && !officeId.isBlank()) {
            if (includeExpired) {
                return PagedResponse.from(noticeRepository.findGlobalAndOfficeNotices(officeId, pageable).map(NoticeDto::from));
            }
            return PagedResponse.from(noticeRepository
                    .findActiveGlobalAndOfficeNotices(officeId, Instant.now(), pageable)
                    .map(NoticeDto::from));
        }
        return PagedResponse.from(noticeRepository.findAllByOrderByPublishedAtDesc(pageable).map(NoticeDto::from));
    }

    @Transactional
    public NoticeDto createNotice(NoticeCreateRequest req) {
        return createNotice(req, "system");
    }

    @Transactional
    public NoticeDto createNotice(NoticeCreateRequest req, String actor) {
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        OfficeNotice notice = new OfficeNotice();
        notice.setOffice(office);
        notice.setTitle(req.title().trim());
        notice.setDetail(req.detail().trim());
        notice.setCategory(req.category() != null && !req.category().isBlank() ? req.category().trim() : "General");
        notice.setStatus(req.status() != null && !req.status().isBlank() ? req.status().trim() : "Published");
        notice.setPinned(Boolean.TRUE.equals(req.pinned()));
        notice.setExpiresAt(req.expiresAt());
        notice.setVisibility(req.visibility() != null && !req.visibility().isBlank() ? req.visibility().trim().toUpperCase(Locale.ROOT) : "ALL");
        notice.setCreatedBy(actor);
        OfficeNotice saved = noticeRepository.save(notice);

        if ("Published".equalsIgnoreCase(saved.getStatus())) {
            notificationService.notify(
                    null, office, "[" + saved.getCategory() + "] " + saved.getTitle(),
                    saved.getDetail(), "NOTICE", "NOTICE", saved.getId());
        }
        return NoticeDto.from(saved);
    }

    @Transactional
    public NoticeDto updateNotice(String noticeId, NoticeCreateRequest req) {
        OfficeNotice notice = noticeRepository.findById(noticeId)
                .orElseThrow(() -> new ResourceNotFoundException("Notice not found: " + noticeId));
        notice.setTitle(req.title().trim());
        notice.setDetail(req.detail().trim());
        if (req.category() != null && !req.category().isBlank()) notice.setCategory(req.category().trim());
        if (req.status() != null && !req.status().isBlank()) notice.setStatus(req.status().trim());
        if (req.pinned() != null) notice.setPinned(req.pinned());
        notice.setExpiresAt(req.expiresAt());
        if (req.visibility() != null && !req.visibility().isBlank()) notice.setVisibility(req.visibility().trim().toUpperCase(Locale.ROOT));
        return NoticeDto.from(noticeRepository.save(notice));
    }

    @Transactional
    public NoticeDto uploadNoticeAttachment(String noticeId, MultipartFile file, String actor) {
        OfficeNotice notice = noticeRepository.findById(noticeId)
                .orElseThrow(() -> new ResourceNotFoundException("Notice not found: " + noticeId));
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                notice.getAttachmentPublicId(), false, file, "oms/notices/documents", "NOTICE", notice.getId(), actor);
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

    // --- Helpers ---
    private void applyMeeting(OfficeMeeting meeting, MeetingCreateRequest req, String organizer) {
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
        meeting.setRoomId(req.roomId());
        meeting.setStartTime(req.startTime());
        meeting.setEndTime(req.endTime());
        meeting.setStatus(req.status() != null && !req.status().isBlank() ? req.status().trim() : "Scheduled");
        meeting.setOrganizerUsername(organizer);
    }

    private void checkRoomConflict(String officeId, String roomId, String locationOrDetail,
                                   LocalDate date, String timeSlot, String startTime, String endTime,
                                   String excludeMeetingId) {
        List<OfficeMeeting> existing = meetingRepository.findByOfficeIdAndMeetingDateAndStatusNotIgnoreCase(officeId, date, "Cancelled");
        for (OfficeMeeting m : existing) {
            if (excludeMeetingId != null && excludeMeetingId.equals(m.getId())) continue;
            boolean sameRoom = (roomId != null && !roomId.isBlank() && roomId.equals(m.getRoomId()))
                    || (roomId == null && locationOrDetail != null && locationOrDetail.equalsIgnoreCase(m.getLocationOrDetail()));
            if (!sameRoom) continue;
            if (startTime != null && endTime != null && m.getStartTime() != null && m.getEndTime() != null) {
                if (timesOverlap(startTime, endTime, m.getStartTime(), m.getEndTime())) {
                    throw new DuplicateResourceException("Booking conflict: room is already reserved during " + m.getStartTime() + " - " + m.getEndTime());
                }
            } else if (timeSlot != null && timeSlot.equalsIgnoreCase(m.getTimeSlot())) {
                throw new DuplicateResourceException("Booking conflict: room is already booked for slot " + m.getTimeSlot());
            }
        }
    }

    private boolean timesOverlap(String s1, String e1, String s2, String e2) {
        if (s1 == null || e1 == null || s2 == null || e2 == null) return false;
        try {
            LocalTime start1 = LocalTime.parse(s1);
            LocalTime end1 = LocalTime.parse(e1);
            LocalTime start2 = LocalTime.parse(s2);
            LocalTime end2 = LocalTime.parse(e2);
            return start1.isBefore(end2) && start2.isBefore(end1);
        } catch (Exception ex) {
            return s1.equalsIgnoreCase(s2) && e1.equalsIgnoreCase(e2);
        }
    }

    private LeaveBalanceDto computeLeaveBalance(String userId, String officeId, OrganizationSettings settings) {
        int casualUsed = leaveRepository.sumUsedDaysByUserAndType(userId, "Casual Leave");
        int sickUsed = leaveRepository.sumUsedDaysByUserAndType(userId, "Sick Leave");
        return new LeaveBalanceDto(casualUsed, settings.getDefaultCasualLeaves(), sickUsed, settings.getDefaultSickLeaves());
    }

    private void logTaskHistory(OfficeTask task, String actor, String field, String oldVal, String newVal) {
        TaskHistory h = new TaskHistory();
        h.setTask(task);
        h.setChangedBy(actor != null ? actor : "system");
        h.setFieldName(field);
        h.setOldValue(oldVal);
        h.setNewValue(newVal);
        taskHistoryRepository.save(h);
    }

    private int calculateWorkMinutes(Instant in, Instant out) {
        if (in == null || out == null || out.isBefore(in)) return 0;
        return (int) Math.max(0, Duration.between(in, out).toMinutes());
    }

    private void applyCheckInPunctuality(
            AttendanceRecord record, User user, Office office, LocalDate workDate,
            Instant punchTime, String syncSource, String clientPunchId) {
        OrganizationSettings settings = workspaceConfigService.getOrCreateSettings(office.getId());
        ZoneId zone;
        try {
            zone = ZoneId.of(settings.getTimezone());
        } catch (Exception ex) {
            zone = ZoneId.of("Asia/Kolkata");
        }

        String shiftStartStr = settings.getDefaultShiftStart();
        int graceMinutes = settings.getGracePeriodMinutes();
        int halfDayMinutes = settings.getHalfDayThresholdMinutes();

        // Use assigned shift roster start time if employee profile matches user email
        Optional<Employee> empOpt = employeeRepository.findFirstByEmailIgnoreCase(user.getEmail());
        if (empOpt.isPresent()) {
            Optional<ShiftRoster> rosterOpt = shiftRosterRepository.findFirstByEmployeeIdAndRosterDate(empOpt.get().getId(), workDate);
            if (rosterOpt.isPresent() && rosterOpt.get().getShift() != null) {
                ShiftDefinition s = rosterOpt.get().getShift();
                shiftStartStr = s.getStartTime();
                graceMinutes = s.getGracePeriodMinutes();
                halfDayMinutes = s.getHalfDayThresholdMinutes();
            }
        }

        LocalTime shiftStart;
        try {
            shiftStart = LocalTime.parse(shiftStartStr);
        } catch (Exception ex) {
            shiftStart = LocalTime.of(9, 0);
        }

        ZonedDateTime localCheckIn = punchTime.atZone(zone);
        ZonedDateTime shiftCutoff = ZonedDateTime.of(workDate, shiftStart, zone);
        long minutesAfterStart = Duration.between(shiftCutoff, localCheckIn).toMinutes();
        int lateMinutes = (int) Math.max(0, minutesAfterStart);

        String punctualityStatus;
        if (minutesAfterStart <= graceMinutes) {
            punctualityStatus = "On Time";
        } else if (minutesAfterStart <= halfDayMinutes) {
            punctualityStatus = "Late";
        } else {
            punctualityStatus = "Half-Day";
        }

        record.setCheckInTime(punchTime);
        record.setStatus(punctualityStatus);
        record.setLateMinutes(lateMinutes);
        record.setSyncSource(syncSource);
        if (clientPunchId != null && !clientPunchId.isBlank()) {
            record.setClientPunchId(clientPunchId.trim());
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
}
