package com.oms.app.payment;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;

/**
 * Payment gateway configuration holder.
 * Selecting a different payment provider requires only configuring
 * {@code app.payment.provider} (env: {@code PAYMENT_GATEWAY_PROVIDER})
 * and supplying a matching {@link PaymentGateway} bean.
 */
@Configuration
public class PaymentGatewayConfig {

    @Value("${app.payment.provider:razorpay}")
    private String activeProvider;

    public String getActiveProvider() {
        return activeProvider;
    }
}
