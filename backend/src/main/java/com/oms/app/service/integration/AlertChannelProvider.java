package com.oms.app.service.integration;

/**
 * Integration contract for outbound alert channels (EMAIL/SMTP, SMS/Twilio, PUSH/FCM).
 * Live dispatch requires provider credentials configured via environment variables.
 */
public interface AlertChannelProvider {
    record DispatchResult(boolean sent, String status, String errorMessage) {}

    String channel();

    boolean isConfigured();

    DispatchResult send(String recipient, String subject, String body);
}
