package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.PayrollExpenseService;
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
public class PayrollExpenseController {

    private final PayrollExpenseService service;

    public PayrollExpenseController(PayrollExpenseService service) {
        this.service = service;
    }

    public record SalaryReq(@NotBlank String employeeId, @NotBlank String officeId, String currency,
                            @NotNull BigDecimal basicSalary, BigDecimal hra, BigDecimal specialAllowance,
                            BigDecimal transportAllowance, BigDecimal pfDeduction, BigDecimal taxDeduction,
                            BigDecimal otherDeductions, @NotNull LocalDate effectiveFrom) {}
    public record PayrollRunReq(@NotBlank String officeId, @NotBlank String payrollMonth, String statutoryRuleId, BigDecimal bonusAmount) {}
    public record StatutoryRuleReq(String id, String officeId, @NotBlank String jurisdiction, @NotBlank String ruleName,
                                   BigDecimal pfRatePercent, BigDecimal professionalTaxFlat, BigDecimal taxRatePercent,
                                   BigDecimal overtimeHourlyRate, Integer standardWorkDays) {}
    public record ExpenseReq(String officeId, @NotBlank String category, @NotBlank String title, String description,
                             @NotNull BigDecimal amount, String currency, @NotNull LocalDate expenseDate, String receiptUrl) {}

    // --- Module 25: Payroll ---
    @GetMapping("/payroll/statutory-rules")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listStatutoryRules(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listStatutoryRules(officeId)));
    }

    @PutMapping("/payroll/statutory-rules")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> upsertStatutoryRule(@Valid @RequestBody StatutoryRuleReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Statutory rule saved",
                service.upsertStatutoryRule(req.id(), req.officeId(), req.jurisdiction(), req.ruleName(),
                        req.pfRatePercent(), req.professionalTaxFlat(), req.taxRatePercent(),
                        req.overtimeHourlyRate(), req.standardWorkDays(), auth.getName())));
    }

    @DeleteMapping("/payroll/statutory-rules/{id}")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Void>> deleteStatutoryRule(@PathVariable String id, Authentication auth) {
        service.deleteStatutoryRule(id, auth.getName());
        return ResponseEntity.ok(ApiResponse.ok("Statutory rule deactivated", null));
    }

    @GetMapping("/payroll/structures")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listStructures(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSalaryStructures(officeId)));
    }

    @PutMapping("/payroll/structures")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> upsertStructure(@Valid @RequestBody SalaryReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Salary structure saved",
                service.upsertSalaryStructure(req.employeeId(), req.officeId(), req.currency(),
                        req.basicSalary(), req.hra(), req.specialAllowance(), req.transportAllowance(),
                        req.pfDeduction(), req.taxDeduction(), req.otherDeductions(), req.effectiveFrom(), auth.getName())));
    }

    @GetMapping("/payroll/runs")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listRuns(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listPayrollRuns(officeId)));
    }

    @PostMapping("/payroll/runs")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> runPayroll(@Valid @RequestBody PayrollRunReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Payroll generated",
                service.runPayroll(req.officeId(), req.payrollMonth(), req.statutoryRuleId(), req.bonusAmount(), auth.getName())));
    }

    @PostMapping("/payroll/runs/{runId}/finalize")
    @PreAuthorize("hasRole('SUPER_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> finalizeRun(@PathVariable String runId, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Payroll finalized", service.finalizePayrollRun(runId, auth.getName())));
    }

    @GetMapping("/payroll/payslips")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listPayslips(
            @RequestParam(required = false) String payrollRunId, @RequestParam(required = false) String employeeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listPayslips(payrollRunId, employeeId)));
    }

    // --- Module 26: Expenses ---
    @PostMapping("/expenses")
    public ResponseEntity<ApiResponse<Map<String, Object>>> submitExpense(@Valid @RequestBody ExpenseReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Expense claim submitted",
                service.submitExpense(auth.getName(), req.officeId(), req.category(), req.title(),
                        req.description(), req.amount(), req.currency(), req.expenseDate(), req.receiptUrl())));
    }

    @GetMapping("/expenses")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listExpenses(
            @RequestParam(defaultValue = "false") boolean all,
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String status,
            Authentication auth) {
        boolean includeAll = all && auth.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().contains("ADMIN") || a.getAuthority().contains("MANAGER"));
        return ResponseEntity.ok(ApiResponse.ok(service.listExpenses(auth.getName(), includeAll, officeId, status)));
    }

    @PatchMapping("/expenses/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reviewExpense(
            @PathVariable String id, @RequestBody Map<String, String> body, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Expense updated",
                service.reviewExpense(id, body.getOrDefault("status", "Approved"),
                        body.get("remarks"), body.get("paymentReference"), auth.getName())));
    }

    @GetMapping("/expenses/summary")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSummary(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.getExpenseSummary(officeId)));
    }
}
