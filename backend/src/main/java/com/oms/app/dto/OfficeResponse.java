package com.oms.app.dto;

import com.oms.app.model.Office;

import java.time.Instant;

public record OfficeResponse(
        String id,
        String name,
        String code,
        String location,
        String managerName,
        String email,
        String phone,
        Integer userCount,
        Integer employeeCount,
        String status,
        String type,
        String logoUrl,
        String logoPublicId,
        Instant createdAt
) {
    public static OfficeResponse from(Office office) {
        return new OfficeResponse(
                office.getId(),
                office.getName(),
                office.getCode(),
                office.getLocation(),
                office.getManagerName(),
                office.getEmail(),
                office.getPhone(),
                office.getUserCount(),
                office.getEmployeeCount(),
                office.getStatus(),
                office.getType(),
                office.getLogoUrl(),
                office.getLogoPublicId(),
                office.getCreatedAt()
        );
    }
}
