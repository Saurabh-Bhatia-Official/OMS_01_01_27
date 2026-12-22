package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

@Service
public class AssetHelpdeskVisitorService {

    private final JdbcTemplate jdbc;

    public AssetHelpdeskVisitorService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // --- Module 27: Office Asset & IT Inventory Tracking ---
    @Transactional(readOnly = true)
    public List<Map<String, Object>> listAssets(String officeId, String status) {
        if (officeId != null && !officeId.isBlank() && status != null && !status.isBlank()) {
            return jdbc.queryForList("SELECT * FROM office_assets WHERE office_id = ? AND LOWER(status) = LOWER(?) ORDER BY created_at DESC", officeId, status);
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM office_assets WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM office_assets ORDER BY created_at DESC");
    }

    @Transactional
    public Map<String, Object> createAsset(String officeId, String assetTag, String serialNumber, String name,
                                           String category, String brand, String model, LocalDate purchaseDate,
                                           BigDecimal purchaseCost, LocalDate warrantyExpiry, String notes) {
        String cleanTag = assetTag.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM office_assets WHERE UPPER(asset_tag) = ?", Integer.class, cleanTag);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Asset tag already exists: " + cleanTag);
        String id = "ast-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO office_assets (id, office_id, asset_tag, serial_number, name, category, brand, model,
                    purchase_date, purchase_cost, warranty_expiry, status, notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Available', ?)
                """, id, officeId, cleanTag, blankToNull(serialNumber), name.trim(), category.trim(),
                brand, model, purchaseDate, purchaseCost, warrantyExpiry, notes);
        return jdbc.queryForMap("SELECT * FROM office_assets WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> assignAsset(String assetId, String employeeId, String notes, String actor) {
        Map<String, Object> asset = getAsset(assetId);
        if (!"Available".equalsIgnoreCase(String.valueOf(asset.get("status")))) {
            throw new BadRequestException("Asset is not available for assignment (current status: " + asset.get("status") + ").");
        }
        String asgnId = "asg-" + UUID.randomUUID();
        jdbc.update("INSERT INTO asset_assignments (id, asset_id, employee_id, assigned_by, condition_notes) VALUES (?, ?, ?, ?, ?)",
                asgnId, assetId, employeeId, actor, notes);
        jdbc.update("UPDATE office_assets SET status = 'Assigned', assigned_employee_id = ?, updated_at = NOW() WHERE id = ?", employeeId, assetId);
        return getAsset(assetId);
    }

    @Transactional
    public Map<String, Object> returnAsset(String assetId, String conditionNotes) {
        getAsset(assetId);
        jdbc.update("UPDATE asset_assignments SET returned_at = NOW(), condition_notes = COALESCE(?, condition_notes) WHERE asset_id = ? AND returned_at IS NULL",
                conditionNotes, assetId);
        jdbc.update("UPDATE office_assets SET status = 'Available', assigned_employee_id = NULL, updated_at = NOW() WHERE id = ?", assetId);
        return getAsset(assetId);
    }

    @Transactional
    public Map<String, Object> addAssetMaintenance(String assetId, String issueSummary, String vendorName, LocalDate serviceDate, BigDecimal cost, String notes) {
        getAsset(assetId);
        String id = "amnt-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO asset_maintenance (id, asset_id, issue_summary, vendor_name, service_date, cost, status, notes)
                VALUES (?, ?, ?, ?, ?, ?, 'Scheduled', ?)
                """, id, assetId, issueSummary.trim(), vendorName, serviceDate, cost != null ? cost : BigDecimal.ZERO, notes);
        jdbc.update("UPDATE office_assets SET status = 'Maintenance', updated_at = NOW() WHERE id = ?", assetId);
        return jdbc.queryForMap("SELECT * FROM asset_maintenance WHERE id = ?", id);
    }

    private Map<String, Object> getAsset(String id) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM office_assets WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Asset not found: " + id);
        return rows.get(0);
    }

    // --- Module 28: Internal Helpdesk & IT Ticketing ---
    @Transactional
    public Map<String, Object> createTicket(String username, String officeId, String category, String priority, String subject, String description) {
        List<Map<String, Object>> users = jdbc.queryForList(
                "SELECT id, office_id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", username, username);
        if (users.isEmpty()) throw new ResourceNotFoundException("User not found: " + username);
        String userId = String.valueOf(users.get(0).get("id"));
        String resolvedOffice = (officeId != null && !officeId.isBlank()) ? officeId : (String) users.get(0).get("office_id");
        if (resolvedOffice == null) throw new BadRequestException("Office ID is required.");
        String id = "tkt-" + UUID.randomUUID();
        String ticketNum = "OMS-" + (System.currentTimeMillis() % 10000000L);
        jdbc.update("""
                INSERT INTO helpdesk_tickets (id, ticket_number, office_id, requester_user_id, category, priority, subject, description, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Open')
                """, id, ticketNum, resolvedOffice, userId, category.trim(),
                priority != null && !priority.isBlank() ? priority.trim() : "Medium",
                subject.trim(), description.trim());
        return jdbc.queryForMap("SELECT * FROM helpdesk_tickets WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listTickets(String officeId, String status) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM helpdesk_tickets WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        if (status != null && !status.isBlank()) {
            return jdbc.queryForList("SELECT * FROM helpdesk_tickets WHERE LOWER(status) = LOWER(?) ORDER BY created_at DESC", status);
        }
        return jdbc.queryForList("SELECT * FROM helpdesk_tickets ORDER BY created_at DESC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> updateTicket(String ticketId, String assignedToUserId, String status, String resolutionNotes) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM helpdesk_tickets WHERE id = ?", ticketId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Ticket not found: " + ticketId);
        String newStatus = status != null && !status.isBlank() ? status.trim() : String.valueOf(rows.get(0).get("status"));
        boolean resolved = "Resolved".equalsIgnoreCase(newStatus) || "Closed".equalsIgnoreCase(newStatus);
        jdbc.update("""
                UPDATE helpdesk_tickets
                SET assigned_to_user_id = COALESCE(?, assigned_to_user_id),
                    status = ?, resolution_notes = COALESCE(?, resolution_notes),
                    resolved_at = CASE WHEN ? THEN NOW() ELSE resolved_at END, updated_at = NOW()
                WHERE id = ?
                """, blankToNull(assignedToUserId), newStatus, resolutionNotes, resolved, ticketId);
        return jdbc.queryForMap("SELECT * FROM helpdesk_tickets WHERE id = ?", ticketId);
    }

    @Transactional
    public Map<String, Object> addTicketComment(String ticketId, String author, String body, boolean internal) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM helpdesk_tickets WHERE id = ?", ticketId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Ticket not found: " + ticketId);
        String id = "tcm-" + UUID.randomUUID();
        jdbc.update("INSERT INTO ticket_comments (id, ticket_id, author_username, body, is_internal) VALUES (?, ?, ?, ?, ?)",
                id, ticketId, author, body.trim(), internal);
        return jdbc.queryForMap("SELECT * FROM ticket_comments WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listTicketComments(String ticketId) {
        return jdbc.queryForList("SELECT * FROM ticket_comments WHERE ticket_id = ? ORDER BY created_at ASC", ticketId);
    }

    // --- Module 29: Visitor & Front-Desk Management ---
    @Transactional
    public Map<String, Object> checkInVisitor(String officeId, String visitorName, String company, String email,
                                              String phone, String purpose, String hostEmployeeId, String hostName, String badgeCode, String notes) {
        String id = "vis-" + UUID.randomUUID();
        String badge = (badgeCode != null && !badgeCode.isBlank()) ? badgeCode.trim().toUpperCase(Locale.ROOT)
                : "VIS-" + (1000 + new Random().nextInt(9000));
        jdbc.update("""
                INSERT INTO visitor_logs (id, office_id, visitor_name, company, email, phone, purpose, host_employee_id, host_name, badge_code, status, notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Checked In', ?)
                """, id, officeId, visitorName.trim(), company, email, phone.trim(), purpose.trim(),
                blankToNull(hostEmployeeId), hostName, badge, notes);
        return jdbc.queryForMap("SELECT * FROM visitor_logs WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> checkOutVisitor(String visitorId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM visitor_logs WHERE id = ?", visitorId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Visitor record not found: " + visitorId);
        if (rows.get(0).get("check_out_at") != null) throw new BadRequestException("Visitor has already checked out.");
        jdbc.update("UPDATE visitor_logs SET status = 'Checked Out', check_out_at = NOW() WHERE id = ?", visitorId);
        return jdbc.queryForMap("SELECT * FROM visitor_logs WHERE id = ?", visitorId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listVisitors(String officeId, boolean activeOnly) {
        if (officeId != null && !officeId.isBlank() && activeOnly) {
            return jdbc.queryForList("SELECT * FROM visitor_logs WHERE office_id = ? AND status = 'Checked In' ORDER BY check_in_at DESC", officeId);
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM visitor_logs WHERE office_id = ? ORDER BY check_in_at DESC LIMIT 200", officeId);
        }
        return jdbc.queryForList("SELECT * FROM visitor_logs ORDER BY check_in_at DESC LIMIT 200");
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
