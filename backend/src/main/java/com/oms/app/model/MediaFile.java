package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "media_files")
public class MediaFile {

    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @Column(name = "file_name", length = 255, nullable = false)
    private String fileName;

    @Column(name = "file_type", length = 20, nullable = false)
    private String fileType;

    @Column(name = "content_type", length = 120, nullable = false)
    private String contentType;

    @Column(name = "file_size", nullable = false)
    private Long fileSize;

    @Column(name = "secure_url", columnDefinition = "TEXT", nullable = false)
    private String secureUrl;

    @Column(name = "public_id", length = 255, nullable = false, unique = true)
    private String publicId;

    @Column(name = "resource_type", length = 30, nullable = false)
    private String resourceType;

    @Column(length = 120)
    private String folder;

    @Column(name = "entity_type", length = 40)
    private String entityType;

    @Column(name = "entity_id", length = 64)
    private String entityId;

    @Column(name = "uploaded_by", length = 100)
    private String uploadedBy;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "version_number", nullable = false)
    private int versionNumber = 1;

    @Column(name = "root_media_id", length = 64)
    private String rootMediaId;

    @Column(name = "signed_by", length = 150)
    private String signedBy;

    @Column(name = "signed_at")
    private Instant signedAt;

    @Column(name = "acknowledgement_required", nullable = false)
    private boolean acknowledgementRequired = false;

    @Column(name = "acknowledgement_count", nullable = false)
    private int acknowledgementCount = 0;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) {
            this.id = "med-" + UUID.randomUUID();
        }
        if (this.createdAt == null) {
            this.createdAt = Instant.now();
        }
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getFileName() { return fileName; }
    public void setFileName(String fileName) { this.fileName = fileName; }

    public String getFileType() { return fileType; }
    public void setFileType(String fileType) { this.fileType = fileType; }

    public String getContentType() { return contentType; }
    public void setContentType(String contentType) { this.contentType = contentType; }

    public Long getFileSize() { return fileSize; }
    public void setFileSize(Long fileSize) { this.fileSize = fileSize; }

    public String getSecureUrl() { return secureUrl; }
    public void setSecureUrl(String secureUrl) { this.secureUrl = secureUrl; }

    public String getPublicId() { return publicId; }
    public void setPublicId(String publicId) { this.publicId = publicId; }

    public String getResourceType() { return resourceType; }
    public void setResourceType(String resourceType) { this.resourceType = resourceType; }

    public String getFolder() { return folder; }
    public void setFolder(String folder) { this.folder = folder; }

    public String getEntityType() { return entityType; }
    public void setEntityType(String entityType) { this.entityType = entityType; }

    public String getEntityId() { return entityId; }
    public void setEntityId(String entityId) { this.entityId = entityId; }

    public String getUploadedBy() { return uploadedBy; }
    public void setUploadedBy(String uploadedBy) { this.uploadedBy = uploadedBy; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
    public int getVersionNumber() { return versionNumber; }
    public void setVersionNumber(int versionNumber) { this.versionNumber = versionNumber; }
    public String getRootMediaId() { return rootMediaId; }
    public void setRootMediaId(String rootMediaId) { this.rootMediaId = rootMediaId; }
    public String getSignedBy() { return signedBy; }
    public void setSignedBy(String signedBy) { this.signedBy = signedBy; }
    public Instant getSignedAt() { return signedAt; }
    public void setSignedAt(Instant signedAt) { this.signedAt = signedAt; }
    public boolean isAcknowledgementRequired() { return acknowledgementRequired; }
    public void setAcknowledgementRequired(boolean acknowledgementRequired) { this.acknowledgementRequired = acknowledgementRequired; }
    public int getAcknowledgementCount() { return acknowledgementCount; }
    public void setAcknowledgementCount(int acknowledgementCount) { this.acknowledgementCount = acknowledgementCount; }
}
