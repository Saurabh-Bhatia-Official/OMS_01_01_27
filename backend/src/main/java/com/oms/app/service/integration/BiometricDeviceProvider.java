package com.oms.app.service.integration;

import com.oms.app.model.BiometricDevice;
import java.time.Instant;
import java.util.List;

/**
 * Integration contract for external biometric attendance hardware (e.g. ZKTeco, eSSL, Hikvision).
 * Live hardware sync requires vendor endpoint credentials and network reachability.
 */
public interface BiometricDeviceProvider {
    record RawBiometricPunch(String employeeCode, String punchType, Instant punchTime, String verificationMode) {}

    boolean isConfigured(BiometricDevice device);

    List<RawBiometricPunch> pullLogs(BiometricDevice device, Instant since);
}
