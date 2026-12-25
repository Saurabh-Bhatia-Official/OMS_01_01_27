package com.oms.app.payment;

import java.math.BigDecimal;

/**
 * Provider-independent payment verification request sent after client checkout completion.
 */
public record PaymentVerificationRequest(
        String orderId,
        String paymentId,
        String signature,
        BigDecimal expectedAmount,
        String currency
) {}
