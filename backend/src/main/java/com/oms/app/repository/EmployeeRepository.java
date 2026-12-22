package com.oms.app.repository;

import com.oms.app.model.Employee;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface EmployeeRepository extends JpaRepository<Employee, String> {

    boolean existsByEmployeeCodeIgnoreCase(String employeeCode);

    boolean existsByEmailIgnoreCase(String email);

    boolean existsByEmployeeCodeIgnoreCaseAndIdNot(String employeeCode, String id);

    boolean existsByEmailIgnoreCaseAndIdNot(String email, String id);

    @Query("""
            SELECT e FROM Employee e
            WHERE (:officeId IS NULL OR :officeId = '' OR e.office.id = :officeId)
              AND (:department IS NULL OR :department = '' OR :department = 'All' OR LOWER(e.department) = LOWER(:department))
              AND (:status IS NULL OR :status = '' OR :status = 'All' OR LOWER(e.status) = LOWER(:status))
              AND (:search IS NULL OR :search = '' OR
                   LOWER(e.fullName) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(e.employeeCode) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(e.designation) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(e.email) LIKE LOWER(CONCAT('%', :search, '%')) OR
                   LOWER(e.department) LIKE LOWER(CONCAT('%', :search, '%')))
            """)
    Page<Employee> searchEmployees(@Param("officeId") String officeId,
                                   @Param("search") String search,
                                   @Param("department") String department,
                                   @Param("status") String status,
                                   Pageable pageable);

    @Query("SELECT DISTINCT e.department FROM Employee e WHERE (:officeId IS NULL OR :officeId = '' OR e.office.id = :officeId) ORDER BY e.department ASC")
    List<String> findDistinctDepartments(@Param("officeId") String officeId);

    long countByOfficeId(String officeId);

    long countByStatus(String status);

    List<Employee> findByOfficeId(String officeId);

    List<Employee> findByReportingManagerIdOrderByFullNameAsc(String reportingManagerId);

    List<Employee> findByOfficeIdAndStatusIgnoreCase(String officeId, String status);

    Optional<Employee> findFirstByEmailIgnoreCase(String email);

    java.util.Optional<Employee> findByEmployeeCodeIgnoreCase(String employeeCode);
}
