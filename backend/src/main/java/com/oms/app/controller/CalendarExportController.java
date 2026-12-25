package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.CalendarExportService;
import com.oms.app.service.CalendarExportService.CalendarEventDto;
import com.oms.app.service.CalendarExportService.IcsExportResult;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * REST endpoints for previewing OMS calendar events (reusing {@code office_meetings})
 * and exporting RFC 5545 (.ics) files for manual Google Calendar import.
 *
 * <p>No Google OAuth or Google Calendar API integration is performed here.
 */
@RestController
@RequestMapping("/api/calendar")
public class CalendarExportController {

    private static final MediaType TEXT_CALENDAR = MediaType.parseMediaType("text/calendar; charset=UTF-8");

    private final CalendarExportService service;

    public CalendarExportController(CalendarExportService service) {
        this.service = service;
    }

    public record SelectedEventsExportReq(@NotEmpty(message = "Select at least one event") List<String> eventIds) {}

    @GetMapping("/events")
    public ResponseEntity<ApiResponse<List<CalendarEventDto>>> listEvents(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {
        return ResponseEntity.ok(ApiResponse.ok(service.listEvents(officeId, startDate, endDate)));
    }

    @GetMapping("/events/upcoming")
    public ResponseEntity<ApiResponse<List<CalendarEventDto>>> upcomingEvents(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listUpcomingEvents(officeId)));
    }

    @GetMapping("/events/{id}")
    public ResponseEntity<ApiResponse<CalendarEventDto>> getEvent(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getEventById(id)));
    }

    @GetMapping("/export/summary")
    public ResponseEntity<ApiResponse<Map<String, Object>>> exportSummary(
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getCalendarSummary(officeId)));
    }

    @GetMapping("/export/ics")
    public ResponseEntity<byte[]> exportIcs(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false, defaultValue = "false") boolean upcomingOnly,
            Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        IcsExportResult result = service.exportIcs(officeId, startDate, endDate, upcomingOnly, actor);
        return buildIcsResponse(result);
    }

    @PostMapping("/export/ics/selected")
    public ResponseEntity<byte[]> exportSelectedIcs(
            @Valid @RequestBody SelectedEventsExportReq req,
            Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        IcsExportResult result = service.exportSelectedIcs(req.eventIds(), actor);
        return buildIcsResponse(result);
    }

    private ResponseEntity<byte[]> buildIcsResponse(IcsExportResult result) {
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + result.filename() + "\"")
                .header("X-Calendar-Event-Count", String.valueOf(result.eventCount()))
                .contentType(TEXT_CALENDAR)
                .body(result.content().getBytes(StandardCharsets.UTF_8));
    }
}
