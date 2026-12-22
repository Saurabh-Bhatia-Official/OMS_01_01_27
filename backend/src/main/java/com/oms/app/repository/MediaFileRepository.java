package com.oms.app.repository;

import com.oms.app.model.MediaFile;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface MediaFileRepository extends JpaRepository<MediaFile, String> {

    Optional<MediaFile> findByPublicId(String publicId);

    List<MediaFile> findByEntityTypeAndEntityIdOrderByCreatedAtDesc(String entityType, String entityId);

    Page<MediaFile> findByFileTypeOrderByCreatedAtDesc(String fileType, Pageable pageable);

    @Query("""
            SELECT m FROM MediaFile m
            WHERE (:fileType IS NULL OR :fileType = '' OR UPPER(:fileType) = 'ALL' OR UPPER(m.fileType) = UPPER(:fileType))
              AND (:folder IS NULL OR :folder = '' OR LOWER(:folder) = 'all' OR LOWER(m.folder) = LOWER(:folder))
              AND (:search IS NULL OR :search = '' OR LOWER(m.fileName) LIKE LOWER(CONCAT('%', :search, '%')))
            ORDER BY m.createdAt DESC
            """)
    Page<MediaFile> searchMedia(@Param("fileType") String fileType,
                                @Param("folder") String folder,
                                @Param("search") String search,
                                Pageable pageable);

    @Query("SELECT DISTINCT m.folder FROM MediaFile m WHERE m.folder IS NOT NULL AND m.folder <> '' ORDER BY m.folder ASC")
    List<String> findDistinctFolders();
}
