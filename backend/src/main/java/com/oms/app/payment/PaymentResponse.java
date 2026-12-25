package com.oms.app.payment;

import java.math.BigDecimal;

/**
 * Provider-independent payment order creation response.
 * Contains ONLY safe public checkout attributes; never exposes secret keys.
 */
public record PaymentResponse(
        String provider,
        String orderId,
        BigDecimal amount,
        long amountInSubunits,
        String currency,
        String status,
        String receipt,
        String publicKey,
        boolean testMode,
        String message
) {}
