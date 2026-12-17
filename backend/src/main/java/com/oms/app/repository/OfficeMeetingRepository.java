package com.oms.app.repository;

import com.oms.app.model.OfficeMeeting;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OfficeMeetingRepository extends JpaRepository<OfficeMeeting, String> {

    Page<OfficeMeeting> findByOfficeIdOrderByMeetingDateAsc(String officeId, Pageable pageable);

    Page<OfficeMeeting> findAllByOrderByMeetingDateAsc(Pageable pageable);

    long countByOfficeId(String officeId);
}
