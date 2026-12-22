package com.oms.app.repository;

import com.oms.app.model.AppNotification;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AppNotificationRepository extends JpaRepository<AppNotification, String> {

    @Query("SELECT n FROM AppNotification n WHERE (n.user IS NULL OR n.user.id = :userId) ORDER BY n.createdAt DESC")
    Page<AppNotification> findForUser(@Param("userId") String userId, Pageable pageable);

    @Query("SELECT COUNT(n) FROM AppNotification n WHERE (n.user IS NULL OR n.user.id = :userId) AND n.read = false")
    long countUnreadForUser(@Param("userId") String userId);

    @Query("""
            SELECT n FROM AppNotification n
            WHERE (n.user IS NULL OR n.user.id = :userId)
              AND (:category IS NULL OR :category = '' OR UPPER(:category) = 'ALL' OR UPPER(n.category) = UPPER(:category))
              AND (:unreadOnly = false OR n.read = false)
            ORDER BY n.createdAt DESC
            """)
    Page<AppNotification> findForUserFiltered(
            @Param("userId") String userId,
            @Param("category") String category,
            @Param("unreadOnly") boolean unreadOnly,
            Pageable pageable);

    @Modifying
    @Query("UPDATE AppNotification n SET n.read = true WHERE (n.user IS NULL OR n.user.id = :userId) AND n.read = false")
    int markAllReadForUser(@Param("userId") String userId);
}
