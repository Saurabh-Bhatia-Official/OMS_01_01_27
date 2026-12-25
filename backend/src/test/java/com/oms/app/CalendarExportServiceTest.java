package com.oms.app;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Office;
import com.oms.app.model.OfficeMeeting;
import com.oms.app.repository.OfficeMeetingRepository;
import com.oms.app.service.AuditService;
import com.oms.app.service.CalendarExportService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.JdbcTemplate;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class CalendarExportServiceTest {

    @Mock private OfficeMeetingRepository meetingRepository;
    @Mock private AuditService auditService;
    @Mock private JdbcTemplate jdbc;

    private CalendarExportService service() {
        return new CalendarExportService(meetingRepository, auditService, jdbc);
    }

    private OfficeMeeting sampleMeeting(String id, String title, LocalDate date, String startTime, String endTime,
                                        String location, String status, String organizer, String slot) {
        Office office = new Office();
        office.setId("off-1");
        OfficeMeeting m = new OfficeMeeting();
        m.setId(id);
        m.setOffice(office);
        m.setTitle(title);
        m.setMeetingDate(date);
        m.setStartTime(startTime);
        m.setEndTime(endTime);
        m.setTimeSlot(slot != null ? slot : "");
        m.setLocationOrDetail(location);
        m.setStatus(status);
        m.setMeetingType("In-Person");
        m.setOrganizerUsername(organizer);
        return m;
    }

    @Test
    void buildRfc5545Calendar_containsRequiredFieldsAndEscapesSpecialChars() {
        OfficeMeeting m = sampleMeeting(
                "mtg-101",
                "Q4 Review, Budget; Plan\\Draft",
                LocalDate.of(2026, 12, 25),
                "10:00",
                "11:30",
                "Boardroom A, Floor 3; HQ",
                "Scheduled",
                "alice@company.com",
                "10:00 - 11:30"
        );

        String ics = CalendarExportService.buildRfc5545Calendar(List.of(m), ZoneId.of("Asia/Kolkata"));
        assertTrue(ics.contains("BEGIN:VCALENDAR\r\n"));
        assertTrue(ics.contains("VERSION:2.0\r\n"));
        assertTrue(ics.contains("PRODID:-//OMS Enterprise//Calendar Export//EN\r\n"));
        assertTrue(ics.contains("CALSCALE:GREGORIAN\r\n"));
        assertTrue(ics.contains("METHOD:PUBLISH\r\n"));
        assertTrue(ics.contains("BEGIN:VEVENT\r\n"));
        assertTrue(ics.contains("UID:mtg-101@oms-enterprise\r\n"));
        assertTrue(ics.contains("DTSTAMP:"));
        // 10:00 IST == 04:30 UTC, 11:30 IST == 06:00 UTC
        assertTrue(ics.contains("DTSTART:20261225T043000Z\r\n"));
        assertTrue(ics.contains("DTEND:20261225T060000Z\r\n"));
        assertTrue(ics.contains("SUMMARY:Q4 Review\\, Budget\\; Plan\\\\Draft\r\n"));
        assertTrue(ics.contains("LOCATION:Boardroom A\\, Floor 3\\; HQ\r\n"));
        assertTrue(ics.contains("STATUS:CONFIRMED\r\n"));
        assertTrue(ics.contains("ORGANIZER:mailto:alice@company.com\r\n"));
        assertTrue(ics.contains("END:VEVENT\r\n"));
        assertTrue(ics.contains("END:VCALENDAR\r\n"));
    }

    @Test
    void buildRfc5545Calendar_foldsLinesLongerThan75Octets() {
        String longTitle = "Very Long Quarterly Cross-Functional Executive Planning Meeting With Extended Agenda Items And Details";
        OfficeMeeting m = sampleMeeting("mtg-fold", longTitle, LocalDate.of(2026, 12, 26), null, null, "Room 1", "Tentative", "bob", "");
        String ics = CalendarExportService.buildRfc5545Calendar(List.of(m), ZoneId.of("UTC"));
        for (String line : ics.split("\r\n")) {
            assertTrue(line.getBytes(StandardCharsets.UTF_8).length <= 75,
                    "Line exceeded 75 octets: " + line);
        }
        assertTrue(ics.contains("DTSTART;VALUE=DATE:20261226\r\n"));
        assertTrue(ics.contains("DTEND;VALUE=DATE:20261227\r\n"));
        assertTrue(ics.contains("STATUS:TENTATIVE\r\n"));
        assertTrue(ics.contains("ORGANIZER;CN=bob:mailto:bob@oms.local\r\n"));
    }

    @Test
    void exportIcs_invalidDateRange_throwsBadRequest() {
        assertThrows(BadRequestException.class, () -> service().exportIcs(
                null, LocalDate.of(2026, 12, 30), LocalDate.of(2026, 12, 20), false, "admin"));
    }

    @Test
    void exportIcs_filtersByDateRangeAndGeneratesFilename() {
        LocalDate d1 = LocalDate.of(2026, 12, 10);
        LocalDate d2 = LocalDate.of(2026, 12, 25);
        LocalDate d3 = LocalDate.of(2027, 1, 10);
        when(meetingRepository.findAllByOrderByMeetingDateAsc(any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(
                        sampleMeeting("m1", "Early", d1, "09:00", "10:00", "R1", "Scheduled", "a", ""),
                        sampleMeeting("m2", "In Range", d2, "14:00", "15:00", "R2", "Scheduled", "b", ""),
                        sampleMeeting("m3", "Late", d3, "16:00", "17:00", "R3", "Scheduled", "c", "")
                )));

        CalendarExportService.IcsExportResult res = service().exportIcs(
                null, LocalDate.of(2026, 12, 20), LocalDate.of(2026, 12, 31), false, "admin");
        assertEquals(1, res.eventCount());
        assertEquals("oms_calendar_2026-12-20_to_2026-12-31.ics", res.filename());
        assertTrue(res.content().contains("UID:m2@oms-enterprise"));
        assertFalse(res.content().contains("UID:m1@oms-enterprise"));
        assertFalse(res.content().contains("UID:m3@oms-enterprise"));
    }

    @Test
    void exportIcs_emptyMeetings_throwsBadRequest() {
        when(meetingRepository.findAllByOrderByMeetingDateAsc(any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of()));
        assertThrows(BadRequestException.class, () -> service().exportIcs(null, null, null, false, "admin"));
    }

    @Test
    void exportSelectedIcs_validatesIdsAndExportsOnlySelected() {
        assertThrows(BadRequestException.class, () -> service().exportSelectedIcs(List.of(), "admin"));

        when(meetingRepository.findAllById(List.of("missing"))).thenReturn(List.of());
        assertThrows(ResourceNotFoundException.class, () -> service().exportSelectedIcs(List.of("missing"), "admin"));

        OfficeMeeting m1 = sampleMeeting("m1", "Sprint Sync", LocalDate.of(2026, 12, 25), "09:30", "10:00", "Zoom", "Scheduled", "lead", "");
        OfficeMeeting m2 = sampleMeeting("m2", "Cancelled Call", LocalDate.of(2026, 12, 26), "11:00", "12:00", "Teams", "Cancelled", "pm", "");
        when(meetingRepository.findAllById(List.of("m1", "m2"))).thenReturn(List.of(m1, m2));

        CalendarExportService.IcsExportResult res = service().exportSelectedIcs(List.of("m1", "m2"), "admin");
        assertEquals(2, res.eventCount());
        assertTrue(res.content().contains("UID:m1@oms-enterprise"));
        assertTrue(res.content().contains("UID:m2@oms-enterprise"));
        assertTrue(res.content().contains("STATUS:CANCELLED\r\n"));
        verify(auditService).record(eq("admin"), eq("ADMIN"), isNull(), eq("CALENDAR_EXPORT"), eq("EXPORT_ICS"),
                eq("CALENDAR_ICS"), eq(res.filename()), eq("INFO"), anyString(), isNull(), eq("2"));
    }

    @Test
    void getCalendarSummary_returnsCountsAndAuditExportStats() {
        LocalDate past = LocalDate.now().minusDays(5);
        LocalDate future = LocalDate.now().plusDays(3);
        when(meetingRepository.findAllByOrderByMeetingDateAsc(any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(
                        sampleMeeting("p1", "Past", past, "09:00", "10:00", "R1", "Completed", "a", ""),
                        sampleMeeting("f1", "Future Active", future, "10:00", "11:00", "R2", "Scheduled", "b", ""),
                        sampleMeeting("f2", "Future Cancelled", future, "12:00", "13:00", "R3", "Cancelled", "c", "")
                )));
        when(jdbc.queryForMap(contains("FROM audit_logs"), eq("CALENDAR_EXPORT"), eq("EXPORT_ICS")))
                .thenReturn(Map.of("cnt", 4L, "last_at", "2026-12-25T07:00:00Z"));

        Map<String, Object> summary = service().getCalendarSummary(null);
        assertEquals(3, summary.get("totalEvents"));
        assertEquals(1L, summary.get("upcomingEvents"));
        assertEquals(4L, summary.get("exportedFilesCount"));
        assertEquals("2026-12-25T07:00:00Z", summary.get("lastExportAt"));
    }
}
