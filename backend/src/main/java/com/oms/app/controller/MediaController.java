package com.oms.app.controller;

import com.oms.app.dto.ApiResponse;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.service.CloudinaryService;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/media")
public class MediaController {

    private final CloudinaryService cloudinaryService;

    public MediaController(CloudinaryService cloudinaryService) {
        this.cloudinaryService = cloudinaryService;
    }

    @PostMapping(value = "/upload/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<MediaUploadResponse>> uploadImage(
            @RequestPart("file") MultipartFile file,
            @RequestParam(required = false) String folder,
            @RequestParam(required = false, defaultValue = "GENERAL") String entityType,
            @RequestParam(required = false) String entityId,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        MediaUploadResponse uploaded = cloudinaryService.uploadImage(file, folder, entityType, entityId, actor);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Image uploaded successfully", uploaded));
    }

    @PostMapping(value = "/upload/document", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<MediaUploadResponse>> uploadDocument(
            @RequestPart("file") MultipartFile file,
            @RequestParam(required = false) String folder,
            @RequestParam(required = false, defaultValue = "GENERAL") String entityType,
            @RequestParam(required = false) String entityId,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        MediaUploadResponse uploaded = cloudinaryService.uploadDocument(file, folder, entityType, entityId, actor);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Document uploaded successfully", uploaded));
    }

    @PutMapping(value = "/{id}/replace", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<MediaUploadResponse>> replaceMedia(
            @PathVariable String id,
            @RequestPart("file") MultipartFile file,
            Authentication authentication) {
        String actor = authentication != null ? authentication.getName() : "system";
        MediaUploadResponse updated = cloudinaryService.replaceMedia(id, file, actor);
        return ResponseEntity.ok(ApiResponse.ok("Media replaced successfully", updated));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<MediaUploadResponse>> getById(@PathVariable String id) {
        return ResponseEntity.ok(ApiResponse.ok(cloudinaryService.getById(id)));
    }

    @GetMapping("/{id}/download")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getDownloadLink(@PathVariable String id) {
        MediaUploadResponse media = cloudinaryService.getById(id);
        return ResponseEntity.ok(ApiResponse.ok(Map.of(
                "id", media.id(),
                "fileName", media.fileName(),
                "contentType", media.contentType(),
                "fileSize", media.fileSize(),
                "downloadUrl", media.secureUrl()
        )));
    }

    public record MediaMetadataUpdateRequest(
            String fileName,
            String folder,
            String officeId,
            String department,
            String visibility,
            String allowedRoles,
            String description
    ) {}

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<MediaUploadResponse>> updateMetadata(
            @PathVariable String id,
            @RequestBody MediaMetadataUpdateRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Document metadata updated",
                cloudinaryService.updateMetadata(
                        id, req.fileName(), req.folder(), req.officeId(),
                        req.department(), req.visibility(), req.allowedRoles(), req.description())));
    }

    @GetMapping("/entity/{entityType}/{entityId}")
    public ResponseEntity<ApiResponse<List<MediaUploadResponse>>> listByEntity(
            @PathVariable String entityType,
            @PathVariable String entityId) {
        return ResponseEntity.ok(ApiResponse.ok(cloudinaryService.listByEntity(entityType, entityId)));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<PagedResponse<MediaUploadResponse>>> listAll(
            @RequestParam(required = false, defaultValue = "All") String fileType,
            @RequestParam(required = false, defaultValue = "All") String folder,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)), Sort.by(Sort.Direction.DESC, "createdAt"));
        return ResponseEntity.ok(ApiResponse.ok(cloudinaryService.listAll(fileType, folder, search, pageable)));
    }

    @GetMapping("/folders")
    public ResponseEntity<ApiResponse<List<String>>> listFolders() {
        return ResponseEntity.ok(ApiResponse.ok(cloudinaryService.listFolders()));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAnyRole('SUPER_ADMIN', 'OFFICE_ADMIN', 'MANAGER')")
    public ResponseEntity<ApiResponse<Void>> deleteMedia(@PathVariable String id) {
        cloudinaryService.deleteMedia(id);
        return ResponseEntity.ok(ApiResponse.ok("Media deleted successfully", null));
    }
}
