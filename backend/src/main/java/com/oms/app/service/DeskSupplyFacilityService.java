package com.oms.app.service;

import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.*;

@Service
public class DeskSupplyFacilityService {

    private final JdbcTemplate jdbc;

    public DeskSupplyFacilityService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // --- Module 30: Desk & Conference Room Booking ---
    @Transactional(readOnly = true)
    public List<Map<String, Object>> listDesks(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM workspace_desks WHERE office_id = ? AND is_active = TRUE ORDER BY code ASC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM workspace_desks WHERE is_active = TRUE ORDER BY code ASC");
    }

    @Transactional
    public Map<String, Object> createDesk(String officeId, String code, String zoneOrFloor, String resourceType, int capacity, String amenities) {
        String cleanCode = code.trim().toUpperCase(Locale.ROOT);
        Integer dup = jdbc.queryForObject("SELECT COUNT(*) FROM workspace_desks WHERE office_id = ? AND UPPER(code) = ?", Integer.class, officeId, cleanCode);
        if (dup != null && dup > 0) throw new DuplicateResourceException("Desk/Room code already exists in office: " + cleanCode);
        String id = "dsk-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO workspace_desks (id, office_id, code, zone_or_floor, resource_type, capacity, amenities, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?, TRUE)
                """, id, officeId, cleanCode, zoneOrFloor, resourceType != null ? resourceType.toUpperCase(Locale.ROOT) : "DESK",
                Math.max(1, capacity), amenities);
        return jdbc.queryForMap("SELECT * FROM workspace_desks WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> bookDesk(String username, String deskId, LocalDate bookingDate, String startTime, String endTime, String purpose) {
        LocalTime s = LocalTime.parse(startTime);
        LocalTime e = LocalTime.parse(endTime);
        if (!e.isAfter(s)) throw new BadRequestException("End time must be after start time.");
        List<Map<String, Object>> desks = jdbc.queryForList("SELECT * FROM workspace_desks WHERE id = ?", deskId);
        if (desks.isEmpty()) throw new ResourceNotFoundException("Desk/Room not found: " + deskId);
        String officeId = String.valueOf(desks.get(0).get("office_id"));

        List<Map<String, Object>> existing = jdbc.queryForList(
                "SELECT start_time, end_time FROM desk_bookings WHERE desk_id = ? AND booking_date = ? AND status = 'Confirmed'",
                deskId, bookingDate);
        for (Map<String, Object> b : existing) {
            LocalTime bs = LocalTime.parse(String.valueOf(b.get("start_time")));
            LocalTime be = LocalTime.parse(String.valueOf(b.get("end_time")));
            if (s.isBefore(be) && bs.isBefore(e)) {
                throw new DuplicateResourceException("Booking conflict: resource already reserved " + bs + " - " + be);
            }
        }
        String userId = jdbc.queryForObject(
                "SELECT id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", String.class, username, username);
        String id = "dbk-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO desk_bookings (id, desk_id, office_id, user_id, booking_date, start_time, end_time, purpose, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Confirmed')
                """, id, deskId, officeId, userId, bookingDate, startTime, endTime, purpose);
        return jdbc.queryForMap("SELECT * FROM desk_bookings WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listDeskBookings(String officeId, LocalDate date) {
        if (officeId != null && !officeId.isBlank() && date != null) {
            return jdbc.queryForList("SELECT * FROM desk_bookings WHERE office_id = ? AND booking_date = ? ORDER BY start_time ASC", officeId, date);
        }
        return jdbc.queryForList("SELECT * FROM desk_bookings ORDER BY booking_date DESC, start_time ASC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> cancelDeskBooking(String bookingId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM desk_bookings WHERE id = ?", bookingId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Booking not found: " + bookingId);
        jdbc.update("UPDATE desk_bookings SET status = 'Cancelled' WHERE id = ?", bookingId);
        return jdbc.queryForMap("SELECT * FROM desk_bookings WHERE id = ?", bookingId);
    }

    // --- Module 31: Office Stationery & Pantry Supplies ---
    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSupplies(String officeId, boolean lowStockOnly) {
        if (lowStockOnly) {
            return jdbc.queryForList("SELECT * FROM supply_items WHERE quantity_in_stock <= reorder_level ORDER BY quantity_in_stock ASC");
        }
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM supply_items WHERE office_id = ? ORDER BY name ASC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM supply_items ORDER BY name ASC");
    }

    @Transactional
    public Map<String, Object> createSupplyItem(String officeId, String sku, String name, String category,
                                                String unit, int quantity, int reorderLevel, BigDecimal unitCost) {
        String id = "sup-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO supply_items (id, office_id, sku, name, category, unit, quantity_in_stock, reorder_level, unit_cost)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, officeId, sku.trim().toUpperCase(Locale.ROOT), name.trim(), category.trim(),
                unit != null ? unit : "pcs", Math.max(0, quantity), Math.max(0, reorderLevel),
                unitCost != null ? unitCost : BigDecimal.ZERO);
        return jdbc.queryForMap("SELECT * FROM supply_items WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> requestSupply(String username, String itemId, int quantity, String reason) {
        if (quantity <= 0) throw new BadRequestException("Requested quantity must be greater than zero.");
        List<Map<String, Object>> items = jdbc.queryForList("SELECT * FROM supply_items WHERE id = ?", itemId);
        if (items.isEmpty()) throw new ResourceNotFoundException("Supply item not found: " + itemId);
        String officeId = String.valueOf(items.get(0).get("office_id"));
        String userId = jdbc.queryForObject(
                "SELECT id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", String.class, username, username);
        String id = "srq-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO supply_requests (id, item_id, office_id, requested_by_user_id, quantity, reason, status)
                VALUES (?, ?, ?, ?, ?, ?, 'Pending')
                """, id, itemId, officeId, userId, quantity, reason);
        return jdbc.queryForMap("SELECT * FROM supply_requests WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> issueSupplyRequest(String requestId, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM supply_requests WHERE id = ?", requestId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Supply request not found: " + requestId);
        Map<String, Object> req = rows.get(0);
        if ("Issued".equalsIgnoreCase(String.valueOf(req.get("status")))) {
            throw new BadRequestException("Supply request has already been issued.");
        }
        String itemId = String.valueOf(req.get("item_id"));
        String officeId = String.valueOf(req.get("office_id"));
        int qty = ((Number) req.get("quantity")).intValue();
        int stock = jdbc.queryForObject("SELECT quantity_in_stock FROM supply_items WHERE id = ?", Integer.class, itemId);
        if (stock < qty) throw new BadRequestException("Insufficient stock. Available: " + stock);

        jdbc.update("UPDATE supply_items SET quantity_in_stock = quantity_in_stock - ?, updated_at = NOW() WHERE id = ?", qty, itemId);
        jdbc.update("UPDATE supply_requests SET status = 'Issued', reviewed_by = ?, issued_at = NOW() WHERE id = ?", actor, requestId);
        jdbc.update("INSERT INTO supply_transactions (id, item_id, office_id, transaction_type, quantity, actor_username, notes) VALUES (?, ?, ?, 'ISSUE', ?, ?, ?)",
                "stx-" + UUID.randomUUID(), itemId, officeId, qty, actor, "Issued request " + requestId);
        return jdbc.queryForMap("SELECT * FROM supply_requests WHERE id = ?", requestId);
    }

    @Transactional
    public Map<String, Object> restockSupply(String itemId, int quantity, String actor, String notes) {
        if (quantity <= 0) throw new BadRequestException("Restock quantity must be positive.");
        List<Map<String, Object>> items = jdbc.queryForList("SELECT office_id FROM supply_items WHERE id = ?", itemId);
        if (items.isEmpty()) throw new ResourceNotFoundException("Supply item not found: " + itemId);
        String officeId = String.valueOf(items.get(0).get("office_id"));
        jdbc.update("UPDATE supply_items SET quantity_in_stock = quantity_in_stock + ?, updated_at = NOW() WHERE id = ?", quantity, itemId);
        jdbc.update("INSERT INTO supply_transactions (id, item_id, office_id, transaction_type, quantity, actor_username, notes) VALUES (?, ?, ?, 'RESTOCK', ?, ?, ?)",
                "stx-" + UUID.randomUUID(), itemId, officeId, quantity, actor, notes);
        return jdbc.queryForMap("SELECT * FROM supply_items WHERE id = ?", itemId);
    }

    // --- Module 32: Facility Maintenance & Vendor Logs ---
    @Transactional(readOnly = true)
    public List<Map<String, Object>> listVendors(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM facility_vendors WHERE office_id IS NULL OR office_id = ? ORDER BY name ASC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM facility_vendors ORDER BY name ASC");
    }

    @Transactional
    public Map<String, Object> createVendor(String officeId, String name, String serviceCategory, String contactPerson,
                                            String email, String phone, LocalDate contractEndDate, BigDecimal rating) {
        String id = "vnd-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO facility_vendors (id, office_id, name, service_category, contact_person, email, phone, contract_end_date, rating, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, TRUE)
                """, id, blankToNull(officeId), name.trim(), serviceCategory.trim(), contactPerson, email, phone.trim(), contractEndDate, rating);
        return jdbc.queryForMap("SELECT * FROM facility_vendors WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> createMaintenanceRequest(String username, String officeId, String vendorId, String title,
                                                        String category, String locationDetail, String priority,
                                                        String description, BigDecimal estimatedCost, LocalDate scheduledDate) {
        String userId = jdbc.queryForObject(
                "SELECT id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", String.class, username, username);
        String id = "fmnt-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO maintenance_requests (id, office_id, vendor_id, reported_by_user_id, title, category, location_detail,
                    priority, description, estimated_cost, actual_cost, status, scheduled_date)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 'Open', ?)
                """, id, officeId, blankToNull(vendorId), userId, title.trim(), category.trim(), locationDetail.trim(),
                priority != null ? priority : "Medium", description, estimatedCost != null ? estimatedCost : BigDecimal.ZERO, scheduledDate);
        return jdbc.queryForMap("SELECT * FROM maintenance_requests WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listMaintenanceRequests(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM maintenance_requests WHERE office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM maintenance_requests ORDER BY created_at DESC LIMIT 200");
    }

    @Transactional
    public Map<String, Object> updateMaintenanceStatus(String id, String status, BigDecimal actualCost, String vendorId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id FROM maintenance_requests WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Maintenance request not found: " + id);
        boolean done = "Completed".equalsIgnoreCase(status);
        jdbc.update("""
                UPDATE maintenance_requests
                SET status = ?, actual_cost = COALESCE(?, actual_cost), vendor_id = COALESCE(?, vendor_id),
                    completed_at = CASE WHEN ? THEN NOW() ELSE completed_at END, updated_at = NOW()
                WHERE id = ?
                """, status.trim(), actualCost, blankToNull(vendorId), done, id);
        return jdbc.queryForMap("SELECT * FROM maintenance_requests WHERE id = ?", id);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
