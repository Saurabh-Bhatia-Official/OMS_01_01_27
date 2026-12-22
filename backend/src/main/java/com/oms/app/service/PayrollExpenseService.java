package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.*;

@Service
public class PayrollExpenseService {

    private final JdbcTemplate jdbc;
    private final AuditService auditService;

    public PayrollExpenseService(JdbcTemplate jdbc, AuditService auditService) {
        this.jdbc = jdbc;
        this.auditService = auditService;
    }

    // --- Module 25: Payroll Processing & Salary Structures ---
    @Transactional
    public Map<String, Object> upsertSalaryStructure(String employeeId, String officeId, String currency,
                                                     BigDecimal basic, BigDecimal hra, BigDecimal specialAllowance,
                                                     BigDecimal transportAllowance, BigDecimal pfDeduction,
                                                     BigDecimal taxDeduction, BigDecimal otherDeductions,
                                                     LocalDate effectiveFrom, String actor) {
        if (basic == null || basic.compareTo(BigDecimal.ZERO) < 0) {
            throw new BadRequestException("Basic salary must be non-negative.");
        }
        List<Map<String, Object>> existing = jdbc.queryForList("SELECT id FROM salary_structures WHERE employee_id = ?", employeeId);
        if (existing.isEmpty()) {
            String id = "sal-" + UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO salary_structures (id, employee_id, office_id, currency, basic_salary, hra,
                        special_allowance, transport_allowance, pf_deduction, tax_deduction, other_deductions, effective_from)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """, id, employeeId, officeId, currency != null ? currency : "INR",
                    nz(basic), nz(hra), nz(specialAllowance), nz(transportAllowance),
                    nz(pfDeduction), nz(taxDeduction), nz(otherDeductions), effectiveFrom);
        } else {
            jdbc.update("""
                    UPDATE salary_structures
                    SET office_id = ?, currency = ?, basic_salary = ?, hra = ?, special_allowance = ?,
                        transport_allowance = ?, pf_deduction = ?, tax_deduction = ?, other_deductions = ?,
                        effective_from = ?, updated_at = NOW()
                    WHERE employee_id = ?
                    """, officeId, currency != null ? currency : "INR",
                    nz(basic), nz(hra), nz(specialAllowance), nz(transportAllowance),
                    nz(pfDeduction), nz(taxDeduction), nz(otherDeductions), effectiveFrom, employeeId);
        }
        auditService.record(actor, "ADMIN", officeId, "PAYROLL", "UPSERT_SALARY",
                "SALARY_STRUCTURE", employeeId, "WARNING", "Updated salary structure for employee " + employeeId, null, String.valueOf(basic));
        return jdbc.queryForMap("SELECT * FROM salary_structures WHERE employee_id = ?", employeeId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSalaryStructures(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM salary_structures WHERE office_id = ? ORDER BY updated_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM salary_structures ORDER BY updated_at DESC");
    }

    @Transactional
    public Map<String, Object> runPayroll(String officeId, String payrollMonth, String actor) {
        if (!payrollMonth.matches("^\\d{4}-\\d{2}$")) {
            throw new BadRequestException("Payroll month must be in YYYY-MM format.");
        }
        Integer dup = jdbc.queryForObject(
                "SELECT COUNT(*) FROM payroll_runs WHERE office_id = ? AND payroll_month = ?", Integer.class, officeId, payrollMonth);
        if (dup != null && dup > 0) {
            throw new DuplicateResourceException("Payroll run already exists for " + payrollMonth + " in this office.");
        }
        List<Map<String, Object>> structures = jdbc.queryForList("SELECT * FROM salary_structures WHERE office_id = ?", officeId);
        if (structures.isEmpty()) {
            throw new BadRequestException("No salary structures configured for this office.");
        }

        String runId = "prn-" + UUID.randomUUID();
        jdbc.update("INSERT INTO payroll_runs (id, office_id, payroll_month, total_employees, total_gross, total_deductions, total_net, status, processed_by) VALUES (?, ?, ?, 0, 0, 0, 0, 'Processed', ?)",
                runId, officeId, payrollMonth, actor);

        BigDecimal totalGross = BigDecimal.ZERO;
        BigDecimal totalDed = BigDecimal.ZERO;
        BigDecimal totalNet = BigDecimal.ZERO;

        for (Map<String, Object> s : structures) {
            BigDecimal basic = toBd(s.get("basic_salary"));
            BigDecimal allowances = toBd(s.get("hra")).add(toBd(s.get("special_allowance"))).add(toBd(s.get("transport_allowance")));
            BigDecimal gross = basic.add(allowances);
            BigDecimal baseDed = toBd(s.get("pf_deduction")).add(toBd(s.get("tax_deduction"))).add(toBd(s.get("other_deductions")));
            BigDecimal net = gross.subtract(baseDed).max(BigDecimal.ZERO).setScale(2, RoundingMode.HALF_UP);

            String psId = "psl-" + UUID.randomUUID();
            jdbc.update("""
                    INSERT INTO payslips (id, payroll_run_id, employee_id, office_id, payroll_month,
                        basic_salary, allowances, gross_salary, deductions, net_salary, unpaid_leave_days, leave_deduction, status)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 0, 'Generated')
                    """, psId, runId, s.get("employee_id"), officeId, payrollMonth,
                    basic, allowances, gross, baseDed, net);

            totalGross = totalGross.add(gross);
            totalDed = totalDed.add(baseDed);
            totalNet = totalNet.add(net);
        }

        jdbc.update("UPDATE payroll_runs SET total_employees = ?, total_gross = ?, total_deductions = ?, total_net = ? WHERE id = ?",
                structures.size(), totalGross, totalDed, totalNet, runId);
        auditService.record(actor, "ADMIN", officeId, "PAYROLL", "RUN_PAYROLL",
                "PAYROLL_RUN", runId, "CRITICAL", "Generated payroll run " + payrollMonth + " for " + structures.size() + " employee(s)", null, String.valueOf(totalNet));
        return jdbc.queryForMap("SELECT * FROM payroll_runs WHERE id = ?", runId);
    }

    @Transactional
    public Map<String, Object> finalizePayrollRun(String runId, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM payroll_runs WHERE id = ?", runId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Payroll run not found: " + runId);
        jdbc.update("UPDATE payroll_runs SET status = 'Finalized', finalized_at = NOW(), processed_by = ? WHERE id = ?", actor, runId);
        jdbc.update("UPDATE payslips SET status = 'Issued' WHERE payroll_run_id = ?", runId);
        return jdbc.queryForMap("SELECT * FROM payroll_runs WHERE id = ?", runId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listPayrollRuns(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM payroll_runs WHERE office_id = ? ORDER BY payroll_month DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM payroll_runs ORDER BY payroll_month DESC");
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listPayslips(String payrollRunId, String employeeId) {
        if (payrollRunId != null && !payrollRunId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM payslips WHERE payroll_run_id = ? ORDER BY created_at DESC", payrollRunId);
        }
        if (employeeId != null && !employeeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM payslips WHERE employee_id = ? ORDER BY payroll_month DESC", employeeId);
        }
        return jdbc.queryForList("SELECT * FROM payslips ORDER BY payroll_month DESC LIMIT 100");
    }

    // --- Module 26: Employee Expense & Reimbursement ---
    @Transactional
    public Map<String, Object> submitExpense(String username, String officeId, String category, String title,
                                             String description, BigDecimal amount, String currency, LocalDate expenseDate, String receiptUrl) {
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new BadRequestException("Expense amount must be greater than zero.");
        }
        List<Map<String, Object>> users = jdbc.queryForList(
                "SELECT id, office_id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", username, username);
        if (users.isEmpty()) throw new ResourceNotFoundException("User not found: " + username);
        String userId = String.valueOf(users.get(0).get("id"));
        String resolvedOffice = (officeId != null && !officeId.isBlank()) ? officeId : (String) users.get(0).get("office_id");
        if (resolvedOffice == null) throw new BadRequestException("Office ID is required.");

        String id = "exp-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO expense_claims (id, user_id, office_id, category, title, description, amount, currency, expense_date, receipt_url, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Pending')
                """, id, userId, resolvedOffice, category.trim(), title.trim(), description,
                amount.setScale(2, RoundingMode.HALF_UP), currency != null ? currency : "INR", expenseDate, receiptUrl);
        return jdbc.queryForMap("SELECT * FROM expense_claims WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listExpenses(String username, boolean all, String officeId, String status) {
        if (!all) {
            return jdbc.queryForList("""
                    SELECT e.* FROM expense_claims e JOIN users u ON u.id = e.user_id
                    WHERE LOWER(u.username) = LOWER(?) OR LOWER(u.email) = LOWER(?)
                    ORDER BY e.created_at DESC
                    """, username, username);
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM expense_claims WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        if (status != null && !status.isBlank()) {
            return jdbc.queryForList("SELECT * FROM expense_claims WHERE LOWER(status) = LOWER(?) ORDER BY created_at DESC", status);
        }
        return jdbc.queryForList("SELECT * FROM expense_claims ORDER BY created_at DESC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> reviewExpense(String id, String status, String remarks, String paymentReference, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM expense_claims WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Expense claim not found: " + id);
        String norm = switch (status == null ? "" : status.trim().toLowerCase(Locale.ROOT)) {
            case "approved" -> "Approved";
            case "rejected" -> "Rejected";
            case "reimbursed", "paid" -> "Reimbursed";
            default -> "Pending";
        };
        if ("Reimbursed".equals(norm)) {
            jdbc.update("UPDATE expense_claims SET status = ?, reimbursed_at = NOW(), payment_reference = ?, reviewer_remarks = COALESCE(?, reviewer_remarks) WHERE id = ?",
                    norm, paymentReference, remarks, id);
        } else {
            jdbc.update("UPDATE expense_claims SET status = ?, reviewed_by = ?, reviewer_remarks = ?, reviewed_at = NOW() WHERE id = ?",
                    norm, actor, remarks, id);
        }
        return jdbc.queryForMap("SELECT * FROM expense_claims WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getExpenseSummary(String officeId) {
        String where = (officeId != null && !officeId.isBlank()) ? " WHERE office_id = ?" : "";
        Object[] args = (officeId != null && !officeId.isBlank()) ? new Object[]{officeId} : new Object[]{};
        return jdbc.queryForMap("""
                SELECT COUNT(*) AS total_claims,
                       COALESCE(SUM(CASE WHEN status = 'Pending' THEN amount ELSE 0 END), 0) AS pending_amount,
                       COALESCE(SUM(CASE WHEN status = 'Approved' THEN amount ELSE 0 END), 0) AS approved_amount,
                       COALESCE(SUM(CASE WHEN status = 'Reimbursed' THEN amount ELSE 0 END), 0) AS reimbursed_amount
                FROM expense_claims
                """ + where, args);
    }

    private BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v.max(BigDecimal.ZERO);
    }

    private BigDecimal toBd(Object o) {
        if (o == null) return BigDecimal.ZERO;
        if (o instanceof BigDecimal bd) return bd;
        return new BigDecimal(o.toString());
    }
}
