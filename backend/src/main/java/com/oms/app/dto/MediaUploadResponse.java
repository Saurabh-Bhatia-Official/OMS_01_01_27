package com.oms.app.dto;

import com.oms.app.model.MediaFile;

import java.time.Instant;

public record MediaUploadResponse(
        String id,
        String fileName,
        String fileType,
        String contentType,
        Long fileSize,
        String secureUrl,
        String publicId,
        String resourceType,
        String folder,
        String entityType,
        String entityId,
        String uploadedBy,
        Instant createdAt
) {
    public static MediaUploadResponse from(MediaFile entity) {
        return new MediaUploadResponse(
                entity.getId(),
                entity.getFileName(),
                entity.getFileType(),
                entity.getContentType(),
                entity.getFileSize(),
                entity.getSecureUrl(),
                entity.getPublicId(),
                entity.getResourceType(),
                entity.getFolder(),
                entity.getEntityType(),
                entity.getEntityId(),
                entity.getUploadedBy(),
                entity.getCreatedAt()
        );
    }
}
