package com.oms.app.dto;

import com.oms.app.model.Activity;

import java.time.Instant;

public record ActivityResponse(
        String id,
        String title,
        String subtitle,
        String actor,
        String category,
        String scope,
        String officeId,
        Instant timestamp
) {
    public static ActivityResponse from(Activity activity) {
        return new ActivityResponse(
                activity.getId(),
                activity.getTitle(),
                activity.getSubtitle(),
                activity.getActor(),
                activity.getCategory(),
                activity.getScope(),
                activity.getOffice() != null ? activity.getOffice().getId() : null,
                activity.getCreatedAt()
        );
    }
}
