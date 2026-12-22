package com.oms.app.repository;

import com.oms.app.model.MeetingRoom;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MeetingRoomRepository extends JpaRepository<MeetingRoom, String> {
    List<MeetingRoom> findByOfficeIdOrderByNameAsc(String officeId);
    List<MeetingRoom> findByActiveTrueOrderByNameAsc();
    boolean existsByOfficeIdAndNameIgnoreCase(String officeId, String name);
}
