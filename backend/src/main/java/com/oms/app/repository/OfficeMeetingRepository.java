package com.oms.app.repository;

import com.oms.app.model.OfficeMeeting;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;

public interface OfficeMeetingRepository extends JpaRepository<OfficeMeeting, String> {

    Page<OfficeMeeting> findByOfficeIdOrderByMeetingDateAsc(String officeId, Pageable pageable);

    Page<OfficeMeeting> findAllByOrderByMeetingDateAsc(Pageable pageable);

    long countByOfficeId(String officeId);

    long countByOfficeIdAndMeetingDateGreaterThanEqual(String officeId, LocalDate date);

    List<OfficeMeeting> findByOfficeIdAndMeetingDateAndStatusNotIgnoreCase(String officeId, LocalDate meetingDate, String status);

    @Query("""
            SELECT m FROM OfficeMeeting m
            WHERE (:officeId IS NULL OR :officeId = '' OR m.office.id = :officeId)
              AND (LOWER(m.title) LIKE LOWER(CONCAT('%', :q, '%'))
                   OR LOWER(m.locationOrDetail) LIKE LOWER(CONCAT('%', :q, '%')))
            ORDER BY m.meetingDate DESC
            """)
    Page<OfficeMeeting> searchMeetings(@Param("officeId") String officeId, @Param("q") String q, Pageable pageable);
}
