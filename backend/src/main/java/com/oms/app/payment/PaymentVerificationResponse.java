package com.oms.app.payment;

/**
 * Provider-independent payment verification outcome.
 */
public record PaymentVerificationResponse(
        String provider,
        boolean verified,
        String orderId,
        String paymentId,
        String status,
        String message
) {}
