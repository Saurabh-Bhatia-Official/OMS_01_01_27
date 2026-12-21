package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.service.SpecializedModuleService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/partial-modules")
public class SpecializedModuleController {
    private final SpecializedModuleService service;

    public SpecializedModuleController(SpecializedModuleService service) {
        this.service = service;
    }

    @GetMapping("/{module}")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> list(
            @PathVariable String module,
            @RequestParam(required = false) String officeId,
            @RequestParam(required = false) String userId,
            Authentication authentication) {
        return ResponseEntity.ok(ApiResponse.ok(
                service.list(module, officeId, userId)));
    }

    @PostMapping("/{module}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(
            @PathVariable String module,
            @RequestBody Map<String, Object> body) {
        return ResponseEntity.ok(ApiResponse.ok("Record created", service.create(module, body)));
    }

    @PutMapping("/{module}/{id}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> update(
            @PathVariable String module,
            @PathVariable String id,
            @RequestBody Map<String, Object> body) {
        return ResponseEntity.ok(ApiResponse.ok("Record updated", service.update(module, id, body)));
    }

    @DeleteMapping("/{module}/{id}")
    public ResponseEntity<ApiResponse<Void>> delete(
            @PathVariable String module,
            @PathVariable String id) {
        service.delete(module, id);
        return ResponseEntity.ok(ApiResponse.ok("Record deleted", null));
    }

    @PostMapping("/sessions/{id}/revoke")
    public ResponseEntity<ApiResponse<Map<String, Object>>> revoke(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok("Session revoked", service.revokeSession(id)));
    }
}
