package com.oms.app.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.payment.PaymentGateway;
import com.oms.app.payment.PaymentGatewayException;
import com.oms.app.payment.PaymentRequest;
import com.oms.app.payment.PaymentResponse;
import com.oms.app.payment.PaymentVerificationRequest;
import com.oms.app.payment.PaymentVerificationResponse;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Date;
import java.time.LocalDate;
import java.util.*;

/**
 * Subscription, Licensing, Seat Billing & Invoice Service.
 *
 * <p>Communicates with payment providers strictly through the {@link PaymentGateway}
 * interface so gateway implementations can be swapped without modifying this class.
 */
@Service
public class SubscriptionBillingService {

    private static final Set<String> ALLOWED_SUB_STATUSES = Set.of(
            "ACTIVE", "PENDING_PAYMENT", "PENDING", "EXPIRED", "CANCELLED"
    );

    private final JdbcTemplate jdbc;
    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;
    private final AuditService auditService;
    private final PaymentGateway paymentGateway;
    private final CloudinaryService cloudinaryService;
    private final InvoicePdfService invoicePdfService;
    private final ObjectMapper objectMapper;

    public SubscriptionBillingService(
            JdbcTemplate jdbc,
            UserRepository userRepository,
            OfficeRepository officeRepository,
            AuditService auditService,
            PaymentGateway paymentGateway,
            CloudinaryService cloudinaryService,
            InvoicePdfService invoicePdfService,
            ObjectMapper objectMapper) {
        this.jdbc = jdbc;
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.auditService = auditService;
        this.paymentGateway = paymentGateway;
        this.cloudinaryService = cloudinaryService;
        this.invoicePdfService = invoicePdfService;
        this.objectMapper = objectMapper;
    }

    // ==================== SUBSCRIPTION PLANS ====================

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listPlans(boolean includeInactive) {
        if (includeInactive) {
            return jdbc.queryForList("SELECT * FROM subscription_plans ORDER BY monthly_price ASC, created_at DESC");
        }
        return jdbc.queryForList("SELECT * FROM subscription_plans WHERE is_active = TRUE ORDER BY monthly_price ASC");
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getPlanById(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM subscription_plans WHERE id = ?", id);
        if (rows.isEmpty()) {
            throw new ResourceNotFoundException("Subscription plan not found: " + id);
        }
        return rows.get(0);
    }

    @Transactional
    public Map<String, Object> createPlan(
            String planCode,
            String name,
            String description,
            BigDecimal monthlyPrice,
            BigDecimal annualPrice,
            String currency,
            int maxSeats,
            int maxOffices,
            int durationDays,
            String features,
            String modulesIncluded,
            Boolean active,
            String imageUrl,
            String actor) {
        if (isBlank(planCode)) {
            throw new BadRequestException("Plan code is required.");
        }
        if (isBlank(name)) {
            throw new BadRequestException("Plan name is required.");
        }
        validatePositiveOrZero(monthlyPrice, "Monthly price");
        validatePositiveOrZero(annualPrice, "Annual price");
        if (maxSeats < 1) {
            throw new BadRequestException("Maximum seats must be at least 1.");
        }

        String code = planCode.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject(
                "SELECT COUNT(*) FROM subscription_plans WHERE UPPER(plan_code) = ?", Integer.class, code);
        if (dup != null && dup > 0) {
            throw new DuplicateResourceException("Plan code already exists: " + code);
        }

        String id = "pln-" + UUID.randomUUID();
        boolean isActive = active == null || active;
        int resolvedDuration = durationDays > 0 ? durationDays : 30;
        String resolvedCurrency = isBlank(currency) ? "INR" : currency.trim().toUpperCase(Locale.ROOT);
        String resolvedModules = isBlank(modulesIncluded) ? "01-15" : modulesIncluded.trim();

        jdbc.update("""
                INSERT INTO subscription_plans
                    (id, plan_code, name, description, monthly_price, annual_price, currency,
                     max_seats, max_offices, duration_days, features, modules_included, image_url, is_active, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
                """,
                id, code, name.trim(), blankToNull(description),
                nz(monthlyPrice), nz(annualPrice), resolvedCurrency,
                maxSeats, Math.max(1, maxOffices), resolvedDuration,
                blankToNull(features), resolvedModules, blankToNull(imageUrl), isActive);

        auditService.record(actor, "Super Admin", null, "BILLING", "CREATE_PLAN",
                "SUBSCRIPTION_PLAN", id, "INFO", "Created subscription plan " + name.trim(), null, code);
        return getPlanById(id);
    }

    @Transactional
    public Map<String, Object> updatePlan(
            String id,
            String name,
            String description,
            BigDecimal monthlyPrice,
            BigDecimal annualPrice,
            String currency,
            int maxSeats,
            int maxOffices,
            Integer durationDays,
            String features,
            String modulesIncluded,
            Boolean active,
            String imageUrl,
            String actor) {
        Map<String, Object> existing = getPlanById(id);
        validatePositiveOrZero(monthlyPrice, "Monthly price");
        validatePositiveOrZero(annualPrice, "Annual price");
        if (maxSeats < 1) {
            throw new BadRequestException("Maximum seats must be at least 1.");
        }

        String resolvedName = isBlank(name) ? String.valueOf(existing.get("name")) : name.trim();
        String resolvedDesc = description != null ? blankToNull(description) : (String) existing.get("description");
        String resolvedCurrency = isBlank(currency) ? String.valueOf(existing.get("currency")) : currency.trim().toUpperCase(Locale.ROOT);
        int resolvedDuration = (durationDays != null && durationDays > 0)
                ? durationDays
                : (existing.get("duration_days") instanceof Number n ? n.intValue() : 30);
        String resolvedFeatures = features != null ? blankToNull(features) : (String) existing.get("features");
        String resolvedModules = isBlank(modulesIncluded)
                ? String.valueOf(existing.get("modules_included"))
                : modulesIncluded.trim();
        boolean resolvedActive = active != null ? active : Boolean.TRUE.equals(existing.get("is_active"));
        String resolvedImage = imageUrl != null ? blankToNull(imageUrl) : (String) existing.get("image_url");

        jdbc.update("""
                UPDATE subscription_plans
                SET name = ?, description = ?, monthly_price = ?, annual_price = ?, currency = ?,
                    max_seats = ?, max_offices = ?, duration_days = ?, features = ?,
                    modules_included = ?, image_url = ?, is_active = ?, updated_at = NOW()
                WHERE id = ?
                """,
                resolvedName, resolvedDesc, nz(monthlyPrice), nz(annualPrice), resolvedCurrency,
                maxSeats, Math.max(1, maxOffices), resolvedDuration, resolvedFeatures,
                resolvedModules, resolvedImage, resolvedActive, id);

        auditService.record(actor, "Super Admin", null, "BILLING", "UPDATE_PLAN",
                "SUBSCRIPTION_PLAN", id, "INFO", "Updated subscription plan " + resolvedName, null, String.valueOf(resolvedActive));
        return getPlanById(id);
    }

    @Transactional
    public Map<String, Object> setPlanActive(String id, boolean active, String actor) {
        Map<String, Object> existing = getPlanById(id);
        jdbc.update("UPDATE subscription_plans SET is_active = ?, updated_at = NOW() WHERE id = ?", active, id);
        auditService.record(actor, "Super Admin", null, "BILLING", active ? "ACTIVATE_PLAN" : "DEACTIVATE_PLAN",
                "SUBSCRIPTION_PLAN", id, "INFO",
                (active ? "Activated" : "Deactivated") + " plan " + existing.get("name"),
                String.valueOf(existing.get("is_active")), String.valueOf(active));
        return getPlanById(id);
    }

    @Transactional
    public void deletePlan(String id, String actor) {
        Map<String, Object> existing = getPlanById(id);
        Integer refs = jdbc.queryForObject(
                "SELECT COUNT(*) FROM company_subscriptions WHERE plan_id = ?", Integer.class, id);
        if (refs != null && refs > 0) {
            throw new BadRequestException(
                    "Cannot delete plan '" + existing.get("name") + "' because " + refs +
                            " subscription(s) reference it. Deactivate the plan instead.");
        }
        jdbc.update("DELETE FROM subscription_plans WHERE id = ?", id);
        auditService.record(actor, "Super Admin", null, "BILLING", "DELETE_PLAN",
                "SUBSCRIPTION_PLAN", id, "WARNING", "Deleted plan " + existing.get("name"), id, null);
    }

    @Transactional
    public Map<String, Object> uploadPlanImage(String id, MultipartFile file, String actor) {
        getPlanById(id);
        MediaUploadResponse uploaded = cloudinaryService.uploadImageWithPreset(
                file, "oms/billing/plans", "SUBSCRIPTION_PLAN", id, actor);
        jdbc.update("UPDATE subscription_plans SET image_url = ?, updated_at = NOW() WHERE id = ?",
                uploaded.secureUrl(), id);
        auditService.record(actor, "Super Admin", null, "BILLING", "UPLOAD_PLAN_IMAGE",
                "SUBSCRIPTION_PLAN", id, "INFO", "Uploaded plan image via Cloudinary preset " + cloudinaryService.getUploadPreset(),
                null, uploaded.secureUrl());
        Map<String, Object> response = new LinkedHashMap<>(getPlanById(id));
        response.put("uploadPreset", cloudinaryService.getUploadPreset());
        return response;
    }

    // ==================== SUBSCRIPTIONS ====================

    @Transactional
    public Map<String, Object> createSubscription(
            String planId,
            String orgName,
            String billingCycle,
            int seatsPurchased,
            String requestedProvider,
            String actor) {
        Map<String, Object> plan = getPlanById(planId);
        if (!Boolean.TRUE.equals(plan.get("is_active"))) {
            throw new BadRequestException("Cannot subscribe to an inactive plan.");
        }
        if (isBlank(orgName)) {
            throw new BadRequestException("Organization name is required.");
        }

        int maxSeats = ((Number) plan.get("max_seats")).intValue();
        int activeUsers = (int) userRepository.countByStatus("Active");
        int resolvedSeats = Math.max(1, seatsPurchased > 0 ? seatsPurchased : maxSeats);
        if (resolvedSeats > maxSeats) {
            throw new BadRequestException(
                    "Requested seats (" + resolvedSeats + ") exceed the plan maximum (" + maxSeats + ").");
        }

        String cycle = normalizeCycle(billingCycle);
        BigDecimal price = priceForCycle(plan, cycle);
        boolean isFreePlan = price.compareTo(BigDecimal.ZERO) == 0;

        LocalDate start = LocalDate.now();
        int durationDays = plan.get("duration_days") instanceof Number n && n.intValue() > 0 ? n.intValue() : 30;
        LocalDate expiry = "ANNUAL".equals(cycle) ? start.plusYears(1) : start.plusDays(durationDays);
        String initialStatus = isFreePlan ? "ACTIVE" : "PENDING_PAYMENT";
        String initialPayStatus = isFreePlan ? "PAID" : "PENDING";
        String providerName = isBlank(requestedProvider) ? paymentGateway.providerName() : requestedProvider.trim().toUpperCase(Locale.ROOT);

        String id = "sub-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO company_subscriptions
                    (id, plan_id, organization_name, billing_cycle, seats_purchased, seats_used, status,
                     start_date, renewal_date, expiry_date, payment_provider, payment_status, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), NOW())
                """,
                id, planId, orgName.trim(), cycle, resolvedSeats, activeUsers, initialStatus,
                Date.valueOf(start), Date.valueOf(expiry), Date.valueOf(expiry),
                providerName, initialPayStatus);

        // Create corresponding invoice
        String invId = "inv-" + UUID.randomUUID();
        String invNum = nextInvoiceNumber();
        LocalDate dueDate = start.plusDays(isFreePlan ? 0 : 7);
        jdbc.update("""
                INSERT INTO billing_invoices
                    (id, subscription_id, invoice_number, amount, currency, billing_period, status, due_date, notes, paid_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                invId, id, invNum, price, plan.get("currency"),
                start + " to " + expiry,
                isFreePlan ? "PAID" : "PENDING_PAYMENT",
                Date.valueOf(dueDate),
                isFreePlan ? "Free tier activation" : "Awaiting server-verified payment",
                isFreePlan ? new java.sql.Timestamp(System.currentTimeMillis()) : null);

        auditService.record(actor, "Super Admin", null, "BILLING", "CREATE_SUBSCRIPTION",
                "SUBSCRIPTION", id, "INFO",
                "Created subscription for " + orgName.trim() + " (" + initialStatus + ")", null, planId);

        Map<String, Object> summary = getSubscriptionById(id);
        summary.put("pendingInvoiceId", invId);
        summary.put("pendingInvoiceNumber", invNum);
        summary.put("payableAmount", price);
        return summary;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSubscriptions(String statusFilter) {
        if (!isBlank(statusFilter) && !"ALL".equalsIgnoreCase(statusFilter)) {
            return jdbc.queryForList("""
                    SELECT s.*, p.name AS plan_name, p.plan_code, p.max_seats, p.currency
                    FROM company_subscriptions s
                    JOIN subscription_plans p ON p.id = s.plan_id
                    WHERE UPPER(s.status) = UPPER(?)
                    ORDER BY s.updated_at DESC
                    """, statusFilter.trim());
        }
        return jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.plan_code, p.max_seats, p.currency
                FROM company_subscriptions s
                JOIN subscription_plans p ON p.id = s.plan_id
                ORDER BY s.updated_at DESC
                """);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSubscriptionById(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.plan_code, p.max_seats, p.max_offices,
                       p.modules_included, p.monthly_price, p.annual_price, p.currency, p.duration_days
                FROM company_subscriptions s
                JOIN subscription_plans p ON p.id = s.plan_id
                WHERE s.id = ?
                """, id);
        if (rows.isEmpty()) {
            throw new ResourceNotFoundException("Subscription not found: " + id);
        }
        Map<String, Object> res = new LinkedHashMap<>(rows.get(0));
        res.put("liveActiveSeats", userRepository.countByStatus("Active"));
        res.put("liveActiveOffices", officeRepository.countByStatus("Active"));
        res.put("invoices", jdbc.queryForList(
                "SELECT * FROM billing_invoices WHERE subscription_id = ? ORDER BY issued_at DESC", id));
        res.put("payments", jdbc.queryForList(
                "SELECT id, subscription_id, invoice_id, provider, provider_order_id, provider_payment_id, amount, currency, status, payment_method, failure_reason, verified, created_at, verified_at " +
                        "FROM payment_transactions WHERE subscription_id = ? ORDER BY created_at DESC", id));
        return res;
    }

    @Transactional
    public Map<String, Object> changeSubscriptionPlan(String subscriptionId, String newPlanId, String billingCycle, String actor) {
        Map<String, Object> sub = getSubscriptionById(subscriptionId);
        Map<String, Object> plan = getPlanById(newPlanId);
        if (!Boolean.TRUE.equals(plan.get("is_active"))) {
            throw new BadRequestException("Target plan is inactive.");
        }
        String cycle = isBlank(billingCycle) ? String.valueOf(sub.get("billing_cycle")) : normalizeCycle(billingCycle);
        int maxSeats = ((Number) plan.get("max_seats")).intValue();
        BigDecimal price = priceForCycle(plan, cycle);
        boolean isFree = price.compareTo(BigDecimal.ZERO) == 0;

        LocalDate start = LocalDate.now();
        LocalDate renewal = "ANNUAL".equals(cycle) ? start.plusYears(1) : start.plusMonths(1);
        jdbc.update("""
                UPDATE company_subscriptions
                SET plan_id = ?, billing_cycle = ?, seats_purchased = ?,
                    status = ?, payment_status = ?, renewal_date = ?, expiry_date = ?, updated_at = NOW()
                WHERE id = ?
                """,
                newPlanId, cycle, maxSeats,
                isFree ? "ACTIVE" : "PENDING_PAYMENT",
                isFree ? "PAID" : "PENDING",
                Date.valueOf(renewal), Date.valueOf(renewal), subscriptionId);

        String invId = "inv-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO billing_invoices
                    (id, subscription_id, invoice_number, amount, currency, billing_period, status, due_date, notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                invId, subscriptionId, nextInvoiceNumber(), price, plan.get("currency"),
                start + " to " + renewal,
                isFree ? "PAID" : "PENDING_PAYMENT",
                Date.valueOf(start.plusDays(7)),
                "Plan change to " + plan.get("name"));

        auditService.record(actor, "Super Admin", null, "BILLING", "CHANGE_PLAN",
                "SUBSCRIPTION", subscriptionId, "INFO", "Changed plan to " + plan.get("name"), null, newPlanId);
        Map<String, Object> updated = getSubscriptionById(subscriptionId);
        updated.put("pendingInvoiceId", invId);
        return updated;
    }

    @Transactional
    public Map<String, Object> renewSubscription(String subscriptionId, String actor) {
        Map<String, Object> s = getSubscriptionById(subscriptionId);
        String cycle = normalizeCycle(String.valueOf(s.get("billing_cycle")));
        BigDecimal amount = priceForCycle(s, cycle);
        boolean isFree = amount.compareTo(BigDecimal.ZERO) == 0;

        LocalDate start = LocalDate.now();
        LocalDate newRenewal = "ANNUAL".equals(cycle) ? start.plusYears(1) : start.plusMonths(1);

        // Paid renewals remain pending until server-side payment verification completes
        jdbc.update("""
                UPDATE company_subscriptions
                SET status = ?, payment_status = ?, renewal_date = ?, expiry_date = ?, cancelled_at = NULL, updated_at = NOW()
                WHERE id = ?
                """,
                isFree ? "ACTIVE" : "PENDING_PAYMENT",
                isFree ? "PAID" : "PENDING",
                Date.valueOf(newRenewal), Date.valueOf(newRenewal), subscriptionId);

        String invId = "inv-" + UUID.randomUUID();
        String invNum = nextInvoiceNumber();
        jdbc.update("""
                INSERT INTO billing_invoices
                    (id, subscription_id, invoice_number, amount, currency, billing_period, status, due_date, notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                invId, subscriptionId, invNum, amount, s.get("currency"),
                start + " to " + newRenewal,
                isFree ? "PAID" : "PENDING_PAYMENT",
                Date.valueOf(start.plusDays(7)),
                "Subscription renewal");

        auditService.record(actor, "Super Admin", null, "BILLING", "RENEW_SUBSCRIPTION",
                "SUBSCRIPTION", subscriptionId, "INFO", "Initiated renewal until " + newRenewal, null, String.valueOf(newRenewal));
        Map<String, Object> updated = getSubscriptionById(subscriptionId);
        updated.put("pendingInvoiceId", invId);
        updated.put("pendingInvoiceNumber", invNum);
        return updated;
    }

    @Transactional
    public Map<String, Object> cancelSubscription(String subscriptionId, String reason, String actor) {
        getSubscriptionById(subscriptionId);
        String resolvedReason = isBlank(reason) ? "Admin requested" : reason.trim();
        jdbc.update("""
                UPDATE company_subscriptions
                SET status = 'CANCELLED', cancelled_at = NOW(), cancellation_reason = ?, updated_at = NOW()
                WHERE id = ?
                """, resolvedReason, subscriptionId);
        auditService.record(actor, "Super Admin", null, "BILLING", "CANCEL_SUBSCRIPTION",
                "SUBSCRIPTION", subscriptionId, "WARNING", "Cancelled subscription: " + resolvedReason, "ACTIVE", "CANCELLED");
        return getSubscriptionById(subscriptionId);
    }

    @Transactional
    public Map<String, Object> updateSubscriptionStatus(String subscriptionId, String status, String actor) {
        if (isBlank(status)) {
            throw new BadRequestException("Status is required.");
        }
        String normalized = status.trim().toUpperCase(Locale.ROOT);
        if (!ALLOWED_SUB_STATUSES.contains(normalized)) {
            throw new BadRequestException("Invalid subscription status: " + normalized);
        }
        Map<String, Object> existing = getSubscriptionById(subscriptionId);
        jdbc.update("UPDATE company_subscriptions SET status = ?, updated_at = NOW() WHERE id = ?",
                normalized, subscriptionId);
        auditService.record(actor, "Super Admin", null, "BILLING", "UPDATE_SUBSCRIPTION_STATUS",
                "SUBSCRIPTION", subscriptionId, "INFO",
                "Updated subscription status to " + normalized, String.valueOf(existing.get("status")), normalized);
        return getSubscriptionById(subscriptionId);
    }

    // ==================== SEAT USAGE & FEATURE ACCESS ====================

    @Transactional(readOnly = true)
    public Map<String, Object> getSeatUsageReport() {
        long activeUsers = userRepository.countByStatus("Active");
        long inactiveUsers = userRepository.countByStatus("Suspended");
        long activeOffices = officeRepository.countByStatus("Active");

        List<Map<String, Object>> activeSubs = jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.max_seats, p.max_offices, p.modules_included
                FROM company_subscriptions s
                JOIN subscription_plans p ON p.id = s.plan_id
                WHERE s.status = 'ACTIVE'
                ORDER BY s.updated_at DESC LIMIT 1
                """);

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("activeSeats", activeUsers);
        res.put("inactiveSeats", inactiveUsers);
        res.put("activeOffices", activeOffices);
        res.put("paymentGatewayProvider", paymentGateway.providerName());
        res.put("paymentGatewayConfigured", paymentGateway.isConfigured());
        res.put("paymentGatewayMode", paymentGateway.isTestMode() ? "TEST" : "LIVE");
        res.put("paymentGatewayStatus", paymentGateway.isConfigured()
                ? (paymentGateway.isTestMode() ? "TEST_MODE_READY" : "LIVE_READY")
                : "PENDING_EXTERNAL_CONFIG");
        res.put("cloudinaryUploadPreset", cloudinaryService.getUploadPreset());

        if (!activeSubs.isEmpty()) {
            Map<String, Object> sub = activeSubs.get(0);
            int maxSeats = ((Number) sub.get("max_seats")).intValue();
            double utilization = maxSeats <= 0 ? 0.0 : Math.min(100.0, Math.round((activeUsers * 1000.0) / maxSeats) / 10.0);
            res.put("planName", sub.get("plan_name"));
            res.put("maxSeats", maxSeats);
            res.put("maxOffices", sub.get("max_offices"));
            res.put("modulesIncluded", sub.get("modules_included"));
            res.put("renewalDate", String.valueOf(sub.get("renewal_date")));
            res.put("seatUtilizationPercent", utilization);
        } else {
            res.put("planName", "No Active Plan");
            res.put("maxSeats", 0);
            res.put("seatUtilizationPercent", 0);
        }
        return res;
    }

    @Transactional(readOnly = true)
    public Map<String, Object> checkFeatureAccess(String moduleCode) {
        Map<String, Object> seat = getSeatUsageReport();
        String included = seat.get("modulesIncluded") != null ? String.valueOf(seat.get("modulesIncluded")) : "01-15";
        boolean allowed = "ALL".equalsIgnoreCase(included) || "01-50".equalsIgnoreCase(included)
                || included.toUpperCase(Locale.ROOT).contains(moduleCode.toUpperCase(Locale.ROOT));
        return Map.of("module", moduleCode.toUpperCase(Locale.ROOT), "planName", seat.get("planName"),
                "modulesIncluded", included, "allowed", allowed);
    }

    // ==================== PAYMENTS (PROVIDER-INDEPENDENT) ====================

    @Transactional(readOnly = true)
    public Map<String, Object> getPaymentGatewayConfig() {
        Map<String, Object> cfg = new LinkedHashMap<>();
        cfg.put("provider", paymentGateway.providerName());
        cfg.put("configured", paymentGateway.isConfigured());
        cfg.put("testMode", paymentGateway.isTestMode());
        // Public key only — NEVER expose secret key!
        cfg.put("publicKey", paymentGateway.getPublicKey());
        cfg.put("status", paymentGateway.isConfigured()
                ? (paymentGateway.isTestMode() ? "TEST_MODE_READY" : "LIVE_READY")
                : "PENDING_EXTERNAL_CONFIG");
        return cfg;
    }

    @Transactional
    public Map<String, Object> createPaymentOrder(String subscriptionId, String invoiceId, String idempotencyKey, String actor) {
        if (!isBlank(idempotencyKey)) {
            List<Map<String, Object>> existing = jdbc.queryForList(
                    "SELECT * FROM payment_transactions WHERE idempotency_key = ? LIMIT 1", idempotencyKey.trim());
            if (!existing.isEmpty()) {
                return toPublicOrderPayload(existing.get(0));
            }
        }

        if (isBlank(subscriptionId) && isBlank(invoiceId)) {
            throw new BadRequestException("Either subscriptionId or invoiceId is required to create a payment order.");
        }

        Map<String, Object> invoice = null;
        if (!isBlank(invoiceId)) {
            invoice = getInvoiceById(invoiceId.trim());
            if ("PAID".equalsIgnoreCase(String.valueOf(invoice.get("status")))) {
                throw new BadRequestException("Invoice " + invoice.get("invoice_number") + " is already paid.");
            }
            if (isBlank(subscriptionId)) {
                subscriptionId = String.valueOf(invoice.get("subscription_id"));
            }
        }

        Map<String, Object> sub = getSubscriptionById(subscriptionId.trim());
        BigDecimal amount;
        String currency;
        String receipt;

        if (invoice != null) {
            amount = new BigDecimal(String.valueOf(invoice.get("amount"))).setScale(2, RoundingMode.HALF_UP);
            currency = String.valueOf(invoice.get("currency"));
            receipt = String.valueOf(invoice.get("invoice_number"));
        } else {
            String cycle = normalizeCycle(String.valueOf(sub.get("billing_cycle")));
            amount = priceForCycle(sub, cycle);
            currency = String.valueOf(sub.get("currency"));
            receipt = "SUB_" + sub.get("id");
        }

        if (amount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new BadRequestException("Amount must be greater than zero to create a payment order.");
        }

        Map<String, String> notes = new LinkedHashMap<>();
        notes.put("subscriptionId", String.valueOf(sub.get("id")));
        notes.put("organization", String.valueOf(sub.get("organization_name")));
        if (invoice != null) {
            notes.put("invoiceId", String.valueOf(invoice.get("id")));
            notes.put("invoiceNumber", String.valueOf(invoice.get("invoice_number")));
        }

        PaymentRequest req = new PaymentRequest(
                amount,
                currency,
                receipt,
                "OMS Subscription: " + sub.get("plan_name"),
                String.valueOf(sub.get("organization_name")),
                null,
                blankToNull(idempotencyKey),
                notes
        );

        PaymentResponse gwResp = paymentGateway.createOrder(req);

        String txId = "paytx-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO payment_transactions
                    (id, subscription_id, invoice_id, provider, provider_order_id, amount, currency,
                     status, receipt, idempotency_key, verified, created_by, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'CREATED', ?, ?, FALSE, ?, NOW(), NOW())
                """,
                txId,
                String.valueOf(sub.get("id")),
                invoice != null ? String.valueOf(invoice.get("id")) : null,
                gwResp.provider(),
                gwResp.orderId(),
                gwResp.amount(),
                gwResp.currency(),
                gwResp.receipt(),
                blankToNull(idempotencyKey),
                actor);

        auditService.record(actor, "Super Admin", null, "BILLING", "CREATE_PAYMENT_ORDER",
                "PAYMENT_TRANSACTION", txId, "INFO",
                "Created " + gwResp.provider() + " order " + gwResp.orderId() + " for " + gwResp.currency() + " " + gwResp.amount(),
                null, gwResp.orderId());

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("transactionId", txId);
        result.put("provider", gwResp.provider());
        result.put("orderId", gwResp.orderId());
        result.put("amount", gwResp.amount());
        result.put("amountInSubunits", gwResp.amountInSubunits());
        result.put("currency", gwResp.currency());
        result.put("status", gwResp.status());
        result.put("receipt", gwResp.receipt());
        result.put("publicKey", gwResp.publicKey());
        result.put("testMode", gwResp.testMode());
        result.put("subscriptionId", sub.get("id"));
        result.put("invoiceId", invoice != null ? invoice.get("id") : null);
        result.put("organizationName", sub.get("organization_name"));
        result.put("planName", sub.get("plan_name"));
        return result;
    }

    @Transactional
    public Map<String, Object> verifyPayment(
            String orderId,
            String paymentId,
            String signature,
            String paymentMethod,
            String actor) {
        if (isBlank(orderId) || isBlank(paymentId) || isBlank(signature)) {
            throw new BadRequestException("orderId, paymentId, and signature are required.");
        }

        List<Map<String, Object>> txRows = jdbc.queryForList(
                "SELECT * FROM payment_transactions WHERE provider_order_id = ?", orderId.trim());
        if (txRows.isEmpty()) {
            throw new ResourceNotFoundException("Payment order not found: " + orderId);
        }
        Map<String, Object> tx = txRows.get(0);
        String txId = String.valueOf(tx.get("id"));

        // Duplicate payment prevention
        if (Boolean.TRUE.equals(tx.get("verified")) && "SUCCESS".equalsIgnoreCase(String.valueOf(tx.get("status")))) {
            throw new DuplicateResourceException("This payment order has already been verified and processed.");
        }
        Integer dupPayId = jdbc.queryForObject(
                "SELECT COUNT(*) FROM payment_transactions WHERE provider_payment_id = ? AND status = 'SUCCESS'",
                Integer.class, paymentId.trim());
        if (dupPayId != null && dupPayId > 0) {
            throw new DuplicateResourceException("Payment ID has already been processed: " + paymentId);
        }

        BigDecimal expectedAmount = new BigDecimal(String.valueOf(tx.get("amount")));
        String currency = String.valueOf(tx.get("currency"));

        PaymentVerificationResponse verification = paymentGateway.verifyPayment(
                new PaymentVerificationRequest(orderId.trim(), paymentId.trim(), signature.trim(), expectedAmount, currency)
        );

        if (!verification.verified()) {
            jdbc.update("""
                    UPDATE payment_transactions
                    SET status = 'FAILED', provider_payment_id = ?, failure_code = 'SIGNATURE_MISMATCH',
                        failure_reason = ?, updated_at = NOW()
                    WHERE id = ?
                    """, paymentId.trim(), verification.message(), txId);
            auditService.record(actor, "Super Admin", null, "BILLING", "PAYMENT_VERIFICATION_FAILED",
                    "PAYMENT_TRANSACTION", txId, "WARNING",
                    "Signature verification failed for order " + orderId, "CREATED", "FAILED");
            throw new PaymentGatewayException(HttpStatus.BAD_REQUEST, paymentGateway.providerName(),
                    "SIGNATURE_MISMATCH", "Payment verification failed. Subscription was not activated.");
        }

        // Mark transaction SUCCESS (never store secret keys)
        jdbc.update("""
                UPDATE payment_transactions
                SET status = 'SUCCESS', provider_payment_id = ?, provider_signature = ?,
                    payment_method = ?, verified = TRUE, verified_at = NOW(), updated_at = NOW()
                WHERE id = ?
                """,
                paymentId.trim(),
                signature.trim(),
                isBlank(paymentMethod) ? paymentGateway.providerName() : paymentMethod.trim(),
                txId);

        String subId = tx.get("subscription_id") != null ? String.valueOf(tx.get("subscription_id")) : null;
        String invId = tx.get("invoice_id") != null ? String.valueOf(tx.get("invoice_id")) : null;

        // Update or generate invoice after successful verification
        if (!isBlank(invId)) {
            jdbc.update("""
                    UPDATE billing_invoices
                    SET status = 'PAID', payment_reference = ?, payment_method_label = ?,
                        payment_transaction_id = ?, paid_at = NOW()
                    WHERE id = ?
                    """,
                    paymentId.trim(),
                    isBlank(paymentMethod) ? paymentGateway.providerName() + (paymentGateway.isTestMode() ? " (Test)" : "") : paymentMethod.trim(),
                    txId,
                    invId);
        } else if (!isBlank(subId)) {
            Map<String, Object> sub = getSubscriptionById(subId);
            invId = "inv-" + UUID.randomUUID();
            LocalDate now = LocalDate.now();
            jdbc.update("""
                    INSERT INTO billing_invoices
                        (id, subscription_id, invoice_number, amount, currency, billing_period, status,
                         payment_reference, payment_method_label, payment_transaction_id, due_date, notes, paid_at)
                    VALUES (?, ?, ?, ?, ?, ?, 'PAID', ?, ?, ?, ?, ?, NOW())
                    """,
                    invId, subId, nextInvoiceNumber(), expectedAmount, currency,
                    now + " to " + sub.get("renewal_date"),
                    paymentId.trim(),
                    paymentGateway.providerName() + (paymentGateway.isTestMode() ? " (Test)" : ""),
                    txId,
                    Date.valueOf(now),
                    "Generated upon verified payment");
            jdbc.update("UPDATE payment_transactions SET invoice_id = ? WHERE id = ?", invId, txId);
        }

        // Activate / mark subscription PAID strictly after verified payment
        if (!isBlank(subId)) {
            jdbc.update("""
                    UPDATE company_subscriptions
                    SET status = 'ACTIVE', payment_status = 'PAID', payment_provider = ?,
                        external_subscription_id = ?, updated_at = NOW()
                    WHERE id = ?
                    """, paymentGateway.providerName(), orderId.trim(), subId);
        }

        auditService.record(actor, "Super Admin", null, "BILLING", "PAYMENT_VERIFIED",
                "PAYMENT_TRANSACTION", txId, "INFO",
                "Verified payment " + paymentId + " for order " + orderId, "CREATED", "SUCCESS");

        Map<String, Object> res = new LinkedHashMap<>();
        res.put("verified", true);
        res.put("status", "SUCCESS");
        res.put("transactionId", txId);
        res.put("provider", paymentGateway.providerName());
        res.put("orderId", orderId.trim());
        res.put("paymentId", paymentId.trim());
        res.put("invoiceId", invId);
        res.put("subscriptionId", subId);
        res.put("message", "Payment verified successfully. Subscription activated and invoice marked PAID.");
        return res;
    }

    @Transactional
    public Map<String, Object> recordPaymentFailure(
            String orderId,
            String paymentId,
            String failureCode,
            String failureReason,
            boolean cancelled,
            String actor) {
        List<Map<String, Object>> txRows = jdbc.queryForList(
                "SELECT * FROM payment_transactions WHERE provider_order_id = ?", orderId.trim());
        if (txRows.isEmpty()) {
            throw new ResourceNotFoundException("Payment order not found: " + orderId);
        }
        Map<String, Object> tx = txRows.get(0);
        String txId = String.valueOf(tx.get("id"));
        if ("SUCCESS".equalsIgnoreCase(String.valueOf(tx.get("status")))) {
            throw new BadRequestException("Cannot mark an already verified successful payment as failed.");
        }

        String nextStatus = cancelled ? "CANCELLED" : "FAILED";
        jdbc.update("""
                UPDATE payment_transactions
                SET status = ?, provider_payment_id = COALESCE(?, provider_payment_id),
                    failure_code = ?, failure_reason = ?, updated_at = NOW()
                WHERE id = ?
                """,
                nextStatus, blankToNull(paymentId),
                blankToNull(failureCode),
                isBlank(failureReason) ? (cancelled ? "Payment cancelled by user" : "Payment failed") : failureReason.trim(),
                txId);

        String subId = tx.get("subscription_id") != null ? String.valueOf(tx.get("subscription_id")) : null;
        if (!isBlank(subId)) {
            jdbc.update("UPDATE company_subscriptions SET payment_status = ?, updated_at = NOW() WHERE id = ? AND status <> 'ACTIVE'",
                    nextStatus, subId);
        }

        auditService.record(actor, "Super Admin", null, "BILLING", "PAYMENT_" + nextStatus,
                "PAYMENT_TRANSACTION", txId, "WARNING",
                "Payment " + nextStatus.toLowerCase(Locale.ROOT) + " for order " + orderId, "CREATED", nextStatus);

        return Map.of(
                "transactionId", txId,
                "orderId", orderId.trim(),
                "status", nextStatus,
                "message", cancelled ? "Payment cancellation recorded." : "Payment failure recorded."
        );
    }

    @Transactional
    public Map<String, Object> handleWebhook(String rawPayload, String signatureHeader, String eventIdHeader) {
        if (!paymentGateway.verifyWebhookSignature(rawPayload, signatureHeader)) {
            throw new PaymentGatewayException(HttpStatus.UNAUTHORIZED, paymentGateway.providerName(),
                    "INVALID_WEBHOOK_SIGNATURE", "Webhook signature verification failed.");
        }

        try {
            JsonNode root = objectMapper.readTree(rawPayload);
            String eventType = root.hasNonNull("event") ? root.get("event").asText() : "unknown";
            String eventId = !isBlank(eventIdHeader)
                    ? eventIdHeader.trim()
                    : (root.hasNonNull("id") ? root.get("id").asText() : UUID.randomUUID().toString());

            Integer dup = jdbc.queryForObject(
                    "SELECT COUNT(*) FROM payment_webhook_events WHERE provider = ? AND event_id = ?",
                    Integer.class, paymentGateway.providerName(), eventId);
            if (dup != null && dup > 0) {
                return Map.of("status", "DUPLICATE_IGNORED", "eventId", eventId);
            }

            String logId = "whk-" + UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO payment_webhook_events (id, provider, event_id, event_type, processed, payload_summary)
                    VALUES (?, ?, ?, ?, FALSE, ?)
                    """, logId, paymentGateway.providerName(), eventId, eventType,
                    eventType + " received");

            JsonNode entity = root.path("payload").path("payment").path("entity");
            String orderId = entity.hasNonNull("order_id") ? entity.get("order_id").asText() : null;
            String paymentId = entity.hasNonNull("id") ? entity.get("id").asText() : null;

            if ("payment.failed".equals(eventType) && !isBlank(orderId)) {
                recordPaymentFailure(orderId, paymentId,
                        entity.hasNonNull("error_code") ? entity.get("error_code").asText() : "WEBHOOK_FAILED",
                        entity.hasNonNull("error_description") ? entity.get("error_description").asText() : "Payment failed webhook",
                        false, "webhook");
            } else if ("payment.captured".equals(eventType) && !isBlank(orderId) && !isBlank(paymentId)) {
                List<Map<String, Object>> txRows = jdbc.queryForList(
                        "SELECT id, subscription_id, invoice_id, status FROM payment_transactions WHERE provider_order_id = ?",
                        orderId);
                if (!txRows.isEmpty() && !"SUCCESS".equalsIgnoreCase(String.valueOf(txRows.get(0).get("status")))) {
                    String txId = String.valueOf(txRows.get(0).get("id"));
                    jdbc.update("""
                            UPDATE payment_transactions
                            SET status = 'SUCCESS', provider_payment_id = ?, verified = TRUE, verified_at = NOW(), updated_at = NOW()
                            WHERE id = ?
                            """, paymentId, txId);
                    Object invIdObj = txRows.get(0).get("invoice_id");
                    if (invIdObj != null) {
                        jdbc.update("""
                                UPDATE billing_invoices
                                SET status = 'PAID', payment_reference = ?, payment_transaction_id = ?, paid_at = NOW()
                                WHERE id = ?
                                """, paymentId, txId, String.valueOf(invIdObj));
                    }
                    Object subIdObj = txRows.get(0).get("subscription_id");
                    if (subIdObj != null) {
                        jdbc.update("""
                                UPDATE company_subscriptions
                                SET status = 'ACTIVE', payment_status = 'PAID', updated_at = NOW()
                                WHERE id = ?
                                """, String.valueOf(subIdObj));
                    }
                }
            }

            jdbc.update("UPDATE payment_webhook_events SET processed = TRUE WHERE id = ?", logId);
            return Map.of("status", "PROCESSED", "eventId", eventId, "eventType", eventType);
        } catch (PaymentGatewayException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BadRequestException("Invalid webhook payload.");
        }
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listPaymentHistory(String subscriptionId, String status) {
        StringBuilder sql = new StringBuilder("""
                SELECT pt.id, pt.subscription_id, pt.invoice_id, pt.provider,
                       pt.provider_order_id, pt.provider_payment_id, pt.amount, pt.currency,
                       pt.status, pt.payment_method, pt.failure_code, pt.failure_reason,
                       pt.receipt, pt.verified, pt.created_by, pt.created_at, pt.verified_at,
                       s.organization_name, p.name AS plan_name, i.invoice_number
                FROM payment_transactions pt
                LEFT JOIN company_subscriptions s ON s.id = pt.subscription_id
                LEFT JOIN subscription_plans p ON p.id = s.plan_id
                LEFT JOIN billing_invoices i ON i.id = pt.invoice_id
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (!isBlank(subscriptionId)) {
            sql.append(" AND pt.subscription_id = ?");
            params.add(subscriptionId.trim());
        }
        if (!isBlank(status) && !"ALL".equalsIgnoreCase(status)) {
            sql.append(" AND UPPER(pt.status) = UPPER(?)");
            params.add(status.trim());
        }
        sql.append(" ORDER BY pt.created_at DESC LIMIT 200");
        return jdbc.queryForList(sql.toString(), params.toArray());
    }

    // ==================== INVOICES ====================

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listInvoices(String status) {
        if (!isBlank(status) && !"ALL".equalsIgnoreCase(status)) {
            return jdbc.queryForList("""
                    SELECT i.*, s.organization_name, s.seats_purchased, p.name AS plan_name
                    FROM billing_invoices i
                    JOIN company_subscriptions s ON s.id = i.subscription_id
                    JOIN subscription_plans p ON p.id = s.plan_id
                    WHERE UPPER(i.status) = UPPER(?)
                    ORDER BY i.issued_at DESC LIMIT 200
                    """, status.trim());
        }
        return jdbc.queryForList("""
                SELECT i.*, s.organization_name, s.seats_purchased, p.name AS plan_name
                FROM billing_invoices i
                JOIN company_subscriptions s ON s.id = i.subscription_id
                JOIN subscription_plans p ON p.id = s.plan_id
                ORDER BY i.issued_at DESC LIMIT 200
                """);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getInvoiceById(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT i.*, s.organization_name, s.seats_purchased, s.billing_cycle, p.name AS plan_name
                FROM billing_invoices i
                JOIN company_subscriptions s ON s.id = i.subscription_id
                JOIN subscription_plans p ON p.id = s.plan_id
                WHERE i.id = ?
                """, id);
        if (rows.isEmpty()) {
            throw new ResourceNotFoundException("Invoice not found: " + id);
        }
        return rows.get(0);
    }

    @Transactional
    public Map<String, Object> generateInvoice(String subscriptionId, String notes, String actor) {
        Map<String, Object> sub = getSubscriptionById(subscriptionId);
        String cycle = normalizeCycle(String.valueOf(sub.get("billing_cycle")));
        BigDecimal amount = priceForCycle(sub, cycle);
        LocalDate start = LocalDate.now();
        LocalDate due = start.plusDays(7);
        String invId = "inv-" + UUID.randomUUID();
        String invNum = nextInvoiceNumber();

        jdbc.update("""
                INSERT INTO billing_invoices
                    (id, subscription_id, invoice_number, amount, currency, billing_period, status, due_date, notes)
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING_PAYMENT', ?, ?)
                """,
                invId, subscriptionId, invNum, amount, sub.get("currency"),
                start + " to " + sub.get("renewal_date"), Date.valueOf(due),
                isBlank(notes) ? "Manually generated invoice" : notes.trim());

        auditService.record(actor, "Super Admin", null, "BILLING", "GENERATE_INVOICE",
                "BILLING_INVOICE", invId, "INFO", "Generated invoice " + invNum, null, String.valueOf(amount));
        return getInvoiceById(invId);
    }

    @Transactional(readOnly = true)
    public byte[] downloadInvoicePdf(String invoiceId) {
        Map<String, Object> invoice = getInvoiceById(invoiceId);
        return invoicePdfService.generateInvoicePdf(invoice);
    }

    @Transactional
    public Map<String, Object> markInvoicePaid(String invoiceId, String paymentReference, String methodLabel, String actor) {
        Map<String, Object> existing = getInvoiceById(invoiceId);
        if ("PAID".equalsIgnoreCase(String.valueOf(existing.get("status")))) {
            return existing;
        }
        jdbc.update("""
                UPDATE billing_invoices
                SET status = 'PAID', payment_reference = ?, payment_method_label = ?, paid_at = NOW()
                WHERE id = ?
                """,
                paymentReference,
                isBlank(methodLabel) ? "External Reference" : methodLabel.trim(),
                invoiceId);
        auditService.record(actor, "Super Admin", null, "BILLING", "INVOICE_PAID",
                "BILLING_INVOICE", invoiceId, "INFO", "Marked invoice paid with ref " + paymentReference, "PENDING_PAYMENT", "PAID");
        return getInvoiceById(invoiceId);
    }

    // ==================== HELPERS ====================

    private Map<String, Object> toPublicOrderPayload(Map<String, Object> tx) {
        BigDecimal amt = new BigDecimal(String.valueOf(tx.get("amount"))).setScale(2, RoundingMode.HALF_UP);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("transactionId", tx.get("id"));
        out.put("provider", tx.get("provider"));
        out.put("orderId", tx.get("provider_order_id"));
        out.put("amount", amt);
        out.put("amountInSubunits", amt.movePointRight(2).longValueExact());
        out.put("currency", tx.get("currency"));
        out.put("status", tx.get("status"));
        out.put("receipt", tx.get("receipt"));
        out.put("publicKey", paymentGateway.getPublicKey());
        out.put("testMode", paymentGateway.isTestMode());
        out.put("subscriptionId", tx.get("subscription_id"));
        out.put("invoiceId", tx.get("invoice_id"));
        return out;
    }

    private String nextInvoiceNumber() {
        return "INV-" + LocalDate.now().getYear() + "-" +
                UUID.randomUUID().toString().substring(0, 6).toUpperCase(Locale.ROOT);
    }

    private String normalizeCycle(String cycle) {
        if (isBlank(cycle)) return "MONTHLY";
        String c = cycle.trim().toUpperCase(Locale.ROOT);
        if ("YEARLY".equals(c) || "ANNUAL".equals(c)) return "ANNUAL";
        return "MONTHLY";
    }

    private BigDecimal priceForCycle(Map<String, Object> planOrSub, String cycle) {
        Object raw = "ANNUAL".equals(cycle) ? planOrSub.get("annual_price") : planOrSub.get("monthly_price");
        return raw == null ? BigDecimal.ZERO : new BigDecimal(String.valueOf(raw)).setScale(2, RoundingMode.HALF_UP);
    }

    private void validatePositiveOrZero(BigDecimal val, String fieldName) {
        if (val != null && val.compareTo(BigDecimal.ZERO) < 0) {
            throw new BadRequestException(fieldName + " cannot be negative.");
        }
    }

    private BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v.max(BigDecimal.ZERO).setScale(2, RoundingMode.HALF_UP);
    }

    private boolean isBlank(String s) {
        return s == null || s.isBlank();
    }

    private String blankToNull(String s) {
        return isBlank(s) ? null : s.trim();
    }
}
