package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.OfficeOpsService;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/office-ops")
public class OfficeOpsController {

    private final OfficeOpsService officeOpsService;

    public OfficeOpsController(OfficeOpsService officeOpsService) {
        this.officeOpsService = officeOpsService;
    }

    @GetMapping("/dashboard")
    public ResponseEntity<ApiResponse<OfficeDashboardSummaryDto>> getDashboard(
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.getDashboardSummary(authentication.getName(), officeId)));
    }

    @PostMapping("/attendance/check-in")
    public ResponseEntity<ApiResponse<AttendanceDto>> checkIn(
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Checked in successfully", officeOpsService.checkIn(authentication.getName(), officeId)));
    }

    @PostMapping("/attendance/check-out")
    public ResponseEntity<ApiResponse<AttendanceDto>> checkOut(
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Checked out successfully", officeOpsService.checkOut(authentication.getName(), officeId)));
    }

    @PatchMapping("/attendance/{attendanceId}/correct")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<AttendanceDto>> correctAttendance(
            @PathVariable String attendanceId,
            @Valid @RequestBody AttendanceCorrectionRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Attendance record corrected",
                officeOpsService.correctAttendance(attendanceId, request, authentication.getName())));
    }

    @PostMapping("/attendance/sync")
    public ResponseEntity<ApiResponse<OfflineSyncResultDto>> syncOfflineAttendance(
            @RequestBody OfflineSyncRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Offline attendance synced",
                officeOpsService.syncOfflinePunches(authentication.getName(), request)));
    }

    @GetMapping("/attendance/sync/history")
    public ResponseEntity<ApiResponse<PagedResponse<OfflineSyncLogDto>>> listSyncHistory(
            @RequestParam(defaultValue = "false") boolean all,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        boolean includeAll = all && authentication.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().contains("SUPER_ADMIN") || a.getAuthority().contains("OFFICE_ADMIN"));
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listSyncHistory(authentication.getName(), includeAll, page, size)));
    }

    @GetMapping("/attendance")
    public ResponseEntity<ApiResponse<PagedResponse<AttendanceDto>>> listAttendance(
            @RequestParam(required = false) String status,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAttendanceFiltered(authentication.getName(), status, startDate, endDate, page, size)));
    }

    @GetMapping("/attendance/all")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<PagedResponse<AttendanceDto>>> listAllAttendance(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAllAttendanceFiltered(officeId, status, startDate, endDate, page, size)));
    }

    @GetMapping("/leaves/types")
    public ResponseEntity<ApiResponse<List<LeaveTypeDto>>> listLeaveTypes(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listLeaveTypes(officeId)));
    }

    @PostMapping("/leaves/types")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<LeaveTypeDto>> createLeaveType(@Valid @RequestBody LeaveTypeRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Leave type created", officeOpsService.createLeaveType(request)));
    }

    @GetMapping("/leaves/balance")
    public ResponseEntity<ApiResponse<LeaveBalanceDto>> getLeaveBalance(
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.getLeaveBalance(authentication.getName(), officeId)));
    }

    @GetMapping("/leaves")
    public ResponseEntity<ApiResponse<PagedResponse<LeaveRequestDto>>> listLeaves(
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String leaveType,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listLeavesFiltered(authentication.getName(), status, leaveType, page, size)));
    }

    @GetMapping("/leaves/all")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<PagedResponse<LeaveRequestDto>>> listAllLeaves(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String leaveType,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAllLeavesFiltered(officeId, status, leaveType, page, size)));
    }

    @PostMapping("/leaves")
    public ResponseEntity<ApiResponse<LeaveRequestDto>> applyLeave(
            @Valid @RequestBody LeaveRequestCreate request,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Leave request submitted", officeOpsService.applyLeave(authentication.getName(), request)));
    }

    @PatchMapping("/leaves/{leaveId}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<LeaveRequestDto>> updateLeaveStatus(
            @PathVariable String leaveId,
            @RequestBody Map<String, String> body,
            Authentication authentication) {
        String status = body.getOrDefault("status", "Approved");
        String remarks = body.get("remarks");
        return ResponseEntity.ok(ApiResponse.ok(
                "Leave status updated",
                officeOpsService.updateLeaveStatus(leaveId, status, remarks, authentication.getName())));
    }

    @PatchMapping("/leaves/{leaveId}/cancel")
    public ResponseEntity<ApiResponse<LeaveRequestDto>> cancelLeave(
            @PathVariable String leaveId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Leave request cancelled",
                officeOpsService.cancelLeave(leaveId, authentication.getName())));
    }

    @PostMapping(value = "/leaves/{leaveId}/attachment", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<LeaveRequestDto>> uploadLeaveAttachment(
            @PathVariable String leaveId,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Leave attachment uploaded",
                officeOpsService.uploadLeaveAttachment(leaveId, file, authentication.getName())));
    }

    @GetMapping("/tasks")
    public ResponseEntity<ApiResponse<PagedResponse<TaskDto>>> listTasks(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String priority,
            @RequestParam(required = false) String assigneeId,
            @RequestParam(defaultValue = "false") boolean overdueOnly,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listTasksFiltered(officeId, status, priority, assigneeId, overdueOnly, page, size)));
    }

    @PostMapping("/tasks")
    public ResponseEntity<ApiResponse<TaskDto>> createTask(
            @Valid @RequestBody TaskCreateRequest request,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Task created", officeOpsService.createTask(request, authentication.getName())));
    }

    @PutMapping("/tasks/{taskId}")
    public ResponseEntity<ApiResponse<TaskDto>> updateTask(
            @PathVariable String taskId,
            @Valid @RequestBody TaskCreateRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok("Task updated",
                officeOpsService.updateTask(taskId, request, authentication.getName())));
    }

    @PatchMapping("/tasks/{taskId}/status")
    public ResponseEntity<ApiResponse<TaskDto>> updateTaskStatus(
            @PathVariable String taskId,
            @RequestBody Map<String, String> body,
            Authentication authentication) {
        String status = body.getOrDefault("status", "Completed");
        String actor = authentication != null ? authentication.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok("Task status updated",
                officeOpsService.updateTaskStatus(taskId, status, actor)));
    }

    @GetMapping("/tasks/{taskId}/history")
    public ResponseEntity<ApiResponse<List<TaskHistoryDto>>> getTaskHistory(@PathVariable String taskId) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.getTaskHistory(taskId)));
    }

    @DeleteMapping("/tasks/{taskId}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteTask(@PathVariable String taskId) {
        officeOpsService.deleteTask(taskId);
        return ResponseEntity.ok(ApiResponse.ok("Task deleted", null));
    }

    @GetMapping("/rooms")
    public ResponseEntity<ApiResponse<List<MeetingRoomDto>>> listMeetingRooms(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listMeetingRooms(officeId)));
    }

    @PostMapping("/rooms")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<MeetingRoomDto>> createMeetingRoom(
            @Valid @RequestBody MeetingRoomRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Meeting room created", officeOpsService.createMeetingRoom(request)));
    }

    @GetMapping("/rooms/available")
    public ResponseEntity<ApiResponse<List<MeetingRoomDto>>> findAvailableRooms(
            @RequestParam String officeId,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam String startTime,
            @RequestParam String endTime) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.findAvailableRooms(officeId, date, startTime, endTime)));
    }

    @GetMapping("/meetings")
    public ResponseEntity<ApiResponse<PagedResponse<MeetingDto>>> listMeetings(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listMeetings(officeId, page, size)));
    }

    @PostMapping("/meetings")
    public ResponseEntity<ApiResponse<MeetingDto>> createMeeting(
            @Valid @RequestBody MeetingCreateRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : null;
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Meeting scheduled", officeOpsService.createMeeting(request, actor)));
    }

    @PutMapping("/meetings/{meetingId}")
    public ResponseEntity<ApiResponse<MeetingDto>> updateMeeting(
            @PathVariable String meetingId,
            @Valid @RequestBody MeetingCreateRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : null;
        return ResponseEntity.ok(ApiResponse.ok("Meeting updated",
                officeOpsService.updateMeeting(meetingId, request, actor)));
    }

    @DeleteMapping("/meetings/{meetingId}")
    public ResponseEntity<ApiResponse<Void>> deleteMeeting(@PathVariable String meetingId) {
        officeOpsService.deleteMeeting(meetingId);
        return ResponseEntity.ok(ApiResponse.ok("Meeting deleted", null));
    }

    @GetMapping("/notices")
    public ResponseEntity<ApiResponse<PagedResponse<NoticeDto>>> listNotices(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "false") boolean includeExpired,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listNoticesFiltered(officeId, includeExpired, page, size)));
    }

    @PostMapping("/notices")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<NoticeDto>> createNotice(
            @Valid @RequestBody NoticeCreateRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Notice published", officeOpsService.createNotice(request, actor)));
    }

    @PutMapping("/notices/{noticeId}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<NoticeDto>> updateNotice(
            @PathVariable String noticeId,
            @Valid @RequestBody NoticeCreateRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Notice updated", officeOpsService.updateNotice(noticeId, request)));
    }

    @PostMapping(value = "/notices/{noticeId}/attachment", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<NoticeDto>> uploadNoticeAttachment(
            @PathVariable String noticeId,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Notice attachment uploaded",
                officeOpsService.uploadNoticeAttachment(noticeId, file, authentication.getName())));
    }

    @DeleteMapping("/notices/{noticeId}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteNotice(@PathVariable String noticeId) {
        officeOpsService.deleteNotice(noticeId);
        return ResponseEntity.ok(ApiResponse.ok("Notice deleted", null));
    }
}
