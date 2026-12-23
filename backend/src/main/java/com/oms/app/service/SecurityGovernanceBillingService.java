package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.repository.EmployeeRepository;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.ShiftRosterRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

@Service
public class SecurityGovernanceBillingService {

    private final JdbcTemplate jdbc;
    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;
    private final UserRepository userRepository;
    private final ShiftRosterRepository rosterRepository;
    private final AuditService auditService;

    public SecurityGovernanceBillingService(
            JdbcTemplate jdbc,
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            UserRepository userRepository,
            ShiftRosterRepository rosterRepository,
            AuditService auditService) {
        this.jdbc = jdbc;
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
        this.userRepository = userRepository;
        this.rosterRepository = rosterRepository;
        this.auditService = auditService;
    }

    // --- Module 45: Enterprise Security & SSO Controls ---
    @Transactional
    public Map<String, Object> getSecurityPolicy(String officeId) {
        List<Map<String, Object>> rows = (officeId != null && !officeId.isBlank())
                ? jdbc.queryForList("SELECT * FROM security_policies WHERE office_id = ? LIMIT 1", officeId)
                : jdbc.queryForList("SELECT * FROM security_policies WHERE office_id IS NULL LIMIT 1");
        if (!rows.isEmpty()) return rows.get(0);
        String id = "sec-" + UUID.randomUUID();
        jdbc.update("INSERT INTO security_policies (id, office_id, min_password_length, require_special_char, password_expiry_days, max_login_attempts, lockout_minutes, session_timeout_minutes, mfa_required) VALUES (?, ?, 8, TRUE, 90, 5, 15, 1440, FALSE)",
                id, blankToNull(officeId));
        return jdbc.queryForMap("SELECT * FROM security_policies WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateSecurityPolicy(String officeId, int minPasswordLength, boolean requireSpecialChar,
                                                    int passwordExpiryDays, int maxLoginAttempts, int lockoutMinutes,
                                                    int sessionTimeoutMinutes, boolean mfaRequired, String ipAllowlist, String actor) {
        Map<String, Object> cur = getSecurityPolicy(officeId);
        String id = String.valueOf(cur.get("id"));
        jdbc.update("""
                UPDATE security_policies
                SET min_password_length = ?, require_special_char = ?, password_expiry_days = ?,
                    max_login_attempts = ?, lockout_minutes = ?, session_timeout_minutes = ?,
                    mfa_required = ?, ip_allowlist = ?, updated_by = ?, updated_at = NOW()
                WHERE id = ?
                """, Math.max(6, minPasswordLength), requireSpecialChar, Math.max(0, passwordExpiryDays),
                Math.max(1, maxLoginAttempts), Math.max(1, lockoutMinutes), Math.max(5, sessionTimeoutMinutes),
                mfaRequired, blankToNull(ipAllowlist), actor, id);
        auditService.record(actor, "Super Admin", officeId, "SECURITY", "UPDATE_POLICY",
                "SECURITY_POLICY", id, "WARNING", "Updated enterprise security policy", null, "mfa=" + mfaRequired);
        return jdbc.queryForMap("SELECT * FROM security_policies WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> createSsoProvider(String name, String providerType, String issuerUrl, String clientId,
                                                 String callbackUrl, String domainRestriction, boolean enabled, String actor) {
        String id = "sso-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO sso_providers (id, name, provider_type, issuer_url, client_id, callback_url, domain_restriction, is_enabled, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'PENDING_CREDENTIALS')
                """, id, name.trim(), providerType.trim().toUpperCase(Locale.ROOT),
                blankToNull(issuerUrl), blankToNull(clientId), blankToNull(callbackUrl), blankToNull(domainRestriction), enabled);
        auditService.record(actor, "Super Admin", null, "SECURITY", "CREATE_SSO",
                "SSO_PROVIDER", id, "WARNING", "Configured SSO provider " + name, null, providerType);
        return jdbc.queryForMap("SELECT * FROM sso_providers WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSsoProviders() {
        return jdbc.queryForList("SELECT * FROM sso_providers ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> updateSsoProvider(String id, String name, String providerType, String issuerUrl,
                                                 String clientId, String callbackUrl, String domainRestriction,
                                                 boolean enabled, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM sso_providers WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("SSO provider not found: " + id);
        jdbc.update("""
                UPDATE sso_providers
                SET name = ?, provider_type = ?, issuer_url = ?, client_id = ?, callback_url = ?,
                    domain_restriction = ?, is_enabled = ?, status = 'PENDING_EXTERNAL_CONFIG', updated_at = NOW()
                WHERE id = ?
                """, name.trim(), providerType.trim().toUpperCase(Locale.ROOT),
                blankToNull(issuerUrl), blankToNull(clientId), blankToNull(callbackUrl),
                blankToNull(domainRestriction), enabled, id);
        auditService.record(actor, "Super Admin", null, "SECURITY", "UPDATE_SSO",
                "SSO_PROVIDER", id, "WARNING", "Updated SSO provider " + name, null, providerType);
        return jdbc.queryForMap("SELECT * FROM sso_providers WHERE id = ?", id);
    }

    @Transactional
    public void deleteSsoProvider(String id, String actor) {
        jdbc.update("DELETE FROM sso_providers WHERE id = ?", id);
        auditService.record(actor, "Super Admin", null, "SECURITY", "DELETE_SSO",
                "SSO_PROVIDER", id, "WARNING", "Deleted SSO provider " + id, id, null);
    }

    @Transactional
    public int revokeAllUserSessions(String userId, String actor) {
        int count = jdbc.update("UPDATE user_sessions SET status = 'REVOKED', revoked_at = NOW() WHERE user_id = ? AND status = 'ACTIVE'", userId);
        auditService.record(actor, "Super Admin", null, "SECURITY", "REVOKE_ALL_SESSIONS",
                "USER", userId, "WARNING", "Revoked " + count + " active session(s) for user " + userId, "ACTIVE", "REVOKED");
        return count;
    }

    @Transactional
    public Map<String, Object> getSecurityOverview() {
        Map<String, Object> overview = new LinkedHashMap<>();
        overview.put("policy", getSecurityPolicy(null));
        overview.put("ssoProviderCount", jdbc.queryForObject("SELECT COUNT(*) FROM sso_providers", Long.class));
        overview.put("activeSessions", jdbc.queryForObject("SELECT COUNT(*) FROM user_sessions WHERE status = 'ACTIVE'", Long.class));
        overview.put("failedLogins", jdbc.queryForObject("SELECT COUNT(*) FROM login_attempts WHERE success = FALSE", Long.class));
        overview.put("totalLoginAttempts", jdbc.queryForObject("SELECT COUNT(*) FROM login_attempts", Long.class));
        overview.put("activeApiKeys", jdbc.queryForObject("SELECT COUNT(*) FROM api_keys WHERE is_active = TRUE", Long.class));
        return overview;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listUserSessions(String userId) {
        if (userId != null && !userId.isBlank()) {
            return jdbc.queryForList("SELECT id, user_id, device_info, ip_address, status, created_at, last_active_at, expires_at FROM user_sessions WHERE user_id = ? ORDER BY last_active_at DESC", userId);
        }
        return jdbc.queryForList("SELECT id, user_id, device_info, ip_address, status, created_at, last_active_at, expires_at FROM user_sessions ORDER BY last_active_at DESC LIMIT 100");
    }

    @Transactional
    public void revokeSession(String sessionId, String actor) {
        jdbc.update("UPDATE user_sessions SET status = 'REVOKED', revoked_at = NOW() WHERE id = ?", sessionId);
        auditService.record(actor, "Super Admin", null, "SECURITY", "REVOKE_SESSION",
                "USER_SESSION", sessionId, "WARNING", "Revoked user session " + sessionId, "ACTIVE", "REVOKED");
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listLoginAttempts(String username) {
        if (username != null && !username.isBlank()) {
            return jdbc.queryForList("SELECT * FROM login_attempts WHERE LOWER(username) = LOWER(?) ORDER BY attempted_at DESC LIMIT 100", username);
        }
        return jdbc.queryForList("SELECT * FROM login_attempts ORDER BY attempted_at DESC LIMIT 100");
    }

    // --- Module 48: Shift & Workforce Capacity Forecasting ---
    @Transactional
    public Map<String, Object> createForecast(String officeId, String department, LocalDate forecastDate,
                                              String shiftName, int requiredHeadcount, String notes, String actor) {
        int activeDeptCount = employeeRepository.findByOfficeIdAndStatusIgnoreCase(officeId, "Active").stream()
                .filter(e -> department == null || department.isBlank() || department.equalsIgnoreCase(e.getDepartment()))
                .toList().size();
        int scheduled = (int) rosterRepository.countByOfficeIdAndRosterDate(officeId, forecastDate);
        int effectiveScheduled = Math.max(scheduled, activeDeptCount);
        int gap = Math.max(0, requiredHeadcount) - effectiveScheduled;

        String id = "fct-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO workforce_forecasts (id, office_id, department, forecast_date, shift_name,
                    required_headcount, scheduled_headcount, available_headcount, gap_count, notes, created_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, officeId, department.trim(), forecastDate, blankToNull(shiftName),
                Math.max(0, requiredHeadcount), scheduled, activeDeptCount, gap, notes, actor);
        return jdbc.queryForMap("SELECT * FROM workforce_forecasts WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listForecasts(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM workforce_forecasts WHERE office_id = ? ORDER BY forecast_date DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM workforce_forecasts ORDER BY forecast_date DESC LIMIT 200");
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getCapacitySummary(String officeId) {
        String filter = (officeId != null && !officeId.isBlank()) ? " WHERE office_id = ?" : "";
        Object[] args = (officeId != null && !officeId.isBlank()) ? new Object[]{officeId} : new Object[]{};
        return jdbc.queryForMap("""
                SELECT COUNT(*) AS forecast_count,
                       COALESCE(SUM(required_headcount), 0) AS total_required,
                       COALESCE(SUM(scheduled_headcount), 0) AS total_scheduled,
                       COALESCE(SUM(available_headcount), 0) AS total_available,
                       COALESCE(SUM(CASE WHEN gap_count > 0 THEN gap_count ELSE 0 END), 0) AS total_shortfall
                FROM workforce_forecasts
                """ + filter, args);
    }

    // --- Module 49: Subscription, Licensing & Seat Billing ---
    @Transactional
    public Map<String, Object> createPlan(String planCode, String name, BigDecimal monthlyPrice, BigDecimal annualPrice,
                                          String currency, int maxSeats, int maxOffices, String modulesIncluded) {
        String code = planCode.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM subscription_plans WHERE UPPER(plan_code) = ?", Integer.class, code);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Plan code already exists: " + code);
        String id = "pln-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO subscription_plans (id, plan_code, name, monthly_price, annual_price, currency, max_seats, max_offices, modules_included, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, TRUE)
                """, id, code, name.trim(), nz(monthlyPrice), nz(annualPrice),
                currency != null ? currency : "INR", Math.max(1, maxSeats), Math.max(1, maxOffices),
                modulesIncluded != null ? modulesIncluded : "01-15");
        return jdbc.queryForMap("SELECT * FROM subscription_plans WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listPlans() {
        return jdbc.queryForList("SELECT * FROM subscription_plans WHERE is_active = TRUE ORDER BY monthly_price ASC");
    }

    @Transactional
    public Map<String, Object> updatePlan(String id, String name, BigDecimal monthlyPrice, BigDecimal annualPrice,
                                          String currency, int maxSeats, int maxOffices, String modulesIncluded, boolean active) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM subscription_plans WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Subscription plan not found: " + id);
        jdbc.update("""
                UPDATE subscription_plans
                SET name = ?, monthly_price = ?, annual_price = ?, currency = ?,
                    max_seats = ?, max_offices = ?, modules_included = ?, is_active = ?
                WHERE id = ?
                """, name.trim(), nz(monthlyPrice), nz(annualPrice),
                currency != null ? currency : "INR", Math.max(1, maxSeats), Math.max(1, maxOffices),
                modulesIncluded != null ? modulesIncluded : "01-15", active, id);
        return jdbc.queryForMap("SELECT * FROM subscription_plans WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> changeSubscriptionPlan(String subscriptionId, String newPlanId, String billingCycle, String actor) {
        List<Map<String, Object>> subs = jdbc.queryForList("SELECT * FROM company_subscriptions WHERE id = ?", subscriptionId);
        if (subs.isEmpty()) throw new ResourceNotFoundException("Subscription not found: " + subscriptionId);
        List<Map<String, Object>> plans = jdbc.queryForList("SELECT * FROM subscription_plans WHERE id = ?", newPlanId);
        if (plans.isEmpty()) throw new ResourceNotFoundException("Target plan not found: " + newPlanId);
        Map<String, Object> plan = plans.get(0);
        String cycle = billingCycle != null && !billingCycle.isBlank() ? billingCycle.toUpperCase(Locale.ROOT)
                : String.valueOf(subs.get(0).get("billing_cycle"));
        int maxSeats = ((Number) plan.get("max_seats")).intValue();
        LocalDate start = LocalDate.now();
        LocalDate renewal = "ANNUAL".equals(cycle) ? start.plusYears(1) : start.plusMonths(1);
        jdbc.update("""
                UPDATE company_subscriptions
                SET plan_id = ?, billing_cycle = ?, seats_purchased = ?, status = 'ACTIVE', renewal_date = ?, updated_at = NOW()
                WHERE id = ?
                """, newPlanId, cycle, maxSeats, renewal, subscriptionId);
        BigDecimal price = "ANNUAL".equals(cycle) ? new BigDecimal(plan.get("annual_price").toString())
                : new BigDecimal(plan.get("monthly_price").toString());
        jdbc.update("""
                INSERT INTO billing_invoices (id, subscription_id, invoice_number, amount, currency, billing_period, status, notes)
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING_PAYMENT', ?)
                """, "inv-" + UUID.randomUUID(), subscriptionId, "INV-" + (System.currentTimeMillis() % 100000000L),
                price, plan.get("currency"), start + " to " + renewal, "Plan change to " + plan.get("name"));
        auditService.record(actor, "Super Admin", null, "BILLING", "CHANGE_PLAN",
                "SUBSCRIPTION", subscriptionId, "INFO", "Changed subscription to plan " + plan.get("name"), null, newPlanId);
        return getSubscriptionSummary(subscriptionId);
    }

    @Transactional
    public Map<String, Object> renewSubscription(String subscriptionId, String actor) {
        List<Map<String, Object>> subs = jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.monthly_price, p.annual_price, p.currency
                FROM company_subscriptions s JOIN subscription_plans p ON p.id = s.plan_id WHERE s.id = ?
                """, subscriptionId);
        if (subs.isEmpty()) throw new ResourceNotFoundException("Subscription not found: " + subscriptionId);
        Map<String, Object> s = subs.get(0);
        String cycle = String.valueOf(s.get("billing_cycle"));
        LocalDate newRenewal = "ANNUAL".equalsIgnoreCase(cycle) ? LocalDate.now().plusYears(1) : LocalDate.now().plusMonths(1);
        jdbc.update("UPDATE company_subscriptions SET status = 'ACTIVE', renewal_date = ?, cancelled_at = NULL, updated_at = NOW() WHERE id = ?",
                newRenewal, subscriptionId);
        BigDecimal amount = "ANNUAL".equalsIgnoreCase(cycle)
                ? new BigDecimal(s.get("annual_price").toString())
                : new BigDecimal(s.get("monthly_price").toString());
        jdbc.update("""
                INSERT INTO billing_invoices (id, subscription_id, invoice_number, amount, currency, billing_period, status, notes)
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING_PAYMENT', 'Subscription renewal')
                """, "inv-" + UUID.randomUUID(), subscriptionId, "INV-" + (System.currentTimeMillis() % 100000000L),
                amount, s.get("currency"), LocalDate.now() + " to " + newRenewal);
        auditService.record(actor, "Super Admin", null, "BILLING", "RENEW_SUBSCRIPTION",
                "SUBSCRIPTION", subscriptionId, "INFO", "Renewed subscription until " + newRenewal, null, String.valueOf(newRenewal));
        return getSubscriptionSummary(subscriptionId);
    }

    @Transactional
    public Map<String, Object> cancelSubscription(String subscriptionId, String reason, String actor) {
        List<Map<String, Object>> subs = jdbc.queryForList("SELECT id FROM company_subscriptions WHERE id = ?", subscriptionId);
        if (subs.isEmpty()) throw new ResourceNotFoundException("Subscription not found: " + subscriptionId);
        jdbc.update("UPDATE company_subscriptions SET status = 'CANCELLED', cancelled_at = NOW(), cancellation_reason = ?, updated_at = NOW() WHERE id = ?",
                reason, subscriptionId);
        auditService.record(actor, "Super Admin", null, "BILLING", "CANCEL_SUBSCRIPTION",
                "SUBSCRIPTION", subscriptionId, "WARNING", "Cancelled subscription: " + reason, "ACTIVE", "CANCELLED");
        return getSubscriptionSummary(subscriptionId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listAllInvoices() {
        return jdbc.queryForList("""
                SELECT i.*, s.organization_name, p.name AS plan_name
                FROM billing_invoices i
                JOIN company_subscriptions s ON s.id = i.subscription_id
                JOIN subscription_plans p ON p.id = s.plan_id
                ORDER BY i.issued_at DESC LIMIT 200
                """);
    }

    @Transactional
    public Map<String, Object> markInvoicePaid(String invoiceId, String paymentReference, String methodLabel, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM billing_invoices WHERE id = ?", invoiceId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Invoice not found: " + invoiceId);
        jdbc.update("UPDATE billing_invoices SET status = 'PAID', payment_reference = ?, payment_method_label = ?, paid_at = NOW() WHERE id = ?",
                paymentReference, methodLabel != null ? methodLabel : "External Reference", invoiceId);
        auditService.record(actor, "Super Admin", null, "BILLING", "INVOICE_PAID",
                "BILLING_INVOICE", invoiceId, "INFO", "Marked invoice paid with ref " + paymentReference, "PENDING_PAYMENT", "PAID");
        return jdbc.queryForMap("SELECT * FROM billing_invoices WHERE id = ?", invoiceId);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSeatUsageReport() {
        long activeUsers = userRepository.countByStatus("Active");
        long inactiveUsers = userRepository.countByStatus("Suspended");
        long activeOffices = officeRepository.countByStatus("Active");
        List<Map<String, Object>> activeSubs = jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.max_seats, p.max_offices, p.modules_included
                FROM company_subscriptions s JOIN subscription_plans p ON p.id = s.plan_id
                WHERE s.status = 'ACTIVE' ORDER BY s.updated_at DESC LIMIT 1
                """);
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("activeSeats", activeUsers);
        res.put("inactiveSeats", inactiveUsers);
        res.put("activeOffices", activeOffices);
        res.put("paymentGatewayStatus", "PENDING_EXTERNAL_CONFIG");
        if (!activeSubs.isEmpty()) {
            Map<String, Object> sub = activeSubs.get(0);
            int maxSeats = ((Number) sub.get("max_seats")).intValue();
            res.put("planName", sub.get("plan_name"));
            res.put("maxSeats", maxSeats);
            res.put("maxOffices", sub.get("max_offices"));
            res.put("modulesIncluded", sub.get("modules_included"));
            res.put("renewalDate", String.valueOf(sub.get("renewal_date")));
            res.put("seatUtilizationPercent", maxSeats <= 0 ? 0 : Math.min(100, Math.round((activeUsers * 100.0) / maxSeats)));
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

    @Transactional
    public Map<String, Object> activateSubscription(String planId, String orgName, String billingCycle,
                                                    int seatsPurchased, String paymentProvider) {
        List<Map<String, Object>> plans = jdbc.queryForList("SELECT * FROM subscription_plans WHERE id = ?", planId);
        if (plans.isEmpty()) throw new ResourceNotFoundException("Subscription plan not found: " + planId);
        int seatsUsed = (int) userRepository.countByStatus("Active");
        LocalDate start = LocalDate.now();
        String cycle = billingCycle != null ? billingCycle.trim().toUpperCase(Locale.ROOT) : "MONTHLY";
        LocalDate renewal = "ANNUAL".equals(cycle) ? start.plusYears(1) : start.plusMonths(1);
        String id = "sub-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO company_subscriptions (id, plan_id, organization_name, billing_cycle, seats_purchased, seats_used, status, start_date, renewal_date, payment_provider)
                VALUES (?, ?, ?, ?, ?, ?, 'ACTIVE', ?, ?, ?)
                """, id, planId, orgName.trim(), cycle, Math.max(seatsUsed, seatsPurchased), seatsUsed, start, renewal,
                paymentProvider != null ? paymentProvider.toUpperCase(Locale.ROOT) : "STRIPE");

        BigDecimal unitPrice = "ANNUAL".equals(cycle)
                ? new BigDecimal(plans.get(0).get("annual_price").toString())
                : new BigDecimal(plans.get(0).get("monthly_price").toString());
        String invId = "inv-" + UUID.randomUUID();
        String invNum = "INV-" + (System.currentTimeMillis() % 100000000L);
        jdbc.update("""
                INSERT INTO billing_invoices (id, subscription_id, invoice_number, amount, currency, billing_period, status)
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING_PAYMENT')
                """, invId, id, invNum, unitPrice, plans.get(0).get("currency"), start + " to " + renewal);
        return getSubscriptionSummary(id);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSubscriptionSummary(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.plan_code, p.max_seats, p.max_offices, p.modules_included
                FROM company_subscriptions s JOIN subscription_plans p ON p.id = s.plan_id
                WHERE s.id = ?
                """, id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Subscription not found: " + id);
        Map<String, Object> res = new LinkedHashMap<>(rows.get(0));
        res.put("liveActiveSeats", userRepository.countByStatus("Active"));
        res.put("liveActiveOffices", officeRepository.countByStatus("Active"));
        res.put("invoices", jdbc.queryForList("SELECT * FROM billing_invoices WHERE subscription_id = ? ORDER BY issued_at DESC", id));
        return res;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSubscriptions() {
        return jdbc.queryForList("""
                SELECT s.*, p.name AS plan_name, p.plan_code
                FROM company_subscriptions s JOIN subscription_plans p ON p.id = s.plan_id
                ORDER BY s.updated_at DESC
                """);
    }

    // --- Module 50: Multi-Company & Group Governance ---
    @Transactional
    public Map<String, Object> createCompanyGroup(String code, String name, String description, String hqLocation) {
        String cleanCode = code.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM company_groups WHERE UPPER(code) = ?", Integer.class, cleanCode);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Group code already exists: " + cleanCode);
        String id = "grp-" + UUID.randomUUID();
        jdbc.update("INSERT INTO company_groups (id, code, name, description, headquarters_location, is_active) VALUES (?, ?, ?, ?, ?, TRUE)",
                id, cleanCode, name.trim(), description, hqLocation);
        return jdbc.queryForMap("SELECT * FROM company_groups WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listCompanyGroups() {
        return jdbc.queryForList("SELECT * FROM company_groups ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> createCompany(String groupId, String code, String name, String legalName,
                                             String taxId, String currency, String country, String primaryOfficeId) {
        String cleanCode = code.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM companies WHERE UPPER(code) = ?", Integer.class, cleanCode);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Company code already exists: " + cleanCode);
        String id = "cmp-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO companies (id, group_id, code, name, legal_name, tax_id, currency, country, primary_office_id, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, TRUE)
                """, id, blankToNull(groupId), cleanCode, name.trim(), legalName, taxId,
                currency != null ? currency : "INR", country != null ? country : "India", blankToNull(primaryOfficeId));
        return jdbc.queryForMap("SELECT * FROM companies WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listCompanies(String groupId) {
        if (groupId != null && !groupId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM companies WHERE group_id = ? ORDER BY name ASC", groupId);
        }
        return jdbc.queryForList("SELECT * FROM companies ORDER BY name ASC");
    }

    @Transactional
    public Map<String, Object> assignUserToCompany(String companyId, String userId, String roleInCompany, boolean primary) {
        Integer dup = jdbc.queryForObject(
                "SELECT COUNT(*) FROM company_user_assignments WHERE company_id = ? AND user_id = ?", Integer.class, companyId, userId);
        if (dup != null && dup > 0) throw new DuplicateResourceException("User is already assigned to this company.");
        String id = "cua-" + UUID.randomUUID();
        jdbc.update("INSERT INTO company_user_assignments (id, company_id, user_id, role_in_company, is_primary) VALUES (?, ?, ?, ?, ?)",
                id, companyId, userId, roleInCompany != null ? roleInCompany : "Member", primary);
        return jdbc.queryForMap("SELECT * FROM company_user_assignments WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getConsolidatedGroupReport(String groupId) {
        List<Map<String, Object>> companies = listCompanies(groupId);
        long totalEmps = 0;
        long totalUsers = 0;
        List<Map<String, Object>> breakdown = new ArrayList<>();
        for (Map<String, Object> c : companies) {
            String officeId = c.get("primary_office_id") != null ? String.valueOf(c.get("primary_office_id")) : null;
            long emps = officeId != null ? employeeRepository.countByOfficeId(officeId) : 0;
            long users = officeId != null ? userRepository.countByOfficeId(officeId) : 0;
            totalEmps += emps;
            totalUsers += users;
            Map<String, Object> row = new LinkedHashMap<>(c);
            row.put("employeeCount", emps);
            row.put("userCount", users);
            breakdown.add(row);
        }
        return Map.of(
                "groupId", groupId != null ? groupId : "ALL",
                "companyCount", companies.size(),
                "totalEmployees", totalEmps,
                "totalUsers", totalUsers,
                "companies", breakdown
        );
    }

    private BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v.max(BigDecimal.ZERO);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
