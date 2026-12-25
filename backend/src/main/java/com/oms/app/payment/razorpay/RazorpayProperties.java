package com.oms.app.payment.razorpay;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/**
 * Razorpay-specific configuration bound strictly from environment variables.
 * Never hardcodes credentials and never exposes keySecret to callers or logs.
 */
@Component
@ConfigurationProperties(prefix = "app.payment.razorpay")
public class RazorpayProperties {

    private String keyId = "";
    private String keySecret = "";
    private String webhookSecret = "";
    private boolean testMode = true;
    private String baseUrl = "https://api.razorpay.com";

    public String getKeyId() {
        return keyId;
    }

    public void setKeyId(String keyId) {
        this.keyId = keyId == null ? "" : keyId.trim();
    }

    public String getKeySecret() {
        return keySecret;
    }

    public void setKeySecret(String keySecret) {
        this.keySecret = keySecret == null ? "" : keySecret.trim();
    }

    public String getWebhookSecret() {
        return webhookSecret;
    }

    public void setWebhookSecret(String webhookSecret) {
        this.webhookSecret = webhookSecret == null ? "" : webhookSecret.trim();
    }

    public boolean isTestMode() {
        return testMode;
    }

    public void setTestMode(boolean testMode) {
        this.testMode = testMode;
    }

    public String getBaseUrl() {
        return baseUrl;
    }

    public void setBaseUrl(String baseUrl) {
        this.baseUrl = (baseUrl == null || baseUrl.isBlank()) ? "https://api.razorpay.com" : baseUrl.trim();
    }

    public boolean isConfigured() {
        return !keyId.isBlank() && !keySecret.isBlank();
    }

    public boolean isLiveKeyDetected() {
        return keyId.startsWith("rzp_live_");
    }

    @Override
    public String toString() {
        return "RazorpayProperties{configured=" + isConfigured() + ", testMode=" + testMode + ", baseUrl='" + baseUrl + "'}";
    }
}
