package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.OfficeOpsDtos.*;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.OfficeOpsService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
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

    @GetMapping("/attendance")
    public ResponseEntity<ApiResponse<PagedResponse<AttendanceDto>>> listAttendance(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listAttendance(authentication.getName(), page, size)));
    }

    @GetMapping("/leaves")
    public ResponseEntity<ApiResponse<PagedResponse<LeaveRequestDto>>> listLeaves(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                officeOpsService.listLeaves(authentication.getName(), page, size)));
    }

    @PostMapping("/leaves")
    public ResponseEntity<ApiResponse<LeaveRequestDto>> applyLeave(
            @Valid @RequestBody LeaveRequestCreate request,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Leave request submitted", officeOpsService.applyLeave(authentication.getName(), request)));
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
            @RequestParam String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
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

    @GetMapping("/meetings")
    public ResponseEntity<ApiResponse<PagedResponse<MeetingDto>>> listMeetings(
            @RequestParam String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listMeetings(officeId, page, size)));
    }

    @PostMapping("/meetings")
    public ResponseEntity<ApiResponse<MeetingDto>> createMeeting(@Valid @RequestBody MeetingCreateRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Meeting scheduled", officeOpsService.createMeeting(request)));
    }

    @GetMapping("/notices")
    public ResponseEntity<ApiResponse<PagedResponse<NoticeDto>>> listNotices(
            @RequestParam String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(ApiResponse.ok(officeOpsService.listNotices(officeId, page, size)));
    }

    @PostMapping("/notices")
    public ResponseEntity<ApiResponse<NoticeDto>> createNotice(@Valid @RequestBody NoticeCreateRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Notice published", officeOpsService.createNotice(request)));
    }
}
