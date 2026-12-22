package com.oms.app.repository;

import com.oms.app.model.OfficeGeofence;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface OfficeGeofenceRepository extends JpaRepository<OfficeGeofence, String> {
    List<OfficeGeofence> findByOfficeIdAndActiveTrue(String officeId);
    List<OfficeGeofence> findByOfficeId(String officeId);
}
