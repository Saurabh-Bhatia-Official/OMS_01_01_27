package com.oms.app.service.integration;

import java.math.BigDecimal;
import java.util.Map;

/**
 * Integration contract for payment gateways (Stripe, Razorpay).
 * Live billing charges require gateway API keys configured via environment variables.
 */
public interface PaymentGatewayProvider {
    String providerName();

    boolean isConfigured();

    Map<String, Object> createPaymentIntent(String invoiceNumber, BigDecimal amount, String currency, String customerRef);
}
