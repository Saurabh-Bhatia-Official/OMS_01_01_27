package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleDtos.BackupRestoreResultDto;
import com.oms.app.dto.ModuleDtos.SystemBackupDto;
import com.oms.app.model.UptimeCheck;
import com.oms.app.service.SystemBackupService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/backups")
@PreAuthorize("hasRole('SUPER_ADMIN')")
public class SystemBackupController {

    private final SystemBackupService backupService;

    public SystemBackupController(SystemBackupService backupService) {
        this.backupService = backupService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<SystemBackupDto>>> listBackups() {
        return ResponseEntity.ok(ApiResponse.ok(backupService.listBackups()));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<SystemBackupDto>> createBackup(Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Backup snapshot created", backupService.createBackup("MANUAL", authentication.getName())));
    }

    @GetMapping("/{id}/verify")
    public ResponseEntity<ApiResponse<Map<String, Object>>> verifyIntegrity(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(backupService.verifyBackupIntegrity(id)));
    }

    @PostMapping("/{id}/restore")
    public ResponseEntity<ApiResponse<BackupRestoreResultDto>> restoreBackup(
            @PathVariable String id,
            @RequestParam(defaultValue = "false") boolean confirmRestore,
            Authentication authentication) {
        if (!confirmRestore) {
            throw new com.oms.app.exception.BadRequestException(
                    "Explicit administrator confirmation is required (pass confirmRestore=true) before restoring a backup.");
        }
        return ResponseEntity.ok(ApiResponse.ok(
                "Point-in-time snapshot restored",
                backupService.restoreBackup(id, authentication.getName())));
    }

    @GetMapping("/sla-config")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSlaConfig() {
        return ResponseEntity.ok(ApiResponse.ok(backupService.getSlaConfig()));
    }

    @PutMapping("/sla-config")
    public ResponseEntity<ApiResponse<Map<String, Object>>> updateSlaConfig(
            @RequestBody Map<String, Object> body, Authentication auth) {
        double target = body.get("targetUptimePercent") instanceof Number n ? n.doubleValue() : 99.5;
        int interval = body.get("checkIntervalSeconds") instanceof Number n ? n.intValue() : 300;
        String provider = body.get("storageProvider") != null ? String.valueOf(body.get("storageProvider")) : "POSTGRES_SNAPSHOT";
        String bucket = body.get("storageBucket") != null ? String.valueOf(body.get("storageBucket")) : null;
        int retention = body.get("retentionDays") instanceof Number n ? n.intValue() : 30;
        boolean autoBackup = !Boolean.FALSE.equals(body.get("autoBackupEnabled"));
        boolean alertDown = !Boolean.FALSE.equals(body.get("alertOnDowntime"));
        return ResponseEntity.ok(ApiResponse.ok("SLA configuration updated",
                backupService.updateSlaConfig(target, interval, provider, bucket, retention, autoBackup, alertDown, auth.getName())));
    }

    @GetMapping("/uptime/downtime")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> downtimeHistory() {
        return ResponseEntity.ok(ApiResponse.ok(backupService.getDowntimeHistory()));
    }

    @GetMapping("/health-report")
    public ResponseEntity<ApiResponse<Map<String, Object>>> healthReport(@RequestParam(defaultValue = "30") int days) {
        return ResponseEntity.ok(ApiResponse.ok(backupService.getHealthReport(days)));
    }

    @DeleteMapping("/purge")
    public ResponseEntity<ApiResponse<Map<String, Long>>> purgeExpired(
            @RequestParam(defaultValue = "30") int retentionDays) {
        long purged = backupService.purgeExpired(retentionDays);
        return ResponseEntity.ok(ApiResponse.ok("Retention policy applied", Map.of("purgedCount", purged)));
    }

    @PostMapping("/uptime/check")
    public ResponseEntity<ApiResponse<UptimeCheck>> runUptimeCheck(
            @RequestParam(defaultValue = "DATABASE") String component) {
        return ResponseEntity.ok(ApiResponse.ok("Health check recorded", backupService.recordUptimeCheck(component)));
    }

    @GetMapping("/uptime/sla")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getSlaReport(
            @RequestParam(defaultValue = "30") int days) {
        return ResponseEntity.ok(ApiResponse.ok(backupService.getUptimeSlaReport(days)));
    }
}
