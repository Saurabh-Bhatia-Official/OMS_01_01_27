package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.SubscriptionBillingService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

/**
 * REST API controller for Subscription, Licensing & Seat Billing.
 * Completely decoupled from any specific payment gateway implementation.
 */
@RestController
@RequestMapping("/api/billing")
public class SubscriptionBillingController {

    private final SubscriptionBillingService service;

    public SubscriptionBillingController(SubscriptionBillingService service) {
        this.service = service;
    }

    public record PlanReq(
            @NotBlank(message = "Plan code is required") String planCode,
            @NotBlank(message = "Plan name is required") String name,
            String description,
            BigDecimal monthlyPrice,
            BigDecimal annualPrice,
            String currency,
            @Min(value = 1, message = "Maximum seats must be at least 1") int maxSeats,
            int maxOffices,
            Integer durationDays,
            String features,
            String modulesIncluded,
            Boolean active,
            String imageUrl
    ) {}

    public record PlanUpdateReq(
            @NotBlank(message = "Plan name is required") String name,
            String description,
            BigDecimal monthlyPrice,
            BigDecimal annualPrice,
            String currency,
            @Min(value = 1, message = "Maximum seats must be at least 1") int maxSeats,
            int maxOffices,
            Integer durationDays,
            String features,
            String modulesIncluded,
            Boolean active,
            String imageUrl
    ) {}

    public record SubscribeReq(
            @NotBlank(message = "Plan ID is required") String planId,
            @NotBlank(message = "Organization name is required") String organizationName,
            String billingCycle,
            int seatsPurchased,
            String paymentProvider
    ) {}

    public record CreateOrderReq(
            String subscriptionId,
            String invoiceId,
            String idempotencyKey
    ) {}

    public record VerifyPaymentReq(
            @NotBlank(message = "Order ID is required") String orderId,
            @NotBlank(message = "Payment ID is required") String paymentId,
            @NotBlank(message = "Payment signature is required") String signature,
            String paymentMethod
    ) {}

    public record FailPaymentReq(
            @NotBlank(message = "Order ID is required") String orderId,
            String paymentId,
            String failureCode,
            String failureReason,
            boolean cancelled
    ) {}

    public record GenerateInvoiceReq(
            @NotBlank(message = "Subscription ID is required") String subscriptionId,
            String notes
    ) {}

    // ==================== PLANS ====================

    @GetMapping("/plans")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listPlans(
            @RequestParam(required = false, defaultValue = "false") boolean includeInactive) {
        return ResponseEntity.ok(ApiResponse.ok(service.listPlans(includeInactive)));
    }

    @GetMapping("/plans/{id}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getPlan(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getPlanById(id)));
    }

    @PostMapping("/plans")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createPlan(
            @Valid @RequestBody PlanReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(
                "Subscription plan created",
                service.createPlan(
                        req.planCode(), req.name(), req.description(),
                        req.monthlyPrice(), req.annualPrice(), req.currency(),
                        req.maxSeats(), req.maxOffices(),
                        req.durationDays() != null ? req.durationDays() : 30,
                        req.features(), req.modulesIncluded(), req.active(), req.imageUrl(), actor)));
    }

    @PutMapping("/plans/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updatePlan(
            @PathVariable String id, @Valid @RequestBody PlanUpdateReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Subscription plan updated",
                service.updatePlan(
                        id, req.name(), req.description(),
                        req.monthlyPrice(), req.annualPrice(), req.currency(),
                        req.maxSeats(), req.maxOffices(), req.durationDays(),
                        req.features(), req.modulesIncluded(), req.active(), req.imageUrl(), actor)));
    }

    @PatchMapping("/plans/{id}/status")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> setPlanStatus(
            @PathVariable String id, @RequestBody Map<String, Boolean> body, Authentication auth) {
        boolean active = !Boolean.FALSE.equals(body.get("active"));
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                active ? "Plan activated" : "Plan deactivated",
                service.setPlanActive(id, active, actor)));
    }

    @DeleteMapping("/plans/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deletePlan(@PathVariable String id, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        service.deletePlan(id, actor);
        return ResponseEntity.ok(ApiResponse.ok("Subscription plan deleted", null));
    }

    @PostMapping(value = "/plans/{id}/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> uploadPlanImage(
            @PathVariable String id, @RequestPart("file") MultipartFile file, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Plan image uploaded", service.uploadPlanImage(id, file, actor)));
    }

    // ==================== SUBSCRIPTIONS ====================

    @GetMapping("/subscriptions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSubscriptions(
            @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSubscriptions(status)));
    }

    @GetMapping("/subscriptions/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSubscription(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getSubscriptionById(id)));
    }

    @PostMapping("/subscriptions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> subscribe(
            @Valid @RequestBody SubscribeReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(
                "Subscription created",
                service.createSubscription(
                        req.planId(), req.organizationName(), req.billingCycle(),
                        req.seatsPurchased(), req.paymentProvider(), actor)));
    }

    @PostMapping("/subscriptions/{id}/change-plan")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> changePlan(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Subscription plan updated",
                service.changeSubscriptionPlan(id, body.get("planId"), body.get("billingCycle"), actor)));
    }

    @PostMapping("/subscriptions/{id}/renew")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> renewSub(@PathVariable String id, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok("Subscription renewal initiated", service.renewSubscription(id, actor)));
    }

    @PostMapping("/subscriptions/{id}/cancel")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancelSub(
            @PathVariable String id, @RequestBody(required = false) Map<String, String> body, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Subscription cancelled",
                service.cancelSubscription(id, body != null ? body.get("reason") : "Admin requested", actor)));
    }

    @PatchMapping("/subscriptions/{id}/status")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateSubStatus(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Subscription status updated",
                service.updateSubscriptionStatus(id, body.get("status"), actor)));
    }

    // ==================== SEAT USAGE & FEATURE ACCESS ====================

    @GetMapping("/seat-usage")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> seatUsage() {
        return ResponseEntity.ok(ApiResponse.ok(service.getSeatUsageReport()));
    }

    @GetMapping("/feature-access")
    public ResponseEntity<ApiResponse<Map<String, Object>>> featureAccess(@RequestParam String module) {
        return ResponseEntity.ok(ApiResponse.ok(service.checkFeatureAccess(module)));
    }

    // ==================== PAYMENTS (GATEWAY-AGNOSTIC) ====================

    @GetMapping("/payments/config")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> paymentConfig() {
        return ResponseEntity.ok(ApiResponse.ok(service.getPaymentGatewayConfig()));
    }

    @PostMapping("/payments/orders")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createOrder(
            @RequestBody CreateOrderReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(
                "Payment order created",
                service.createPaymentOrder(req.subscriptionId(), req.invoiceId(), req.idempotencyKey(), actor)));
    }

    @PostMapping("/payments/verify")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> verifyPayment(
            @Valid @RequestBody VerifyPaymentReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Payment verified",
                service.verifyPayment(req.orderId(), req.paymentId(), req.signature(), req.paymentMethod(), actor)));
    }

    @PostMapping("/payments/fail")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> recordPaymentFailure(
            @Valid @RequestBody FailPaymentReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Payment status updated",
                service.recordPaymentFailure(req.orderId(), req.paymentId(), req.failureCode(),
                        req.failureReason(), req.cancelled(), actor)));
    }

    @GetMapping("/payments")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listPayments(
            @RequestParam(required = false) String subscriptionId,
            @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listPaymentHistory(subscriptionId, status)));
    }

    @PostMapping("/payments/webhook")
    public ResponseEntity<ApiResponse<Map<String, Object>>> webhook(
            @RequestBody String rawPayload,
            @RequestHeader(value = "X-Razorpay-Signature", required = false) String rzpSig,
            @RequestHeader(value = "X-Payment-Signature", required = false) String genericSig,
            @RequestHeader(value = "X-Razorpay-Event-Id", required = false) String eventId) {
        String signature = (genericSig != null && !genericSig.isBlank()) ? genericSig : rzpSig;
        return ResponseEntity.ok(ApiResponse.ok(service.handleWebhook(rawPayload, signature, eventId)));
    }

    // ==================== INVOICES ====================

    @GetMapping("/invoices")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listInvoices(
            @RequestParam(required = false) String status) {
        return ResponseEntity.ok(ApiResponse.ok(service.listInvoices(status)));
    }

    @GetMapping("/invoices/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getInvoice(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getInvoiceById(id)));
    }

    @PostMapping("/invoices/generate")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> generateInvoice(
            @Valid @RequestBody GenerateInvoiceReq req, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(
                "Invoice generated", service.generateInvoice(req.subscriptionId(), req.notes(), actor)));
    }

    @GetMapping(value = "/invoices/{id}/pdf", produces = MediaType.APPLICATION_PDF_VALUE)
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<byte[]> downloadInvoicePdf(@PathVariable String id) {
        Map<String, Object> invoice = service.getInvoiceById(id);
        byte[] pdfBytes = service.downloadInvoicePdf(id);
        String filename = String.valueOf(invoice.getOrDefault("invoice_number", id)).replaceAll("[^a-zA-Z0-9_-]", "_") + ".pdf";
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + filename + "\"")
                .contentType(MediaType.APPLICATION_PDF)
                .body(pdfBytes);
    }

    @PostMapping("/invoices/{id}/mark-paid")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> markPaid(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        String actor = auth != null ? auth.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok(
                "Invoice marked paid",
                service.markInvoicePaid(id, body.getOrDefault("paymentReference", ""), body.get("paymentMethodLabel"), actor)));
    }
}
