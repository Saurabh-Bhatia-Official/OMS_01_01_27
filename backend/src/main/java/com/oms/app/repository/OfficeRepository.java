package com.oms.app.repository;

import com.oms.app.model.Office;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface OfficeRepository extends JpaRepository<Office, String> {

    Optional<Office> findByCode(String code);

    boolean existsByCode(String code);

    boolean existsByCodeAndIdNot(String code, String id);

    List<Office> findByStatusOrderByCreatedAtDesc(String status);

    @Query("""
            SELECT o FROM Office o
            WHERE (:status IS NULL OR :status = '' OR :status = 'All' OR LOWER(o.status) = LOWER(:status))
              AND (:search IS NULL OR :search = '' OR
                   LOWER(o.name) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(o.location) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(o.code) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(o.managerName) LIKE LOWER(CONCAT('%', :search, '%')))
            """)
    Page<Office> searchOffices(@Param("search") String search,
                               @Param("status") String status,
                               Pageable pageable);

    long countByStatus(String status);
}
