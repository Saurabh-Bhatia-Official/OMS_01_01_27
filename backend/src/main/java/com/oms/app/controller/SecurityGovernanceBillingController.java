package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.SecurityGovernanceBillingService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class SecurityGovernanceBillingController {

    private final SecurityGovernanceBillingService service;

    public SecurityGovernanceBillingController(SecurityGovernanceBillingService service) {
        this.service = service;
    }

    public record SecurityPolicyReq(String officeId, int minPasswordLength, boolean requireSpecialChar, int passwordExpiryDays,
                                    int maxLoginAttempts, int lockoutMinutes, int sessionTimeoutMinutes, boolean mfaRequired, String ipAllowlist) {}
    public record SsoReq(@NotBlank String name, @NotBlank String providerType, String issuerUrl, String clientId, String callbackUrl, String domainRestriction, boolean enabled) {}
    public record ForecastReq(@NotBlank String officeId, @NotBlank String department, @NotNull LocalDate forecastDate, String shiftName, int requiredHeadcount, String notes) {}
    public record PlanReq(@NotBlank String planCode, @NotBlank String name, BigDecimal monthlyPrice, BigDecimal annualPrice, String currency, int maxSeats, int maxOffices, String modulesIncluded) {}
    public record SubscribeReq(@NotBlank String planId, @NotBlank String organizationName, String billingCycle, int seatsPurchased, String paymentProvider) {}
    public record GroupReq(@NotBlank String code, @NotBlank String name, String description, String headquartersLocation) {}
    public record CompanyReq(String groupId, @NotBlank String code, @NotBlank String name, String legalName, String taxId, String currency, String country, String primaryOfficeId) {}
    public record CompanyUserReq(@NotBlank String userId, String roleInCompany, boolean primary) {}

    // --- Module 45: Enterprise Security & SSO ---
    @GetMapping("/security/policy")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getPolicy(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getSecurityPolicy(officeId)));
    }

    @PutMapping("/security/policy")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updatePolicy(@RequestBody SecurityPolicyReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Security policy updated",
                service.updateSecurityPolicy(req.officeId(), req.minPasswordLength(), req.requireSpecialChar(),
                        req.passwordExpiryDays(), req.maxLoginAttempts(), req.lockoutMinutes(),
                        req.sessionTimeoutMinutes(), req.mfaRequired(), req.ipAllowlist(), auth.getName())));
    }

    @GetMapping("/security/sso")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSso() {
        return ResponseEntity.ok(ApiResponse.ok(service.listSsoProviders()));
    }

    @PostMapping("/security/sso")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createSso(@Valid @RequestBody SsoReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("SSO provider saved (credentials required for live login)",
                service.createSsoProvider(req.name(), req.providerType(), req.issuerUrl(), req.clientId(),
                        req.callbackUrl(), req.domainRestriction(), req.enabled(), auth.getName())));
    }

    @GetMapping("/security/overview")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> securityOverview() {
        return ResponseEntity.ok(ApiResponse.ok(service.getSecurityOverview()));
    }

    @PutMapping("/security/sso/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateSso(
            @PathVariable String id, @Valid @RequestBody SsoReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("SSO provider updated",
                service.updateSsoProvider(id, req.name(), req.providerType(), req.issuerUrl(), req.clientId(),
                        req.callbackUrl(), req.domainRestriction(), req.enabled(), auth.getName())));
    }

    @DeleteMapping("/security/sso/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteSso(@PathVariable String id, Authentication auth) {
        service.deleteSsoProvider(id, auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("SSO provider deleted", null));
    }

    @DeleteMapping("/security/users/{userId}/sessions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Integer>>> revokeAllSessions(@PathVariable String userId, Authentication auth) {
        int count = service.revokeAllUserSessions(userId, auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("All user sessions revoked", Map.of("revokedCount", count)));
    }

    @GetMapping("/security/sessions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSessions(@RequestParam(required = false) String userId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listUserSessions(userId)));
    }

    @DeleteMapping("/security/sessions/{sessionId}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> revokeSession(@PathVariable String sessionId, Authentication auth) {
        service.revokeSession(sessionId, auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("Session revoked", null));
    }

    @GetMapping("/security/login-attempts")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listAttempts(@RequestParam(required = false) String username) {
        return ResponseEntity.ok(ApiResponse.ok(service.listLoginAttempts(username)));
    }

    // --- Module 48: Workforce Capacity Forecasting ---
    @PostMapping("/forecasting")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createForecast(@Valid @RequestBody ForecastReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Forecast generated",
                service.createForecast(req.officeId(), req.department(), req.forecastDate(),
                        req.shiftName(), req.requiredHeadcount(), req.notes(), auth.getName())));
    }

    @GetMapping("/forecasting")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listForecasts(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listForecasts(officeId)));
    }

    @GetMapping("/forecasting/summary")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> capacitySummary(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getCapacitySummary(officeId)));
    }

    // --- Module 49: Subscription, Licensing & Seat Billing ---
    @GetMapping("/billing/plans")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listPlans() {
        return ResponseEntity.ok(ApiResponse.ok(service.listPlans()));
    }

    @PostMapping("/billing/plans")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createPlan(@Valid @RequestBody PlanReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Subscription plan created",
                service.createPlan(req.planCode(), req.name(), req.monthlyPrice(), req.annualPrice(),
                        req.currency(), req.maxSeats(), req.maxOffices(), req.modulesIncluded())));
    }

    @PostMapping("/billing/subscriptions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> subscribe(@Valid @RequestBody SubscribeReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Subscription created (payment gateway credentials required to charge)",
                service.activateSubscription(req.planId(), req.organizationName(), req.billingCycle(), req.seatsPurchased(), req.paymentProvider())));
    }

    @GetMapping("/billing/subscriptions")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSubscriptions() {
        return ResponseEntity.ok(ApiResponse.ok(service.listSubscriptions()));
    }

    @PutMapping("/billing/plans/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updatePlan(@PathVariable String id, @RequestBody Map<String, Object> body) {
        return ResponseEntity.ok(ApiResponse.ok("Plan updated",
                service.updatePlan(id,
                        String.valueOf(body.getOrDefault("name", "Plan")),
                        body.get("monthlyPrice") != null ? new BigDecimal(body.get("monthlyPrice").toString()) : BigDecimal.ZERO,
                        body.get("annualPrice") != null ? new BigDecimal(body.get("annualPrice").toString()) : BigDecimal.ZERO,
                        body.get("currency") != null ? String.valueOf(body.get("currency")) : "INR",
                        body.get("maxSeats") instanceof Number n ? n.intValue() : 25,
                        body.get("maxOffices") instanceof Number n ? n.intValue() : 1,
                        body.get("modulesIncluded") != null ? String.valueOf(body.get("modulesIncluded")) : "01-15",
                        !Boolean.FALSE.equals(body.get("active")))));
    }

    @PostMapping("/billing/subscriptions/{id}/change-plan")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> changePlan(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Subscription plan updated",
                service.changeSubscriptionPlan(id, body.get("planId"), body.get("billingCycle"), auth.getName())));
    }

    @PostMapping("/billing/subscriptions/{id}/renew")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> renewSub(@PathVariable String id, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Subscription renewed", service.renewSubscription(id, auth.getName())));
    }

    @PostMapping("/billing/subscriptions/{id}/cancel")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancelSub(
            @PathVariable String id, @RequestBody(required = false) Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Subscription cancelled",
                service.cancelSubscription(id, body != null ? body.get("reason") : "Admin requested", auth.getName())));
    }

    @GetMapping("/billing/invoices")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listInvoices() {
        return ResponseEntity.ok(ApiResponse.ok(service.listAllInvoices()));
    }

    @PostMapping("/billing/invoices/{id}/mark-paid")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> markPaid(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Invoice marked paid",
                service.markInvoicePaid(id, body.getOrDefault("paymentReference", ""), body.get("paymentMethodLabel"), auth.getName())));
    }

    @GetMapping("/billing/seat-usage")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> seatUsage() {
        return ResponseEntity.ok(ApiResponse.ok(service.getSeatUsageReport()));
    }

    @GetMapping("/billing/feature-access")
    public ResponseEntity<ApiResponse<Map<String, Object>>> featureAccess(@RequestParam String module) {
        return ResponseEntity.ok(ApiResponse.ok(service.checkFeatureAccess(module)));
    }

    @GetMapping("/billing/subscriptions/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSubscription(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(service.getSubscriptionSummary(id)));
    }

    // --- Module 50: Multi-Company & Group Governance ---
    @GetMapping("/governance/groups")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listGroups() {
        return ResponseEntity.ok(ApiResponse.ok(service.listCompanyGroups()));
    }

    @PostMapping("/governance/groups")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createGroup(@Valid @RequestBody GroupReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Company group created",
                service.createCompanyGroup(req.code(), req.name(), req.description(), req.headquartersLocation())));
    }

    @GetMapping("/governance/companies")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listCompanies(@RequestParam(required = false) String groupId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listCompanies(groupId)));
    }

    @PostMapping("/governance/companies")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createCompany(@Valid @RequestBody CompanyReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Company created",
                service.createCompany(req.groupId(), req.code(), req.name(), req.legalName(),
                        req.taxId(), req.currency(), req.country(), req.primaryOfficeId())));
    }

    @PostMapping("/governance/companies/{companyId}/users")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> assignUser(
            @PathVariable String companyId, @Valid @RequestBody CompanyUserReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("User assigned to company",
                service.assignUserToCompany(companyId, req.userId(), req.roleInCompany(), req.primary())));
    }

    @GetMapping("/governance/consolidated-report")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> consolidatedReport(@RequestParam(required = false) String groupId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getConsolidatedGroupReport(groupId)));
    }
}
