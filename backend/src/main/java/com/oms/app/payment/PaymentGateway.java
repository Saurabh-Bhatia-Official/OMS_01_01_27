package com.oms.app.payment;

/**
 * Provider-independent payment gateway contract.
 *
 * <p>Subscription business logic depends strictly on this interface so payment providers
 * (Razorpay, Stripe, etc.) can be swapped via configuration and dependency injection
 * without modifying subscription controllers or services.
 */
public interface PaymentGateway {

    /** Canonical provider identifier (e.g., RAZORPAY, STRIPE). */
    String providerName();

    /** Whether required provider API credentials are present in the environment. */
    boolean isConfigured();

    /** Whether the gateway is operating in sandbox / test mode. */
    boolean isTestMode();

    /**
     * Public client-side key safe to expose to the frontend checkout (e.g., Razorpay Key ID).
     * Never returns any secret key.
     */
    String getPublicKey();

    /** Creates a payment order on the configured gateway. */
    PaymentResponse createOrder(PaymentRequest request);

    /** Verifies a payment signature / completion server-side. */
    PaymentVerificationResponse verifyPayment(PaymentVerificationRequest request);

    /** Verifies an incoming webhook event signature server-side. */
    boolean verifyWebhookSignature(String rawPayload, String signatureHeader);
}
