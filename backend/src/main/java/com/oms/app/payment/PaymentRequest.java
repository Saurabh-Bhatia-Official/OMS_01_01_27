package com.oms.app.payment;

import java.math.BigDecimal;
import java.util.Map;

/**
 * Provider-independent payment order creation request.
 */
public record PaymentRequest(
        BigDecimal amount,
        String currency,
        String receipt,
        String description,
        String customerName,
        String customerEmail,
        String idempotencyKey,
        Map<String, String> notes
) {}
