package com.oms.app.dto;

import com.oms.app.model.ModuleRecord;
import jakarta.validation.constraints.NotBlank;
import java.time.Instant;
import java.time.LocalDate;

public final class ModuleRecordDtos {
    private ModuleRecordDtos() {}

    public record ModuleRecordRequest(
            @NotBlank String moduleKey,
            @NotBlank String moduleName,
            @NotBlank String title,
            String description,
            String status,
            String priority,
            String officeId,
            String assignee,
            String owner,
            LocalDate dueDate,
            String metadata
    ) {}

    public record ModuleRecordDto(
            String id,
            String moduleKey,
            String moduleName,
            String title,
            String description,
            String status,
            String priority,
            String officeId,
            String assignee,
            String owner,
            LocalDate dueDate,
            String metadata,
            String createdBy,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static ModuleRecordDto from(ModuleRecord r) {
            return new ModuleRecordDto(
                    r.getId(), r.getModuleKey(), r.getModuleName(), r.getTitle(),
                    r.getDescription(), r.getStatus(), r.getPriority(), r.getOfficeId(),
                    r.getAssignee(), r.getOwner(), r.getDueDate(), r.getMetadata(),
                    r.getCreatedBy(), r.getCreatedAt(), r.getUpdatedAt()
            );
        }
    }
}
