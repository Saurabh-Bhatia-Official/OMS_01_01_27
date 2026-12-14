package com.oms.app.repository;

import com.oms.app.model.MediaFile;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface MediaFileRepository extends JpaRepository<MediaFile, String> {

    Optional<MediaFile> findByPublicId(String publicId);

    List<MediaFile> findByEntityTypeAndEntityIdOrderByCreatedAtDesc(String entityType, String entityId);

    Page<MediaFile> findByFileTypeOrderByCreatedAtDesc(String fileType, Pageable pageable);
}
