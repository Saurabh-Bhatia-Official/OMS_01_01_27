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
        Instant createdAt,
        int versionNumber,
        String rootMediaId,
        String signedBy,
        Instant signedAt,
        boolean acknowledgementRequired,
        int acknowledgementCount
) {
    public MediaUploadResponse(
            String id, String fileName, String fileType, String contentType, Long fileSize,
            String secureUrl, String publicId, String resourceType, String folder,
            String entityType, String entityId, String uploadedBy, Instant createdAt) {
        this(id, fileName, fileType, contentType, fileSize, secureUrl, publicId,
                resourceType, folder, entityType, entityId, uploadedBy, createdAt,
                1, null, null, null, false, 0);
    }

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
                entity.getCreatedAt(),
                entity.getVersionNumber(),
                entity.getRootMediaId(),
                entity.getSignedBy(),
                entity.getSignedAt(),
                entity.isAcknowledgementRequired(),
                entity.getAcknowledgementCount()
        );
    }
}
