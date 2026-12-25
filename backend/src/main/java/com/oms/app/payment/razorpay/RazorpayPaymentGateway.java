package com.oms.app.payment.razorpay;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.payment.PaymentGateway;
import com.oms.app.payment.PaymentGatewayException;
import com.oms.app.payment.PaymentRequest;
import com.oms.app.payment.PaymentResponse;
import com.oms.app.payment.PaymentVerificationRequest;
import com.oms.app.payment.PaymentVerificationResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Isolated Razorpay implementation of {@link PaymentGateway}.
 *
 * <p>All Razorpay-specific HTTP calls, payload formatting, Test Mode guards, and
 * HMAC-SHA256 signature verification live strictly inside this package.
 * Subscription services never import or reference this class directly.
 */
@Component
@ConditionalOnProperty(name = "app.payment.provider", havingValue = "razorpay", matchIfMissing = true)
public class RazorpayPaymentGateway implements PaymentGateway {

    private static final Logger log = LoggerFactory.getLogger(RazorpayPaymentGateway.class);
    private static final String PROVIDER = "RAZORPAY";
    private static final String HMAC_SHA256 = "HmacSHA256";

    private final RazorpayProperties properties;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;

    @Autowired
    public RazorpayPaymentGateway(RazorpayProperties properties, ObjectMapper objectMapper) {
        this(properties, objectMapper, HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(15))
                .build());
    }

    public RazorpayPaymentGateway(RazorpayProperties properties, ObjectMapper objectMapper, HttpClient httpClient) {
        this.properties = properties;
        this.objectMapper = objectMapper;
        this.httpClient = httpClient;
    }

    @Override
    public String providerName() {
        return PROVIDER;
    }

    @Override
    public boolean isConfigured() {
        return properties.isConfigured() && (!properties.isTestMode() || !properties.isLiveKeyDetected());
    }

    @Override
    public boolean isTestMode() {
        return properties.isTestMode();
    }

    @Override
    public String getPublicKey() {
        if (!isConfigured()) {
            return "";
        }
        return properties.getKeyId();
    }

    @Override
    public PaymentResponse createOrder(PaymentRequest request) {
        ensureTestModeSafe();
        if (request == null || request.amount() == null || request.amount().compareTo(BigDecimal.ZERO) <= 0) {
            throw new PaymentGatewayException(HttpStatus.BAD_REQUEST, PROVIDER, "INVALID_AMOUNT",
                    "Payment amount must be greater than zero.");
        }

        String currency = (request.currency() == null || request.currency().isBlank())
                ? "INR" : request.currency().trim().toUpperCase();
        long amountSubunits = toSubunits(request.amount());
        String receipt = sanitizeReceipt(request.receipt());

        try {
            Map<String, Object> payload = new LinkedHashMap<>();
            payload.put("amount", amountSubunits);
            payload.put("currency", currency);
            payload.put("receipt", receipt);
            if (request.notes() != null && !request.notes().isEmpty()) {
                payload.put("notes", request.notes());
            }

            String jsonBody = objectMapper.writeValueAsString(payload);
            String basicAuth = Base64.getEncoder().encodeToString(
                    (properties.getKeyId() + ":" + properties.getKeySecret()).getBytes(StandardCharsets.UTF_8));

            String endpoint = properties.getBaseUrl().replaceAll("/+$", "") + "/v1/orders";
            HttpRequest.Builder reqBuilder = HttpRequest.newBuilder()
                    .uri(URI.create(endpoint))
                    .timeout(Duration.ofSeconds(20))
                    .header("Authorization", "Basic " + basicAuth)
                    .header("Content-Type", "application/json")
                    .header("Accept", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(jsonBody, StandardCharsets.UTF_8));

            HttpResponse<String> httpResp = httpClient.send(reqBuilder.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            int statusCode = httpResp.statusCode();
            JsonNode root = httpResp.body() != null && !httpResp.body().isBlank()
                    ? objectMapper.readTree(httpResp.body())
                    : null;

            if (statusCode < 200 || statusCode >= 300 || root == null || !root.hasNonNull("id")) {
                String errMsg = extractErrorMessage(root, statusCode);
                log.warn("Razorpay order creation failed with HTTP {}", statusCode);
                throw new PaymentGatewayException(HttpStatus.BAD_GATEWAY, PROVIDER, "ORDER_CREATE_FAILED",
                        "Payment gateway rejected order creation: " + errMsg);
            }

            String orderId = root.get("id").asText();
            String status = root.hasNonNull("status") ? root.get("status").asText().toUpperCase() : "CREATED";
            log.info("Created Razorpay test order {} for amount {} {}", orderId, request.amount(), currency);

            return new PaymentResponse(
                    PROVIDER,
                    orderId,
                    request.amount().setScale(2, RoundingMode.HALF_UP),
                    amountSubunits,
                    currency,
                    status,
                    receipt,
                    properties.getKeyId(),
                    properties.isTestMode(),
                    "Payment order created successfully"
            );
        } catch (PaymentGatewayException ex) {
            throw ex;
        } catch (Exception ex) {
            log.error("Razorpay order creation error: {}", ex.getClass().getSimpleName());
            throw new PaymentGatewayException(HttpStatus.BAD_GATEWAY, PROVIDER, "GATEWAY_COMM_ERROR",
                    "Unable to communicate with payment gateway while creating order.");
        }
    }

    @Override
    public PaymentVerificationResponse verifyPayment(PaymentVerificationRequest request) {
        ensureTestModeSafe();
        if (request == null
                || isBlank(request.orderId())
                || isBlank(request.paymentId())
                || isBlank(request.signature())) {
            throw new PaymentGatewayException(HttpStatus.BAD_REQUEST, PROVIDER, "INVALID_VERIFICATION_PAYLOAD",
                    "Order ID, payment ID, and payment signature are required for verification.");
        }

        String signedPayload = request.orderId().trim() + "|" + request.paymentId().trim();
        String expectedSignature = hmacSha256Hex(signedPayload, properties.getKeySecret());
        boolean matched = constantTimeEquals(expectedSignature, request.signature().trim());

        if (!matched) {
            log.warn("Razorpay signature verification FAILED for order {}", request.orderId());
            return new PaymentVerificationResponse(
                    PROVIDER,
                    false,
                    request.orderId().trim(),
                    request.paymentId().trim(),
                    "FAILED",
                    "Payment signature verification failed."
            );
        }

        log.info("Razorpay signature verified for order {} / payment {}", request.orderId(), request.paymentId());
        return new PaymentVerificationResponse(
                PROVIDER,
                true,
                request.orderId().trim(),
                request.paymentId().trim(),
                "VERIFIED",
                "Payment signature verified successfully."
        );
    }

    @Override
    public boolean verifyWebhookSignature(String rawPayload, String signatureHeader) {
        if (isBlank(properties.getWebhookSecret())) {
            log.warn("Razorpay webhook secret is not configured; rejecting webhook.");
            return false;
        }
        if (rawPayload == null || isBlank(signatureHeader)) {
            return false;
        }
        String expected = hmacSha256Hex(rawPayload, properties.getWebhookSecret());
        return constantTimeEquals(expected, signatureHeader.trim());
    }

    /** Utility used strictly inside Razorpay tests/verifiers for HMAC-SHA256 hex digest. */
    public static String hmacSha256Hex(String data, String secret) {
        try {
            Mac mac = Mac.getInstance(HMAC_SHA256);
            SecretKeySpec keySpec = new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), HMAC_SHA256);
            mac.init(keySpec);
            byte[] digest = mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder(digest.length * 2);
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (Exception ex) {
            throw new IllegalStateException("Failed to compute HMAC-SHA256 signature", ex);
        }
    }

    private void ensureTestModeSafe() {
        if (!properties.isConfigured()) {
            throw new PaymentGatewayException(HttpStatus.SERVICE_UNAVAILABLE, PROVIDER, "NOT_CONFIGURED",
                    "Payment gateway credentials are not configured. Set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET environment variables.");
        }
        if (properties.isTestMode() && properties.isLiveKeyDetected()) {
            throw new PaymentGatewayException(HttpStatus.FORBIDDEN, PROVIDER, "LIVE_KEY_BLOCKED",
                    "Live mode keys are blocked while Test Mode is enforced.");
        }
    }

    private long toSubunits(BigDecimal amount) {
        return amount.setScale(2, RoundingMode.HALF_UP)
                .movePointRight(2)
                .longValueExact();
    }

    private String sanitizeReceipt(String receipt) {
        if (isBlank(receipt)) {
            return "oms_rcpt_" + System.currentTimeMillis();
        }
        String cleaned = receipt.trim().replaceAll("[^a-zA-Z0-9_-]", "_");
        return cleaned.length() > 40 ? cleaned.substring(0, 40) : cleaned;
    }

    private String extractErrorMessage(JsonNode root, int statusCode) {
        if (root != null && root.has("error") && root.get("error").hasNonNull("description")) {
            return root.get("error").get("description").asText();
        }
        return "HTTP " + statusCode;
    }

    private boolean constantTimeEquals(String a, String b) {
        if (a == null || b == null) return false;
        return MessageDigest.isEqual(
                a.toLowerCase().getBytes(StandardCharsets.UTF_8),
                b.toLowerCase().getBytes(StandardCharsets.UTF_8)
        );
    }

    private boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
