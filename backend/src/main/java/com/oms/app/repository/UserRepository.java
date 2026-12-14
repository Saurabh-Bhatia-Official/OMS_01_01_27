package com.oms.app.repository;

import com.oms.app.model.User;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface UserRepository extends JpaRepository<User, String> {

    Optional<User> findByUsernameIgnoreCase(String username);

    Optional<User> findByEmailIgnoreCase(String email);

    @Query("SELECT u FROM User u LEFT JOIN FETCH u.office WHERE LOWER(u.username) = LOWER(:identifier) OR LOWER(u.email) = LOWER(:identifier)")
    Optional<User> findByUsernameOrEmailIgnoreCase(@Param("identifier") String identifier);

    boolean existsByUsernameIgnoreCase(String username);

    boolean existsByEmailIgnoreCase(String email);

    boolean existsByUsernameIgnoreCaseAndIdNot(String username, String id);

    boolean existsByEmailIgnoreCaseAndIdNot(String email, String id);

    @Query("""
            SELECT u FROM User u
            WHERE (:role IS NULL OR :role = '' OR :role = 'All' OR LOWER(u.role) = LOWER(:role))
              AND (:status IS NULL OR :status = '' OR :status = 'All' OR LOWER(u.status) = LOWER(:status))
              AND (:search IS NULL OR :search = '' OR
                   LOWER(u.fullName) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(u.username) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(u.email) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(u.officeName) LIKE LOWER(CONCAT('%', :search, '%')))
            """)
    Page<User> searchUsers(@Param("search") String search,
                           @Param("role") String role,
                           @Param("status") String status,
                           Pageable pageable);

    long countByOfficeId(String officeId);

    long countByStatus(String status);
}
