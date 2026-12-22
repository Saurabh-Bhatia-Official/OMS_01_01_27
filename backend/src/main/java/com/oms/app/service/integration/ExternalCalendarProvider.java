package com.oms.app.service.integration;

import java.time.LocalDate;
import java.util.Map;

/**
 * Integration contract for external calendar providers (Google Calendar, Microsoft Outlook/Graph).
 * Live sync requires OAuth2 client credentials and user consent tokens.
 */
public interface ExternalCalendarProvider {
    String providerName();

    boolean isConfigured();

    Map<String, Object> syncMeeting(String calendarId, String title, LocalDate date, String startTime, String endTime, String description);
}
