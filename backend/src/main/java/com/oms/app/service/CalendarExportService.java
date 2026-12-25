package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.OfficeMeeting;
import com.oms.app.repository.OfficeMeetingRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * File-based calendar preview and RFC 5545 (.ics) export service.
 * Reuses existing {@link OfficeMeeting} records from PostgreSQL and tracks export
 * metadata via existing {@code audit_logs} without creating duplicate tables.
 */
@Service
public class CalendarExportService {

    private static final DateTimeFormatter DATE_BASIC = DateTimeFormatter.ofPattern("yyyyMMdd");
    private static final DateTimeFormatter DATETIME_UTC = DateTimeFormatter.ofPattern("yyyyMMdd'T'HHmmss'Z'");
    private static final Pattern TIME_PATTERN = Pattern.compile("(\\d{1,2}):(\\d{2})\\s*([AaPp][Mm])?");
    private static final String AUDIT_MODULE = "CALENDAR_EXPORT";
    private static final String AUDIT_ACTION = "EXPORT_ICS";
    private static final int MAX_OCTETS_PER_LINE = 75;

    private final OfficeMeetingRepository meetingRepository;
    private final AuditService auditService;
    private final JdbcTemplate jdbc;

    public CalendarExportService(
            OfficeMeetingRepository meetingRepository,
            AuditService auditService,
            JdbcTemplate jdbc) {
        this.meetingRepository = meetingRepository;
        this.auditService = auditService;
        this.jdbc = jdbc;
    }

    public record CalendarEventDto(
            String id,
            String officeId,
            String title,
            String description,
            LocalDate startDate,
            String startTime,
            LocalDate endDate,
            String endTime,
            String location,
            String organizer,
            String status,
            String meetingType,
            String videoLink,
            String timeSlot,
            int participantCount,
            int reminderMinutes
    ) {}

    public record IcsExportResult(String filename, String content, int eventCount) {}

    // ==================== EVENT QUERIES ====================

    @Transactional(readOnly = true)
    public List<CalendarEventDto> listEvents(String officeId, LocalDate startDate, LocalDate endDate) {
        validateDateRange(startDate, endDate);
        List<OfficeMeeting> meetings = fetchMeetings(officeId);
        return meetings.stream()
                .filter(m -> startDate == null || !m.getMeetingDate().isBefore(startDate))
                .filter(m -> endDate == null || !m.getMeetingDate().isAfter(endDate))
                .sorted(Comparator.comparing(OfficeMeeting::getMeetingDate)
                        .thenComparing(m -> m.getStartTime() != null ? m.getStartTime() : "99:99"))
                .map(this::toDto)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<CalendarEventDto> listUpcomingEvents(String officeId) {
        LocalDate today = LocalDate.now();
        return fetchMeetings(officeId).stream()
                .filter(m -> !m.getMeetingDate().isBefore(today))
                .filter(m -> !"Cancelled".equalsIgnoreCase(m.getStatus()))
                .sorted(Comparator.comparing(OfficeMeeting::getMeetingDate)
                        .thenComparing(m -> m.getStartTime() != null ? m.getStartTime() : "99:99"))
                .map(this::toDto)
                .toList();
    }

    @Transactional(readOnly = true)
    public CalendarEventDto getEventById(String id) {
        OfficeMeeting m = meetingRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Calendar event not found: " + id));
        return toDto(m);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getCalendarSummary(String officeId) {
        List<OfficeMeeting> all = fetchMeetings(officeId);
        LocalDate today = LocalDate.now();
        long upcoming = all.stream()
                .filter(m -> !m.getMeetingDate().isBefore(today))
                .filter(m -> !"Cancelled".equalsIgnoreCase(m.getStatus()))
                .count();

        long exportedCount = 0L;
        String lastExportAt = null;
        try {
            Map<String, Object> auditStats = jdbc.queryForMap("""
                    SELECT COUNT(*) AS cnt, MAX(created_at) AS last_at
                    FROM audit_logs
                    WHERE module_name = ? AND action = ?
                    """, AUDIT_MODULE, AUDIT_ACTION);
            if (auditStats.get("cnt") instanceof Number n) {
                exportedCount = n.longValue();
            }
            if (auditStats.get("last_at") != null) {
                lastExportAt = String.valueOf(auditStats.get("last_at"));
            }
        } catch (Exception ignored) {
            // Keep summary resilient if audit query is unavailable
        }

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("totalEvents", all.size());
        summary.put("upcomingEvents", upcoming);
        summary.put("exportedFilesCount", exportedCount);
        summary.put("lastExportAt", lastExportAt);
        summary.put("timezone", ZoneId.systemDefault().getId());
        return summary;
    }

    // ==================== ICS EXPORT ====================

    @Transactional
    public IcsExportResult exportIcs(
            String officeId, LocalDate startDate, LocalDate endDate, boolean upcomingOnly, String actor) {
        validateDateRange(startDate, endDate);
        List<OfficeMeeting> meetings = fetchMeetings(officeId).stream()
                .filter(m -> !upcomingOnly || (!m.getMeetingDate().isBefore(LocalDate.now())
                        && !"Cancelled".equalsIgnoreCase(m.getStatus())))
                .filter(m -> startDate == null || !m.getMeetingDate().isBefore(startDate))
                .filter(m -> endDate == null || !m.getMeetingDate().isAfter(endDate))
                .sorted(Comparator.comparing(OfficeMeeting::getMeetingDate)
                        .thenComparing(m -> m.getStartTime() != null ? m.getStartTime() : "99:99"))
                .toList();

        if (meetings.isEmpty()) {
            throw new BadRequestException("No calendar events found for the selected criteria.");
        }

        String filename = buildFilename(startDate, endDate, upcomingOnly, false);
        String content = buildRfc5545Calendar(meetings, ZoneId.systemDefault());
        recordExportAudit(actor, officeId, filename, meetings.size());
        return new IcsExportResult(filename, content, meetings.size());
    }

    @Transactional
    public IcsExportResult exportSelectedIcs(List<String> eventIds, String actor) {
        if (eventIds == null || eventIds.isEmpty()) {
            throw new BadRequestException("Select at least one calendar event to export.");
        }
        List<String> cleanIds = eventIds.stream()
                .filter(Objects::nonNull)
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .distinct()
                .toList();
        if (cleanIds.isEmpty()) {
            throw new BadRequestException("No valid calendar event IDs were provided.");
        }

        List<OfficeMeeting> found = meetingRepository.findAllById(cleanIds).stream()
                .sorted(Comparator.comparing(OfficeMeeting::getMeetingDate)
                        .thenComparing(m -> m.getStartTime() != null ? m.getStartTime() : "99:99"))
                .toList();
        if (found.isEmpty()) {
            throw new ResourceNotFoundException("No matching calendar events found for the provided IDs.");
        }

        String filename = buildFilename(null, null, false, true);
        String content = buildRfc5545Calendar(found, ZoneId.systemDefault());
        recordExportAudit(actor, null, filename, found.size());
        return new IcsExportResult(filename, content, found.size());
    }

    // ==================== RFC 5545 FORMATTER ====================

    /**
     * Generates a standards-compliant RFC 5545 iCalendar payload compatible with Google Calendar.
     */
    public static String buildRfc5545Calendar(List<OfficeMeeting> meetings, ZoneId zoneId) {
        ZoneId effectiveZone = zoneId != null ? zoneId : ZoneOffset.UTC;
        String dtStamp = ZonedDateTime.now(ZoneOffset.UTC).format(DATETIME_UTC);

        StringBuilder sb = new StringBuilder();
        appendFolded(sb, "BEGIN:VCALENDAR");
        appendFolded(sb, "VERSION:2.0");
        appendFolded(sb, "PRODID:-//OMS Enterprise//Calendar Export//EN");
        appendFolded(sb, "CALSCALE:GREGORIAN");
        appendFolded(sb, "METHOD:PUBLISH");
        appendFolded(sb, "X-WR-CALNAME:OMS Calendar");
        appendFolded(sb, "X-WR-TIMEZONE:" + effectiveZone.getId());

        for (OfficeMeeting m : meetings) {
            appendFolded(sb, "BEGIN:VEVENT");
            appendFolded(sb, "UID:" + sanitizeUid(m.getId()) + "@oms-enterprise");
            appendFolded(sb, "DTSTAMP:" + dtStamp);

            LocalTime[] times = resolveTimes(m.getStartTime(), m.getEndTime(), m.getTimeSlot());
            if (times != null) {
                ZonedDateTime startUtc = ZonedDateTime.of(m.getMeetingDate(), times[0], effectiveZone)
                        .withZoneSameInstant(ZoneOffset.UTC);
                ZonedDateTime endUtc = ZonedDateTime.of(m.getMeetingDate(), times[1], effectiveZone)
                        .withZoneSameInstant(ZoneOffset.UTC);
                if (!endUtc.isAfter(startUtc)) {
                    endUtc = startUtc.plusHours(1);
                }
                appendFolded(sb, "DTSTART:" + startUtc.format(DATETIME_UTC));
                appendFolded(sb, "DTEND:" + endUtc.format(DATETIME_UTC));
            } else {
                appendFolded(sb, "DTSTART;VALUE=DATE:" + m.getMeetingDate().format(DATE_BASIC));
                appendFolded(sb, "DTEND;VALUE=DATE:" + m.getMeetingDate().plusDays(1).format(DATE_BASIC));
            }

            appendFolded(sb, "SUMMARY:" + escapeText(nonNull(m.getTitle(), "OMS Meeting")));
            appendFolded(sb, "DESCRIPTION:" + escapeText(buildDescription(m)));
            appendFolded(sb, "LOCATION:" + escapeText(nonNull(m.getLocationOrDetail(), "")));
            appendFolded(sb, "STATUS:" + mapStatus(m.getStatus()));

            String organizer = m.getOrganizerUsername();
            if (organizer != null && !organizer.isBlank()) {
                String cleanOrg = organizer.trim();
                if (cleanOrg.contains("@")) {
                    appendFolded(sb, "ORGANIZER:mailto:" + cleanOrg);
                } else {
                    String safeLocal = cleanOrg.toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9._-]", ".");
                    appendFolded(sb, "ORGANIZER;CN=" + escapeParam(cleanOrg) + ":mailto:" + safeLocal + "@oms.local");
                }
            }

            appendFolded(sb, "END:VEVENT");
        }

        appendFolded(sb, "END:VCALENDAR");
        return sb.toString();
    }

    /** Escapes commas, semicolons, backslashes, and newlines per RFC 5545 Section 3.3.11. */
    public static String escapeText(String raw) {
        if (raw == null || raw.isEmpty()) return "";
        return raw
                .replace("\\", "\\\\")
                .replace("\r\n", "\n")
                .replace("\r", "\n")
                .replace("\n", "\\n")
                .replace(";", "\\;")
                .replace(",", "\\,");
    }

    /** Folds a single content line to max 75 UTF-8 octets per RFC 5545 Section 3.1. */
    public static void appendFolded(StringBuilder sb, String line) {
        byte[] allBytes = line.getBytes(StandardCharsets.UTF_8);
        if (allBytes.length <= MAX_OCTETS_PER_LINE) {
            sb.append(line).append("\r\n");
            return;
        }

        int charIndex = 0;
        boolean firstLine = true;
        while (charIndex < line.length()) {
            int maxBytes = firstLine ? MAX_OCTETS_PER_LINE : (MAX_OCTETS_PER_LINE - 1);
            int currentBytes = 0;
            int endChar = charIndex;
            while (endChar < line.length()) {
                int codePoint = line.codePointAt(endChar);
                int charCount = Character.charCount(codePoint);
                int cpBytes = new String(Character.toChars(codePoint)).getBytes(StandardCharsets.UTF_8).length;
                if (currentBytes + cpBytes > maxBytes) {
                    break;
                }
                currentBytes += cpBytes;
                endChar += charCount;
            }
            if (!firstLine) {
                sb.append(' ');
            }
            sb.append(line, charIndex, endChar).append("\r\n");
            charIndex = endChar;
            firstLine = false;
        }
    }

    // ==================== HELPERS ====================

    private List<OfficeMeeting> fetchMeetings(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return meetingRepository.findByOfficeIdOrderByMeetingDateAsc(officeId.trim(), PageRequest.of(0, 1000)).getContent();
        }
        return meetingRepository.findAllByOrderByMeetingDateAsc(PageRequest.of(0, 1000)).getContent();
    }

    private void validateDateRange(LocalDate startDate, LocalDate endDate) {
        if (startDate != null && endDate != null && endDate.isBefore(startDate)) {
            throw new BadRequestException("End date cannot be earlier than start date.");
        }
    }

    private void recordExportAudit(String actor, String officeId, String filename, int count) {
        try {
            auditService.record(actor, "ADMIN", officeId, AUDIT_MODULE, AUDIT_ACTION,
                    "CALENDAR_ICS", filename, "INFO",
                    "Exported " + count + " calendar event(s) to " + filename, null, String.valueOf(count));
        } catch (Exception ignored) {
            // Do not fail download if audit logging encounters a transient issue
        }
    }

    private String buildFilename(LocalDate startDate, LocalDate endDate, boolean upcomingOnly, boolean selected) {
        String today = LocalDate.now().toString();
        if (selected) return "oms_calendar_selected_" + today + ".ics";
        if (startDate != null && endDate != null) return "oms_calendar_" + startDate + "_to_" + endDate + ".ics";
        if (upcomingOnly) return "oms_calendar_upcoming_" + today + ".ics";
        return "oms_calendar_" + today + ".ics";
    }

    private CalendarEventDto toDto(OfficeMeeting m) {
        LocalTime[] parsed = resolveTimes(m.getStartTime(), m.getEndTime(), m.getTimeSlot());
        String sTime = parsed != null ? parsed[0].toString() : nonNull(m.getStartTime(), "");
        String eTime = parsed != null ? parsed[1].toString() : nonNull(m.getEndTime(), "");
        String officeId = null;
        try {
            if (m.getOffice() != null) {
                officeId = m.getOffice().getId();
            }
        } catch (Exception ignored) {
            // Avoid LazyInitializationException if proxy not loaded
        }
        return new CalendarEventDto(
                m.getId(),
                officeId,
                nonNull(m.getTitle(), "OMS Meeting"),
                buildDescription(m),
                m.getMeetingDate(),
                sTime,
                m.getMeetingDate(),
                eTime,
                nonNull(m.getLocationOrDetail(), ""),
                nonNull(m.getOrganizerUsername(), ""),
                nonNull(m.getStatus(), "Scheduled"),
                nonNull(m.getMeetingType(), "In-Person"),
                nonNull(m.getVideoLink(), ""),
                nonNull(m.getTimeSlot(), ""),
                m.getParticipantCount(),
                m.getReminderMinutes()
        );
    }

    private static String buildDescription(OfficeMeeting m) {
        List<String> parts = new ArrayList<>();
        if (m.getMeetingType() != null && !m.getMeetingType().isBlank()) {
            parts.add("Type: " + m.getMeetingType().trim());
        }
        if (m.getTimeSlot() != null && !m.getTimeSlot().isBlank()) {
            parts.add("Time Slot: " + m.getTimeSlot().trim());
        }
        if (m.getParticipants() != null && !m.getParticipants().isBlank()) {
            parts.add("Participants: " + m.getParticipants().trim());
        } else if (m.getParticipantCount() > 0) {
            parts.add("Participants: " + m.getParticipantCount());
        }
        if (m.getVideoLink() != null && !m.getVideoLink().isBlank()) {
            parts.add("Meeting Link: " + m.getVideoLink().trim());
        }
        return String.join("\n", parts);
    }

    private static LocalTime[] resolveTimes(String startTime, String endTime, String timeSlot) {
        LocalTime start = parseSingleTime(startTime);
        LocalTime end = parseSingleTime(endTime);
        if (start == null && timeSlot != null && !timeSlot.isBlank()) {
            Matcher matcher = TIME_PATTERN.matcher(timeSlot);
            if (matcher.find()) {
                start = toLocalTime(matcher.group(1), matcher.group(2), matcher.group(3));
                if (matcher.find() && end == null) {
                    end = toLocalTime(matcher.group(1), matcher.group(2), matcher.group(3));
                }
            }
        }
        if (start == null) {
            return null;
        }
        if (end == null || !end.isAfter(start)) {
            end = start.plusHours(1);
        }
        return new LocalTime[]{start, end};
    }

    private static LocalTime parseSingleTime(String raw) {
        if (raw == null || raw.isBlank()) return null;
        String trimmed = raw.trim();
        try {
            return LocalTime.parse(trimmed);
        } catch (DateTimeParseException ignored) {
            Matcher m = TIME_PATTERN.matcher(trimmed);
            if (m.find()) {
                return toLocalTime(m.group(1), m.group(2), m.group(3));
            }
            return null;
        }
    }

    private static LocalTime toLocalTime(String hourStr, String minStr, String amPm) {
        try {
            int hour = Integer.parseInt(hourStr);
            int minute = Integer.parseInt(minStr);
            if (amPm != null) {
                String p = amPm.toUpperCase(Locale.ROOT);
                if ("PM".equals(p) && hour < 12) hour += 12;
                if ("AM".equals(p) && hour == 12) hour = 0;
            }
            if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
            return LocalTime.of(hour, minute);
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private static String mapStatus(String status) {
        if (status == null) return "CONFIRMED";
        String upper = status.trim().toUpperCase(Locale.ROOT);
        if (upper.contains("CANCEL")) return "CANCELLED";
        if (upper.contains("TENTATIVE") || upper.contains("PENDING")) return "TENTATIVE";
        return "CONFIRMED";
    }

    private static String escapeParam(String raw) {
        return raw.replace("\"", "'").replace(";", " ").replace(":", " ").replace(",", " ");
    }

    private static String sanitizeUid(String id) {
        if (id == null || id.isBlank()) return UUID.randomUUID().toString();
        return id.replaceAll("[^a-zA-Z0-9._-]", "-");
    }

    private static String nonNull(String val, String fallback) {
        return val == null ? fallback : val;
    }
}
