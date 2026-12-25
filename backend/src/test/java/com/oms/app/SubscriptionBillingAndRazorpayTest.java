package com.oms.app;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.payment.PaymentGateway;
import com.oms.app.payment.PaymentGatewayException;
import com.oms.app.payment.PaymentVerificationRequest;
import com.oms.app.payment.PaymentVerificationResponse;
import com.oms.app.payment.razorpay.RazorpayPaymentGateway;
import com.oms.app.payment.razorpay.RazorpayProperties;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import com.oms.app.service.AuditService;
import com.oms.app.service.CloudinaryService;
import com.oms.app.service.InvoicePdfService;
import com.oms.app.service.SubscriptionBillingService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockMultipartFile;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class SubscriptionBillingAndRazorpayTest {

    @Mock private JdbcTemplate jdbc;
    @Mock private UserRepository userRepository;
    @Mock private OfficeRepository officeRepository;
    @Mock private AuditService auditService;
    @Mock private PaymentGateway paymentGateway;
    @Mock private CloudinaryService cloudinaryService;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private final InvoicePdfService invoicePdfService = new InvoicePdfService();

    private SubscriptionBillingService billingService() {
        return new SubscriptionBillingService(
                jdbc, userRepository, officeRepository, auditService,
                paymentGateway, cloudinaryService, invoicePdfService, objectMapper);
    }

    // ==================== RAZORPAY GATEWAY ISOLATION & SECURITY ====================

    @Test
    void razorpay_blocksLiveKeyInTestMode() {
        RazorpayProperties props = new RazorpayProperties();
        props.setKeyId("rzp_live_shouldBeBlocked");
        props.setKeySecret("dummy_secret_value");
        props.setTestMode(true);

        RazorpayPaymentGateway gw = new RazorpayPaymentGateway(props, objectMapper);
        assertFalse(gw.isConfigured());
        assertEquals("", gw.getPublicKey());
        assertThrows(PaymentGatewayException.class, () -> gw.verifyPayment(
                new PaymentVerificationRequest("order_123", "pay_123", "sig", BigDecimal.TEN, "INR")));
        assertFalse(props.toString().contains("dummy_secret_value"));
    }

    @Test
    void razorpay_verifiesValidSignatureAndRejectsTampered() {
        RazorpayProperties props = new RazorpayProperties();
        props.setKeyId("rzp_test_sampleKey");
        props.setKeySecret("sample_secret_for_unit_test");
        props.setTestMode(true);

        RazorpayPaymentGateway gw = new RazorpayPaymentGateway(props, objectMapper);
        assertTrue(gw.isConfigured());
        assertEquals("rzp_test_sampleKey", gw.getPublicKey());

        String validSig = RazorpayPaymentGateway.hmacSha256Hex("order_abc|pay_xyz", "sample_secret_for_unit_test");
        PaymentVerificationResponse ok = gw.verifyPayment(
                new PaymentVerificationRequest("order_abc", "pay_xyz", validSig, new BigDecimal("2499.00"), "INR"));
        assertTrue(ok.verified());
        assertEquals("VERIFIED", ok.status());

        PaymentVerificationResponse bad = gw.verifyPayment(
                new PaymentVerificationRequest("order_abc", "pay_xyz", "deadbeef", new BigDecimal("2499.00"), "INR"));
        assertFalse(bad.verified());
        assertEquals("FAILED", bad.status());
    }

    @Test
    void razorpay_verifiesWebhookSignature() {
        RazorpayProperties props = new RazorpayProperties();
        props.setKeyId("rzp_test_sampleKey");
        props.setKeySecret("sample_secret");
        props.setWebhookSecret("whsec_test_123");
        props.setTestMode(true);

        RazorpayPaymentGateway gw = new RazorpayPaymentGateway(props, objectMapper);
        String body = "{\"event\":\"payment.captured\"}";
        String sig = RazorpayPaymentGateway.hmacSha256Hex(body, "whsec_test_123");

        assertTrue(gw.verifyWebhookSignature(body, sig));
        assertFalse(gw.verifyWebhookSignature(body, "invalid_sig"));
    }

    // ==================== SUBSCRIPTION BILLING SERVICE ====================

    @Test
    void deletePlan_withActiveSubscriptions_throwsBadRequest() {
        when(jdbc.queryForList(contains("FROM subscription_plans WHERE id = ?"), eq("pln-1")))
                .thenReturn(List.of(Map.of("id", "pln-1", "name", "Pro")));
        when(jdbc.queryForObject(contains("FROM company_subscriptions WHERE plan_id = ?"), eq(Integer.class), eq("pln-1")))
                .thenReturn(2);

        assertThrows(BadRequestException.class, () -> billingService().deletePlan("pln-1", "superadmin"));
    }

    @Test
    void createSubscription_seatsExceedPlanMax_throwsBadRequest() {
        when(jdbc.queryForList(contains("FROM subscription_plans WHERE id = ?"), eq("pln-1")))
                .thenReturn(List.of(Map.of("id", "pln-1", "name", "Free", "is_active", true, "max_seats", 10)));

        assertThrows(BadRequestException.class, () ->
                billingService().createSubscription("pln-1", "Acme", "MONTHLY", 25, null, "superadmin"));
    }

    @Test
    void verifyPayment_duplicateSuccessOrder_throwsDuplicateResource() {
        when(jdbc.queryForList(contains("FROM payment_transactions WHERE provider_order_id = ?"), eq("order_dup")))
                .thenReturn(List.of(Map.of(
                        "id", "paytx-1",
                        "verified", true,
                        "status", "SUCCESS",
                        "amount", "2499.00",
                        "currency", "INR"
                )));

        assertThrows(DuplicateResourceException.class, () ->
                billingService().verifyPayment("order_dup", "pay_1", "sig_1", "RAZORPAY", "superadmin"));
        verifyNoInteractions(paymentGateway);
    }

    @Test
    void verifyPayment_invalidSignature_marksFailedAndDoesNotActivateSub() {
        when(paymentGateway.providerName()).thenReturn("MOCK_GW");
        when(jdbc.queryForList(contains("FROM payment_transactions WHERE provider_order_id = ?"), eq("order_bad")))
                .thenReturn(List.of(Map.of(
                        "id", "paytx-2",
                        "subscription_id", "sub-1",
                        "invoice_id", "inv-1",
                        "verified", false,
                        "status", "CREATED",
                        "amount", "2499.00",
                        "currency", "INR"
                )));
        when(jdbc.queryForObject(contains("provider_payment_id = ?"), eq(Integer.class), eq("pay_bad")))
                .thenReturn(0);
        when(paymentGateway.verifyPayment(any()))
                .thenReturn(new PaymentVerificationResponse("MOCK_GW", false, "order_bad", "pay_bad", "FAILED", "Mismatch"));

        assertThrows(PaymentGatewayException.class, () ->
                billingService().verifyPayment("order_bad", "pay_bad", "bad_sig", "MOCK_GW", "superadmin"));
        verify(jdbc, never()).update(contains("UPDATE company_subscriptions"), any(), any(), any(), any(), any());
    }

    @Test
    void verifyPayment_validSignature_activatesSubscriptionAndMarksInvoicePaid() {
        when(paymentGateway.providerName()).thenReturn("MOCK_GW");
        when(jdbc.queryForList(contains("FROM payment_transactions WHERE provider_order_id = ?"), eq("order_ok")))
                .thenReturn(List.of(Map.of(
                        "id", "paytx-3",
                        "subscription_id", "sub-3",
                        "invoice_id", "inv-3",
                        "verified", false,
                        "status", "CREATED",
                        "amount", "2499.00",
                        "currency", "INR"
                )));
        when(jdbc.queryForObject(contains("provider_payment_id = ?"), eq(Integer.class), eq("pay_ok")))
                .thenReturn(0);
        when(paymentGateway.verifyPayment(any()))
                .thenReturn(new PaymentVerificationResponse("MOCK_GW", true, "order_ok", "pay_ok", "VERIFIED", "OK"));

        Map<String, Object> res = billingService().verifyPayment("order_ok", "pay_ok", "good_sig", "CARD", "superadmin");
        assertEquals(true, res.get("verified"));
        assertEquals("SUCCESS", res.get("status"));
        verify(jdbc).update(contains("UPDATE billing_invoices"), eq("pay_ok"), eq("CARD"), eq("paytx-3"), eq("inv-3"));
        verify(jdbc).update(contains("UPDATE company_subscriptions"), eq("MOCK_GW"), eq("order_ok"), eq("sub-3"));
    }

    @Test
    void handleWebhook_duplicateEvent_isIgnored() {
        when(paymentGateway.providerName()).thenReturn("MOCK_GW");
        when(paymentGateway.verifyWebhookSignature(anyString(), eq("sig_ok"))).thenReturn(true);
        when(jdbc.queryForObject(contains("FROM payment_webhook_events"), eq(Integer.class), eq("MOCK_GW"), eq("evt_1")))
                .thenReturn(1);

        Map<String, Object> res = billingService().handleWebhook("{\"event\":\"payment.captured\"}", "sig_ok", "evt_1");
        assertEquals("DUPLICATE_IGNORED", res.get("status"));
    }

    @Test
    void uploadPlanImage_reusesCloudinaryServiceWithPreset() {
        MockMultipartFile file = new MockMultipartFile("file", "plan.png", "image/png", new byte[]{1, 2, 3});
        when(jdbc.queryForList(contains("FROM subscription_plans WHERE id = ?"), eq("pln-1")))
                .thenReturn(List.of(Map.of("id", "pln-1", "name", "Pro")));
        when(cloudinaryService.uploadImageWithPreset(any(), eq("oms/billing/plans"), eq("SUBSCRIPTION_PLAN"), eq("pln-1"), eq("admin")))
                .thenReturn(new MediaUploadResponse(
                        "med-1", "plan.png", "IMAGE", "image/png", 3L,
                        "https://res.cloudinary.com/dltpal1gr/image/upload/plan.png", "pub-1", "image",
                        "oms/billing/plans", "SUBSCRIPTION_PLAN", "pln-1", "admin",
                        Instant.now()));
        when(cloudinaryService.getUploadPreset()).thenReturn("complex_innovators");

        Map<String, Object> res = billingService().uploadPlanImage("pln-1", file, "admin");
        assertEquals("complex_innovators", res.get("uploadPreset"));
    }

    @Test
    void invoicePdfService_generatesValidPdfBytes() {
        byte[] pdf = invoicePdfService.generateInvoicePdf(Map.of(
                "invoice_number", "INV-2026-TEST01",
                "status", "PAID",
                "organization_name", "Acme Corp",
                "plan_name", "Professional",
                "billing_period", "2026-01-01 to 2026-02-01",
                "seats_purchased", 50,
                "currency", "INR",
                "amount", "6999.00",
                "payment_reference", "pay_test_123"
        ));
        String content = new String(pdf, StandardCharsets.US_ASCII);
        assertTrue(content.startsWith("%PDF-1.4"));
        assertTrue(content.contains("INV-2026-TEST01"));
        assertTrue(content.trim().endsWith("%%EOF"));
    }
}
