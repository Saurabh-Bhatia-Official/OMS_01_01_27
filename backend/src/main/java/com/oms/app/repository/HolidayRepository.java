package com.oms.app.repository;

import com.oms.app.model.Holiday;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;

public interface HolidayRepository extends JpaRepository<Holiday, String> {

    @Query("SELECT h FROM Holiday h WHERE (:officeId IS NULL OR :officeId = '' OR h.office IS NULL OR h.office.id = :officeId) ORDER BY h.holidayDate ASC")
    List<Holiday> findForOfficeOrGlobal(@Param("officeId") String officeId);

    @Query("SELECT h FROM Holiday h WHERE (h.office IS NULL OR h.office.id = :officeId) AND h.holidayDate BETWEEN :start AND :end ORDER BY h.holidayDate ASC")
    List<Holiday> findBetweenForOffice(@Param("officeId") String officeId, @Param("start") LocalDate start, @Param("end") LocalDate end);

    boolean existsByOfficeIdAndHolidayDateAndNameIgnoreCase(String officeId, LocalDate holidayDate, String name);
    boolean existsByOfficeIsNullAndHolidayDateAndNameIgnoreCase(LocalDate holidayDate, String name);
}
