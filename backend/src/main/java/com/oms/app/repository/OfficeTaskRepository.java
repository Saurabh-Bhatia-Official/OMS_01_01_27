package com.oms.app.repository;

import com.oms.app.model.OfficeTask;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;

public interface OfficeTaskRepository extends JpaRepository<OfficeTask, String> {

    Page<OfficeTask> findByOfficeIdOrderByCreatedAtDesc(String officeId, Pageable pageable);

    Page<OfficeTask> findAllByOrderByCreatedAtDesc(Pageable pageable);

    long countByOfficeIdAndStatusNot(String officeId, String status);

    long countByStatusNotIgnoreCase(String status);

    long countByStatusIgnoreCase(String status);

    long countByOfficeIdAndStatusIgnoreCase(String officeId, String status);

    @Query("""
            SELECT t FROM OfficeTask t
            WHERE (:officeId IS NULL OR :officeId = '' OR t.office.id = :officeId)
              AND (:status IS NULL OR :status = '' OR LOWER(:status) = 'all' OR LOWER(t.status) = LOWER(:status))
              AND (:priority IS NULL OR :priority = '' OR LOWER(:priority) = 'all' OR LOWER(t.priority) = LOWER(:priority))
              AND (:assigneeId IS NULL OR :assigneeId = '' OR t.assignedTo.id = :assigneeId)
              AND (:overdueOnly = false OR (t.dueDate < :today AND LOWER(t.status) <> 'completed'))
            ORDER BY t.createdAt DESC
            """)
    Page<OfficeTask> searchTasks(
            @Param("officeId") String officeId,
            @Param("status") String status,
            @Param("priority") String priority,
            @Param("assigneeId") String assigneeId,
            @Param("overdueOnly") boolean overdueOnly,
            @Param("today") LocalDate today,
            Pageable pageable);

    @Query("""
            SELECT t FROM OfficeTask t
            WHERE (:officeId IS NULL OR :officeId = '' OR t.office.id = :officeId)
              AND (LOWER(t.title) LIKE LOWER(CONCAT('%', :q, '%'))
                   OR (t.description IS NOT NULL AND LOWER(t.description) LIKE LOWER(CONCAT('%', :q, '%'))))
            ORDER BY t.createdAt DESC
            """)
    Page<OfficeTask> searchByKeyword(@Param("officeId") String officeId, @Param("q") String q, Pageable pageable);
}
