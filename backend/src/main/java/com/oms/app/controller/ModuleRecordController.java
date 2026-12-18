package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.ModuleRecordDtos.*;
import com.oms.app.service.ModuleRecordService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/module-records")
public class ModuleRecordController {
    private final ModuleRecordService service;

    public ModuleRecordController(ModuleRecordService service) {
        this.service = service;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<ModuleRecordDto>>> list(
            @RequestParam String moduleKey,
            @RequestParam(required = false) String officeId) {
        return ResponseEntity.ok(ApiResponse.ok(service.list(moduleKey, officeId)));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<ModuleRecordDto>> create(
            @Valid @RequestBody ModuleRecordRequest request,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        return ResponseEntity.ok(ApiResponse.ok("Record created", service.create(request, actor)));
    }

    @PutMapping("/{id}")
    public ResponseEntity<ApiResponse<ModuleRecordDto>> update(
            @PathVariable String id,
            @Valid @RequestBody ModuleRecordRequest request) {
        return ResponseEntity.ok(ApiResponse.ok("Record updated", service.update(id, request)));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String id) {
        service.delete(id);
        return ResponseEntity.ok(ApiResponse.ok("Record deleted", null));
    }
}
