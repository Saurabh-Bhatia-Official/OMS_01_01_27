package com.oms.app.repository;

import com.oms.app.model.ShiftRoster;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;

public interface ShiftRosterRepository extends JpaRepository<ShiftRoster, String> {

    @Query("SELECT r FROM ShiftRoster r JOIN FETCH r.employee JOIN FETCH r.shift JOIN FETCH r.office WHERE (:officeId IS NULL OR :officeId = '' OR r.office.id = :officeId) AND (:rosterDate IS NULL OR r.rosterDate = :rosterDate) ORDER BY r.rosterDate DESC")
    List<ShiftRoster> findRoster(@Param("officeId") String officeId, @Param("rosterDate") LocalDate rosterDate);
}
