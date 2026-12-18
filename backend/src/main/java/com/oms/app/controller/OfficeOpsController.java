package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.OfficeOpsService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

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
            @RequestParam(required = false) Double latitude,
            @RequestParam(required = false) Double longitude,
            @RequestParam(required = false) String punchMethod,
            @RequestParam(required = false) String biometricDeviceId,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Checked in successfully",
                        officeOpsService.checkIn(authentication.getName(), officeId, latitude, longitude,
                                punchMethod, biometricDeviceId)));
    }

    @PostMapping("/attendance/check-out")
    public ResponseEntity<ApiResponse<AttendanceDto>> checkOut(
            @RequestParam(required = false) String officeId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Checked out successfully", officeOpsService.checkOut(authentication.getName(), officeId)));
    }

    @PostMapping("/attendance/sync")
    public ResponseEntity<ApiResponse<OfflineSyncResultDto>> syncOfflineAttendance(
            @RequestBody OfflineSyncRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Offline attendance synced",
                officeOpsService.syncOfflinePunches(authentication.getName(), request)));
    }

    @GetMapping("/attendance")
    public ResponseEntity<ApiResponse<PagedResponse<AttendanceDto>>> listAttendance(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAttendance(authentication.getName(), page, size)));
    }

    @GetMapping("/attendance/all")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<PagedResponse<AttendanceDto>>> listAllAttendance(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAllAttendance(officeId, page, size)));
    }

    @GetMapping("/leaves")
    public ResponseEntity<ApiResponse<PagedResponse<LeaveRequestDto>>> listLeaves(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listLeaves(authentication.getName(), page, size)));
    }

    @GetMapping("/leaves/all")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<PagedResponse<LeaveRequestDto>>> listAllLeaves(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAllLeaves(officeId, page, size)));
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
        return ResponseEntity.ok(ApiResponse.ok(
                "Leave status updated",
                officeOpsService.updateLeaveStatus(leaveId, status, authentication.getName())));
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
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listTasks(officeId, page, size)));
    }

    @PostMapping("/tasks")
    public ResponseEntity<ApiResponse<TaskDto>> createTask(
            @Valid @RequestBody TaskCreateRequest request,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Task created", officeOpsService.createTask(request, authentication.getName())));
    }

    @PatchMapping("/tasks/{taskId}/status")
    public ResponseEntity<ApiResponse<TaskDto>> updateTaskStatus(
            @PathVariable String taskId,
            @RequestBody Map<String, String> body) {
        String status = body.getOrDefault("status", "Completed");
        return ResponseEntity.ok(ApiResponse.ok("Task status updated", officeOpsService.updateTaskStatus(taskId, status)));
    }

    @DeleteMapping("/tasks/{taskId}")
    public ResponseEntity<ApiResponse<Void>> deleteTask(@PathVariable String taskId) {
        officeOpsService.deleteTask(taskId);
        return ResponseEntity.ok(ApiResponse.ok("Task deleted", null));
    }

    @GetMapping("/meetings")
    public ResponseEntity<ApiResponse<PagedResponse<MeetingDto>>> listMeetings(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listMeetings(officeId, page, size)));
    }

    @PostMapping("/meetings")
    public ResponseEntity<ApiResponse<MeetingDto>> createMeeting(@Valid @RequestBody MeetingCreateRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Meeting scheduled", officeOpsService.createMeeting(request)));
    }

    @DeleteMapping("/meetings/{meetingId}")
    public ResponseEntity<ApiResponse<Void>> deleteMeeting(@PathVariable String meetingId) {
        officeOpsService.deleteMeeting(meetingId);
        return ResponseEntity.ok(ApiResponse.ok("Meeting deleted", null));
    }

    @GetMapping("/notices")
    public ResponseEntity<ApiResponse<PagedResponse<NoticeDto>>> listNotices(
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listNotices(officeId, page, size)));
    }

    @PostMapping("/notices")
    public ResponseEntity<ApiResponse<NoticeDto>> createNotice(@Valid @RequestBody NoticeCreateRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Notice published", officeOpsService.createNotice(request)));
    }

    @PostMapping(value = "/notices/{noticeId}/attachment", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<NoticeDto>> uploadNoticeAttachment(
            @PathVariable String noticeId,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Notice attachment uploaded",
                officeOpsService.uploadNoticeAttachment(noticeId, file, authentication.getName())));
    }

    @DeleteMapping("/notices/{noticeId}")
    public ResponseEntity<ApiResponse<Void>> deleteNotice(@PathVariable String noticeId) {
        officeOpsService.deleteNotice(noticeId);
        return ResponseEntity.ok(ApiResponse.ok("Notice deleted", null));
    }
}
