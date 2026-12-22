package com.oms.app.controller;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.ActivityService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/activities")
public class ActivityController {

    private final ActivityService activityService;

    public ActivityController(ActivityService activityService) {
        this.activityService = activityService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<PagedResponse<ActivityResponse>>> listActivities(
            @RequestParam(defaultValue = "SUPER_ADMIN") String scope,
            @RequestParam(required = false) String officeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(ApiResponse.ok(activityService.getActivities(scope, officeId, page, size)));
    }
}
