package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.service.WorkspaceConfigService;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/workspace")
public class WorkspaceConfigController {

    private final WorkspaceConfigService workspaceConfigService;

    public WorkspaceConfigController(WorkspaceConfigService workspaceConfigService) {
        this.workspaceConfigService = workspaceConfigService;
    }

    @GetMapping("/settings")
    public ResponseEntity<ApiResponse<WorkspaceSettingsDto>> getSettings(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(workspaceConfigService.getSettingsDto(officeId)));
    }

    @PutMapping("/settings")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<WorkspaceSettingsDto>> updateSettings(
            @Valid @RequestBody WorkspaceSettingsRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Workspace settings updated",
                workspaceConfigService.updateSettings(request, actor)));
    }

    @GetMapping("/holidays")
    public ResponseEntity<ApiResponse<List<HolidayDto>>> listHolidays(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(workspaceConfigService.listHolidays(officeId)));
    }

    @PostMapping("/holidays")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<HolidayDto>> createHoliday(
            @Valid @RequestBody HolidayRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Holiday created",
                workspaceConfigService.createHoliday(request)));
    }

    @PutMapping("/holidays/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<HolidayDto>> updateHoliday(
            @PathVariable String id,
            @Valid @RequestBody HolidayRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Holiday updated",
                workspaceConfigService.updateHoliday(id, request)));
    }

    @DeleteMapping("/holidays/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteHoliday(@PathVariable String id) {
        workspaceConfigService.deleteHoliday(id);
        return ResponseEntity.ok(ApiResponse.ok("Holiday deleted", null));
    }

    @GetMapping("/shifts")
    public ResponseEntity<ApiResponse<List<ShiftDefinitionDto>>> listShifts(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(workspaceConfigService.listShifts(officeId)));
    }

    @PostMapping("/shifts")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<ShiftDefinitionDto>> createShift(
            @Valid @RequestBody ShiftDefinitionRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Shift created",
                workspaceConfigService.createShift(request)));
    }

    @PutMapping("/shifts/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<ShiftDefinitionDto>> updateShift(
            @PathVariable String id,
            @Valid @RequestBody ShiftDefinitionRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Shift updated",
                workspaceConfigService.updateShift(id, request)));
    }

    @DeleteMapping("/shifts/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteShift(@PathVariable String id) {
        workspaceConfigService.deleteShift(id);
        return ResponseEntity.ok(ApiResponse.ok("Shift deleted", null));
    }

    @GetMapping("/roster")
    public ResponseEntity<ApiResponse<List<ShiftRosterDto>>> listRoster(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate rosterDate) {
        return ResponseEntity.ok(ApiResponse.ok(workspaceConfigService.listRoster(officeId, rosterDate)));
    }

    @PostMapping("/roster")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<ShiftRosterDto>> assignRoster(
            @Valid @RequestBody ShiftRosterRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Shift roster assigned",
                workspaceConfigService.assignRoster(request)));
    }

    @GetMapping("/roster/range")
    public ResponseEntity<ApiResponse<List<ShiftRosterDto>>> listRosterRange(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String employeeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {
        return ResponseEntity.ok(ApiResponse.ok(
                workspaceConfigService.listRosterRange(officeId, employeeId, startDate, endDate)));
    }

    @PutMapping("/roster/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<ShiftRosterDto>> updateRoster(
            @PathVariable String id,
            @Valid @RequestBody ShiftRosterRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                "Shift roster updated",
                workspaceConfigService.updateRoster(id, request)));
    }

    @DeleteMapping("/roster/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteRoster(@PathVariable String id) {
        workspaceConfigService.deleteRoster(id);
        return ResponseEntity.ok(ApiResponse.ok("Roster assignment deleted", null));
    }
}
