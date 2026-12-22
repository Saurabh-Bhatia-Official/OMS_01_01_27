package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.DeskSupplyFacilityService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.format.annotation.DateTimeFormat;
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
public class DeskSupplyFacilityController {

    private final DeskSupplyFacilityService service;

    public DeskSupplyFacilityController(DeskSupplyFacilityService service) {
        this.service = service;
    }

    public record DeskReq(@NotBlank String officeId, @NotBlank String code, String zoneOrFloor, String resourceType, int capacity, String amenities) {}
    public record BookDeskReq(@NotBlank String deskId, @NotNull LocalDate bookingDate, @NotBlank String startTime, @NotBlank String endTime, String purpose) {}
    public record SupplyItemReq(@NotBlank String officeId, @NotBlank String sku, @NotBlank String name, @NotBlank String category, String unit, int quantityInStock, int reorderLevel, BigDecimal unitCost) {}
    public record SupplyRequestReq(@NotBlank String itemId, int quantity, String reason) {}
    public record RestockReq(int quantity, String notes) {}
    public record VendorReq(String officeId, @NotBlank String name, @NotBlank String serviceCategory, String contactPerson, String email, @NotBlank String phone, LocalDate contractEndDate, BigDecimal rating) {}
    public record FacilityMaintReq(@NotBlank String officeId, String vendorId, @NotBlank String title, @NotBlank String category, @NotBlank String locationDetail, String priority, String description, BigDecimal estimatedCost, LocalDate scheduledDate) {}

    // --- Module 30: Desks & Booking ---
    @GetMapping("/desks")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listDesks(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listDesks(officeId)));
    }

    @PostMapping("/desks")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createDesk(@Valid @RequestBody DeskReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Desk/Room created",
                service.createDesk(req.officeId(), req.code(), req.zoneOrFloor(), req.resourceType(), req.capacity(), req.amenities())));
    }

    @PostMapping("/desks/bookings")
    public ResponseEntity<ApiResponse<Map<String, Object>>> bookDesk(@Valid @RequestBody BookDeskReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Resource booked",
                service.bookDesk(auth.getName(), req.deskId(), req.bookingDate(), req.startTime(), req.endTime(), req.purpose())));
    }

    @GetMapping("/desks/bookings")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listBookings(
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        return ResponseEntity.ok(ApiResponse.ok(service.listDeskBookings(officeId, date)));
    }

    @PatchMapping("/desks/bookings/{bookingId}/cancel")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancelBooking(@PathVariable String bookingId) {
        return ResponseEntity.ok(ApiResponse.ok("Booking cancelled", service.cancelDeskBooking(bookingId)));
    }

    // --- Module 31: Stationery & Pantry Supplies ---
    @GetMapping("/supplies")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listSupplies(
            @RequestParam(required = false) String officeId, @RequestParam(defaultValue = "false") boolean lowStockOnly) {
        return ResponseEntity.ok(ApiResponse.ok(service.listSupplies(officeId, lowStockOnly)));
    }

    @PostMapping("/supplies")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createSupply(@Valid @RequestBody SupplyItemReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Supply item added",
                service.createSupplyItem(req.officeId(), req.sku(), req.name(), req.category(),
                        req.unit(), req.quantityInStock(), req.reorderLevel(), req.unitCost())));
    }

    @PostMapping("/supplies/requests")
    public ResponseEntity<ApiResponse<Map<String, Object>>> requestSupply(@Valid @RequestBody SupplyRequestReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Supply request submitted",
                service.requestSupply(auth.getName(), req.itemId(), req.quantity(), req.reason())));
    }

    @PostMapping("/supplies/requests/{id}/issue")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> issueRequest(@PathVariable String id, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Supply issued", service.issueSupplyRequest(id, auth.getName())));
    }

    @PostMapping("/supplies/{itemId}/restock")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> restock(
            @PathVariable String itemId, @RequestBody RestockReq req, Authentication auth) {
        return ResponseEntity.ok(ApiResponse.ok("Supply restocked", service.restockSupply(itemId, req.quantity(), auth.getName(), req.notes())));
    }

    // --- Module 32: Facility Maintenance & Vendors ---
    @GetMapping("/facilities/vendors")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listVendors(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listVendors(officeId)));
    }

    @PostMapping("/facilities/vendors")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createVendor(@Valid @RequestBody VendorReq req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Vendor registered",
                service.createVendor(req.officeId(), req.name(), req.serviceCategory(), req.contactPerson(),
                        req.email(), req.phone(), req.contractEndDate(), req.rating())));
    }

    @GetMapping("/facilities/maintenance")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listMaint(@RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.listMaintenanceRequests(officeId)));
    }

    @PostMapping("/facilities/maintenance")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createMaint(@Valid @RequestBody FacilityMaintReq req, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok("Maintenance request submitted",
                service.createMaintenanceRequest(auth.getName(), req.officeId(), req.vendorId(), req.title(),
                        req.category(), req.locationDetail(), req.priority(), req.description(), req.estimatedCost(), req.scheduledDate())));
    }

    @PatchMapping("/facilities/maintenance/{id}/status")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateMaint(@PathVariable String id, @RequestBody Map<String, Object> body) {
        BigDecimal actual = body.get("actualCost") != null ? new BigDecimal(body.get("actualCost").toString()) : null;
        return ResponseEntity.ok(ApiResponse.ok("Maintenance request updated",
                service.updateMaintenanceStatus(id, String.valueOf(body.getOrDefault("status", "In Progress")),
                        actual, body.get("vendorId") != null ? String.valueOf(body.get("vendorId")) : null)));
    }
}
