package com.oms.app.service;

import com.oms.app.dto.ActivityResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.model.Activity;
import com.oms.app.model.Office;
import com.oms.app.repository.ActivityRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ActivityService {

    private final ActivityRepository activityRepository;

    public ActivityService(ActivityRepository activityRepository) {
        this.activityRepository = activityRepository;
    }

    @Transactional
    public ActivityResponse log(String title, String subtitle, String actor, String category, String scope, Office office) {
        Activity activity = new Activity();
        activity.setTitle(title);
        activity.setSubtitle(subtitle);
        activity.setActor(actor != null && !actor.isBlank() ? actor : "System");
        activity.setCategory(category != null ? category.toLowerCase() : "system");
        activity.setScope(scope != null ? scope.toUpperCase() : "SUPER_ADMIN");
        activity.setOffice(office);
        return ActivityResponse.from(activityRepository.save(activity));
    }

    @Transactional(readOnly = true)
    public PagedResponse<ActivityResponse> getActivities(String scope, String officeId, int page, int size) {
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        String resolvedScope = (scope == null || scope.isBlank()) ? "SUPER_ADMIN" : scope.toUpperCase();
        if ("OFFICE".equals(resolvedScope) && officeId != null && !officeId.isBlank()) {
            return PagedResponse.from(activityRepository
                    .findByScopeAndOfficeIdOrderByCreatedAtDesc(resolvedScope, officeId, pageable)
                    .map(ActivityResponse::from));
        }
        return PagedResponse.from(activityRepository
                .findByScopeOrderByCreatedAtDesc(resolvedScope, pageable)
                .map(ActivityResponse::from));
    }
}
