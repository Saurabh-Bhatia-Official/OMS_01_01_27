package com.oms.app.repository;

import com.oms.app.model.BiometricDevice;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface BiometricDeviceRepository extends JpaRepository<BiometricDevice, String> {
    List<BiometricDevice> findByOfficeId(String officeId);
    boolean existsBySerialNumberIgnoreCase(String serialNumber);
}
