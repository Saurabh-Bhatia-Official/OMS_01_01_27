package com.oms.app;

import com.cloudinary.Cloudinary;
import com.cloudinary.Uploader;
import com.oms.app.config.CloudinaryConfig;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.exception.ApiException;
import com.oms.app.exception.BadRequestException;
import com.oms.app.model.MediaFile;
import com.oms.app.repository.MediaFileRepository;
import com.oms.app.service.CloudinaryService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;

import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class CloudinaryServiceTest {

    @Mock
    private Cloudinary cloudinary;
    @Mock
    private Uploader uploader;
    @Mock
    private CloudinaryConfig cloudinaryConfig;
    @Mock
    private MediaFileRepository mediaFileRepository;

    private CloudinaryService service;

    @BeforeEach
    void setUp() {
        service = new CloudinaryService(
                cloudinary,
                cloudinaryConfig,
                mediaFileRepository,
                5 * 1024 * 1024L,
                10 * 1024 * 1024L
        );
    }

    @Test
    void uploadImage_validPng_uploadsToCloudinaryAndSavesMetadata() throws Exception {
        when(cloudinaryConfig.isConfigured()).thenReturn(true);
        when(cloudinary.uploader()).thenReturn(uploader);
        when(uploader.upload(any(byte[].class), anyMap())).thenReturn(Map.of(
                "secure_url", "https://res.cloudinary.com/demo/image/upload/v1/oms/avatar.png",
                "public_id", "oms/users/avatars/avatar_123"
        ));
        when(mediaFileRepository.save(any(MediaFile.class))).thenAnswer(inv -> {
            MediaFile m = inv.getArgument(0);
            m.setId("med-1");
            return m;
        });

        MockMultipartFile file = new MockMultipartFile(
                "file", "avatar.png", "image/png", new byte[]{1, 2, 3, 4});

        MediaUploadResponse res = service.uploadImage(file, "oms/users/avatars", "USER", "usr-1", "superadmin");

        assertEquals("med-1", res.id());
        assertEquals("IMAGE", res.fileType());
        assertEquals("https://res.cloudinary.com/demo/image/upload/v1/oms/avatar.png", res.secureUrl());
        assertEquals("oms/users/avatars/avatar_123", res.publicId());
        verify(uploader).upload(any(byte[].class), argThat(map -> "image".equals(map.get("resource_type"))));
        verify(mediaFileRepository).save(any(MediaFile.class));
    }

    @Test
    void uploadDocument_validPdf_uploadsAsRawResource() throws Exception {
        when(cloudinaryConfig.isConfigured()).thenReturn(true);
        when(cloudinary.uploader()).thenReturn(uploader);
        when(uploader.upload(any(byte[].class), anyMap())).thenReturn(Map.of(
                "secure_url", "https://res.cloudinary.com/demo/raw/upload/v1/oms/id_proof.pdf",
                "public_id", "oms/employees/documents/id_proof"
        ));
        when(mediaFileRepository.save(any(MediaFile.class))).thenAnswer(inv -> inv.getArgument(0));

        MockMultipartFile file = new MockMultipartFile(
                "file", "id_proof.pdf", "application/pdf", "%PDF-1.4".getBytes());

        MediaUploadResponse res = service.uploadDocument(file, "oms/employees/documents", "EMPLOYEE", "emp-1", "admin");

        assertEquals("DOCUMENT", res.fileType());
        assertEquals("raw", res.resourceType());
        verify(uploader).upload(any(byte[].class), argThat(map -> "raw".equals(map.get("resource_type"))));
    }

    @Test
    void replaceMedia_deletesOldCloudinaryAssetAndUpdatesRecord() throws Exception {
        MediaFile existing = new MediaFile();
        existing.setId("med-1");
        existing.setFileType("IMAGE");
        existing.setPublicId("oms/old_id");
        existing.setResourceType("image");
        existing.setFolder("oms/images");

        when(mediaFileRepository.findById("med-1")).thenReturn(Optional.of(existing));
        when(cloudinaryConfig.isConfigured()).thenReturn(true);
        when(cloudinary.uploader()).thenReturn(uploader);
        when(uploader.upload(any(byte[].class), anyMap())).thenReturn(Map.of(
                "secure_url", "https://res.cloudinary.com/demo/image/upload/v2/oms/new_id.jpg",
                "public_id", "oms/new_id"
        ));
        when(mediaFileRepository.save(any(MediaFile.class))).thenAnswer(inv -> inv.getArgument(0));

        MockMultipartFile newFile = new MockMultipartFile(
                "file", "new.jpg", "image/jpeg", new byte[]{10, 20, 30});

        MediaUploadResponse updated = service.replaceMedia("med-1", newFile, "superadmin");

        assertEquals("oms/new_id", updated.publicId());
        assertEquals("https://res.cloudinary.com/demo/image/upload/v2/oms/new_id.jpg", updated.secureUrl());
        verify(uploader).destroy(eq("oms/old_id"), anyMap());
    }

    @Test
    void deleteMedia_destroysCloudinaryAssetAndDeletesDbRow() throws Exception {
        MediaFile existing = new MediaFile();
        existing.setId("med-9");
        existing.setPublicId("oms/doc_9");
        existing.setResourceType("raw");

        when(mediaFileRepository.findById("med-9")).thenReturn(Optional.of(existing));
        when(cloudinaryConfig.isConfigured()).thenReturn(true);
        when(cloudinary.uploader()).thenReturn(uploader);

        service.deleteMedia("med-9");

        verify(uploader).destroy(eq("oms/doc_9"), argThat(map -> "raw".equals(map.get("resource_type"))));
        verify(mediaFileRepository).delete(existing);
    }

    @Test
    void uploadImage_unsupportedFileType_throwsBadRequest() {
        MockMultipartFile badFile = new MockMultipartFile(
                "file", "malware.exe", "application/x-msdownload", new byte[]{1, 2, 3});

        assertThrows(BadRequestException.class,
                () -> service.uploadImage(badFile, null, "USER", "usr-1", "admin"));
    }

    @Test
    void uploadImage_oversizedFile_throwsBadRequest() {
        byte[] sixMb = new byte[6 * 1024 * 1024];
        MockMultipartFile large = new MockMultipartFile("file", "big.png", "image/png", sixMb);

        assertThrows(BadRequestException.class,
                () -> service.uploadImage(large, null, "USER", "usr-1", "admin"));
    }

    @Test
    void uploadImage_missingCloudinaryCredentials_throwsServiceUnavailable() {
        when(cloudinaryConfig.isConfigured()).thenReturn(false);
        MockMultipartFile file = new MockMultipartFile("file", "ok.png", "image/png", new byte[]{1, 2});

        ApiException ex = assertThrows(ApiException.class,
                () -> service.uploadImage(file, null, "USER", "usr-1", "admin"));
        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, ex.getStatus());
    }
}
