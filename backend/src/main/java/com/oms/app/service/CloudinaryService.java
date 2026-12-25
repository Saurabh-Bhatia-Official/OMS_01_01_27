package com.oms.app.service;

import com.cloudinary.Cloudinary;
import com.cloudinary.utils.ObjectUtils;
import com.oms.app.config.CloudinaryConfig;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.ApiException;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.MediaFile;
import com.oms.app.repository.MediaFileRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

@Service
public class CloudinaryService {

    private static final Logger log = LoggerFactory.getLogger(CloudinaryService.class);

    private static final Set<String> ALLOWED_IMAGE_TYPES = Set.of(
            "image/jpeg", "image/jpg", "image/png", "image/webp", "image/gif"
    );

    private static final Set<String> ALLOWED_DOCUMENT_TYPES = Set.of(
            "application/pdf",
            "application/msword",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "text/plain",
            "text/csv"
    );

    private final Cloudinary cloudinary;
    private final CloudinaryConfig cloudinaryConfig;
    private final MediaFileRepository mediaFileRepository;
    private final long maxImageSizeBytes;
    private final long maxDocumentSizeBytes;

    public CloudinaryService(
            Cloudinary cloudinary,
            CloudinaryConfig cloudinaryConfig,
            MediaFileRepository mediaFileRepository,
            @Value("${app.cloudinary.max-image-size-bytes:5242880}") long maxImageSizeBytes,
            @Value("${app.cloudinary.max-document-size-bytes:10485760}") long maxDocumentSizeBytes) {
        this.cloudinary = cloudinary;
        this.cloudinaryConfig = cloudinaryConfig;
        this.mediaFileRepository = mediaFileRepository;
        this.maxImageSizeBytes = maxImageSizeBytes;
        this.maxDocumentSizeBytes = maxDocumentSizeBytes;
    }

    @Transactional
    public MediaUploadResponse uploadImage(
            MultipartFile file, String folder, String entityType, String entityId, String uploadedBy) {
        validateFile(file, true);
        return uploadAndPersist(file, true, folder, entityType, entityId, uploadedBy);
    }

    /**
     * Uploads an image using the configured Cloudinary upload preset (default: complex_innovators),
     * reusing the existing Cloudinary bean and configuration.
     */
    @Transactional
    public MediaUploadResponse uploadImageWithPreset(
            MultipartFile file, String folder, String entityType, String entityId, String uploadedBy) {
        validateFile(file, true);
        String resolvedFolder = (folder == null || folder.isBlank()) ? "oms/billing/plans" : folder.trim();
        Map<String, Object> uploaded = uploadToCloudinary(file, true, resolvedFolder, cloudinaryConfig.getUploadPreset());

        MediaFile entity = new MediaFile();
        entity.setFileName(sanitizeFilename(file.getOriginalFilename()));
        entity.setFileType("IMAGE");
        entity.setContentType(normalizeContentType(file.getContentType()));
        entity.setFileSize(file.getSize());
        entity.setSecureUrl(String.valueOf(uploaded.get("secure_url")));
        entity.setPublicId(String.valueOf(uploaded.get("public_id")));
        entity.setResourceType("image");
        entity.setFolder(resolvedFolder);
        entity.setEntityType(entityType != null ? entityType.toUpperCase(Locale.ROOT) : "BILLING_PLAN");
        entity.setEntityId(entityId);
        entity.setUploadedBy(uploadedBy);

        return MediaUploadResponse.from(mediaFileRepository.save(entity));
    }

    public String getUploadPreset() {
        return cloudinaryConfig.getUploadPreset();
    }

    @Transactional
    public MediaUploadResponse uploadDocument(
            MultipartFile file, String folder, String entityType, String entityId, String uploadedBy) {
        validateFile(file, false);
        return uploadAndPersist(file, false, folder, entityType, entityId, uploadedBy);
    }

    @Transactional
    public MediaUploadResponse replaceMedia(String mediaId, MultipartFile file, String uploadedBy) {
        MediaFile existing = mediaFileRepository.findById(mediaId)
                .orElseThrow(() -> new ResourceNotFoundException("Media file not found: " + mediaId));
        boolean isImage = "IMAGE".equalsIgnoreCase(existing.getFileType());
        validateFile(file, isImage);

        String oldPublicId = existing.getPublicId();
        String oldResourceType = existing.getResourceType();
        Map<String, Object> uploaded = uploadToCloudinary(file, isImage, existing.getFolder());

        existing.setFileName(sanitizeFilename(file.getOriginalFilename()));
        existing.setContentType(normalizeContentType(file.getContentType()));
        existing.setFileSize(file.getSize());
        existing.setSecureUrl(String.valueOf(uploaded.get("secure_url")));
        existing.setPublicId(String.valueOf(uploaded.get("public_id")));
        existing.setResourceType(isImage ? "image" : "raw");
        existing.setUploadedBy(uploadedBy);

        MediaFile saved = mediaFileRepository.save(existing);
        deleteFromCloudinaryQuietly(oldPublicId, oldResourceType);
        return MediaUploadResponse.from(saved);
    }

    @Transactional
    public MediaUploadResponse replaceOrUploadAsset(
            String oldPublicId,
            boolean isImage,
            MultipartFile file,
            String folder,
            String entityType,
            String entityId,
            String uploadedBy) {
        validateFile(file, isImage);
        MediaUploadResponse created = uploadAndPersist(file, isImage, folder, entityType, entityId, uploadedBy);
        if (oldPublicId != null && !oldPublicId.isBlank()) {
            deleteByPublicId(oldPublicId, isImage ? "image" : "raw");
        }
        return created;
    }

    @Transactional(readOnly = true)
    public MediaUploadResponse getById(String id) {
        MediaFile media = mediaFileRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Media file not found: " + id));
        return MediaUploadResponse.from(media);
    }

    @Transactional
    public MediaUploadResponse updateMetadata(
            String id, String fileName, String folder, String officeId,
            String department, String visibility, String allowedRoles, String description) {
        MediaFile media = mediaFileRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Media file not found: " + id));
        if (fileName != null && !fileName.isBlank()) {
            media.setFileName(sanitizeFilename(fileName));
        }
        if (folder != null && !folder.isBlank()) {
            media.setFolder(folder.trim());
        }
        if (officeId != null) {
            media.setOfficeId(officeId.isBlank() ? null : officeId.trim());
        }
        if (department != null) {
            media.setDepartment(department.isBlank() ? null : department.trim());
        }
        if (visibility != null && !visibility.isBlank()) {
            media.setVisibility(visibility.trim().toUpperCase(Locale.ROOT));
        }
        if (allowedRoles != null) {
            media.setAllowedRoles(allowedRoles.isBlank() ? null : allowedRoles.trim());
        }
        if (description != null) {
            media.setDescription(description.trim());
        }
        return MediaUploadResponse.from(mediaFileRepository.save(media));
    }

    @Transactional(readOnly = true)
    public List<MediaUploadResponse> listByEntity(String entityType, String entityId) {
        return mediaFileRepository.findByEntityTypeAndEntityIdOrderByCreatedAtDesc(entityType, entityId)
                .stream()
                .map(MediaUploadResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public PagedResponse<MediaUploadResponse> listAll(String fileType, Pageable pageable) {
        return listAll(fileType, "All", null, pageable);
    }

    @Transactional(readOnly = true)
    public PagedResponse<MediaUploadResponse> listAll(String fileType, String folder, String search, Pageable pageable) {
        boolean hasFilter = (folder != null && !folder.isBlank() && !"All".equalsIgnoreCase(folder))
                || (search != null && !search.isBlank());
        if (hasFilter) {
            return PagedResponse.from(mediaFileRepository
                    .searchMedia(fileType, folder, search, pageable)
                    .map(MediaUploadResponse::from));
        }
        if (fileType != null && !fileType.isBlank() && !"All".equalsIgnoreCase(fileType)) {
            return PagedResponse.from(mediaFileRepository
                    .findByFileTypeOrderByCreatedAtDesc(fileType.toUpperCase(Locale.ROOT), pageable)
                    .map(MediaUploadResponse::from));
        }
        return PagedResponse.from(mediaFileRepository.findAll(pageable).map(MediaUploadResponse::from));
    }

    @Transactional(readOnly = true)
    public List<String> listFolders() {
        return mediaFileRepository.findDistinctFolders();
    }

    @Transactional
    public void deleteMedia(String mediaId) {
        MediaFile media = mediaFileRepository.findById(mediaId)
                .orElseThrow(() -> new ResourceNotFoundException("Media file not found: " + mediaId));
        deleteFromCloudinary(media.getPublicId(), media.getResourceType());
        mediaFileRepository.delete(media);
    }

    @Transactional
    public void deleteByPublicId(String publicId, String resourceType) {
        if (publicId == null || publicId.isBlank()) {
            return;
        }
        deleteFromCloudinaryQuietly(publicId, resourceType);
        mediaFileRepository.findByPublicId(publicId).ifPresent(mediaFileRepository::delete);
    }

    public boolean isCloudinaryConfigured() {
        return cloudinaryConfig.isConfigured();
    }

    private MediaUploadResponse uploadAndPersist(
            MultipartFile file,
            boolean isImage,
            String folder,
            String entityType,
            String entityId,
            String uploadedBy) {
        String resolvedFolder = (folder == null || folder.isBlank())
                ? (isImage ? "oms/images" : "oms/documents")
                : folder.trim();
        Map<String, Object> uploaded = uploadToCloudinary(file, isImage, resolvedFolder);

        MediaFile entity = new MediaFile();
        entity.setFileName(sanitizeFilename(file.getOriginalFilename()));
        entity.setFileType(isImage ? "IMAGE" : "DOCUMENT");
        entity.setContentType(normalizeContentType(file.getContentType()));
        entity.setFileSize(file.getSize());
        entity.setSecureUrl(String.valueOf(uploaded.get("secure_url")));
        entity.setPublicId(String.valueOf(uploaded.get("public_id")));
        entity.setResourceType(isImage ? "image" : "raw");
        entity.setFolder(resolvedFolder);
        entity.setEntityType(entityType != null ? entityType.toUpperCase(Locale.ROOT) : "GENERAL");
        entity.setEntityId(entityId);
        entity.setUploadedBy(uploadedBy);

        MediaFile saved = mediaFileRepository.save(entity);
        return MediaUploadResponse.from(saved);
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> uploadToCloudinary(MultipartFile file, boolean isImage, String folder) {
        return uploadToCloudinary(file, isImage, folder, null);
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> uploadToCloudinary(MultipartFile file, boolean isImage, String folder, String uploadPreset) {
        ensureConfigured();
        try {
            Map<String, Object> options = ObjectUtils.asMap(
                    "folder", folder,
                    "resource_type", isImage ? "image" : "raw",
                    "use_filename", true,
                    "unique_filename", true
            );
            if (uploadPreset != null && !uploadPreset.isBlank()) {
                options.put("upload_preset", uploadPreset.trim());
            }
            Map<String, Object> result = cloudinary.uploader().upload(file.getBytes(), options);
            if (result == null || result.get("secure_url") == null || result.get("public_id") == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Cloudinary returned an incomplete upload response.");
            }
            return result;
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            log.error("Cloudinary upload failed: {}", ex.getMessage());
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Cloudinary upload failed: " + ex.getMessage());
        }
    }

    private void deleteFromCloudinary(String publicId, String resourceType) {
        ensureConfigured();
        try {
            cloudinary.uploader().destroy(publicId, ObjectUtils.asMap(
                    "resource_type", resourceType != null ? resourceType : "image",
                    "invalidate", true
            ));
        } catch (Exception ex) {
            log.error("Cloudinary deletion failed for {}: {}", publicId, ex.getMessage());
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Cloudinary deletion failed: " + ex.getMessage());
        }
    }

    private void deleteFromCloudinaryQuietly(String publicId, String resourceType) {
        if (!cloudinaryConfig.isConfigured() || publicId == null || publicId.isBlank()) {
            return;
        }
        try {
            cloudinary.uploader().destroy(publicId, ObjectUtils.asMap(
                    "resource_type", resourceType != null ? resourceType : "image",
                    "invalidate", true
            ));
        } catch (Exception ex) {
            log.warn("Could not remove old Cloudinary asset {}: {}", publicId, ex.getMessage());
        }
    }

    private void ensureConfigured() {
        if (!cloudinaryConfig.isConfigured()) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "Cloudinary credentials are not configured. Set CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET."
            );
        }
    }

    private void validateFile(MultipartFile file, boolean isImage) {
        if (file == null || file.isEmpty()) {
            throw new BadRequestException("File must not be empty.");
        }
        long maxSize = isImage ? maxImageSizeBytes : maxDocumentSizeBytes;
        if (file.getSize() > maxSize) {
            long mb = Math.max(1, maxSize / (1024 * 1024));
            throw new BadRequestException("File size exceeds the " + mb + " MB limit.");
        }

        String contentType = normalizeContentType(file.getContentType());
        String filename = sanitizeFilename(file.getOriginalFilename()).toLowerCase(Locale.ROOT);
        if (isImage) {
            boolean validMime = ALLOWED_IMAGE_TYPES.contains(contentType);
            boolean validExt = filename.endsWith(".jpg") || filename.endsWith(".jpeg")
                    || filename.endsWith(".png") || filename.endsWith(".webp") || filename.endsWith(".gif");
            if (!validMime && !validExt) {
                throw new BadRequestException("Unsupported image format. Allowed: JPG, JPEG, PNG, WEBP, GIF.");
            }
        } else {
            boolean validMime = ALLOWED_DOCUMENT_TYPES.contains(contentType);
            boolean validExt = filename.endsWith(".pdf") || filename.endsWith(".doc")
                    || filename.endsWith(".docx") || filename.endsWith(".txt") || filename.endsWith(".csv");
            if (!validMime && !validExt) {
                throw new BadRequestException("Unsupported document format. Allowed: PDF, DOC, DOCX, TXT, CSV.");
            }
        }
    }

    private String normalizeContentType(String contentType) {
        return contentType == null ? "application/octet-stream" : contentType.trim().toLowerCase(Locale.ROOT);
    }

    private String sanitizeFilename(String original) {
        if (original == null || original.isBlank()) {
            return "file";
        }
        return original.replaceAll("[^a-zA-Z0-9._-]", "_");
    }
}
