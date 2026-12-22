package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "biometric_logs")
public class BiometricLog {
    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "device_id")
    private BiometricDevice device;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "office_id", nullable = false)
    private Office office;

    @Column(name = "employee_code", length = 40, nullable = false)
    private String employeeCode;

    @Column(name = "punch_type", length = 20, nullable = false)
    private String punchType;

    @Column(name = "punch_time", nullable = false)
    private Instant punchTime;

    @Column(name = "verification_mode", length = 30, nullable = false)
    private String verificationMode = "FINGERPRINT";

    @Column(name = "sync_status", length = 20, nullable = false)
    private String syncStatus = "RECEIVED";

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) this.id = "blg-" + UUID.randomUUID();
        if (this.createdAt == null) this.createdAt = Instant.now();
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public BiometricDevice getDevice() { return device; }
    public void setDevice(BiometricDevice device) { this.device = device; }
    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }
    public String getEmployeeCode() { return employeeCode; }
    public void setEmployeeCode(String employeeCode) { this.employeeCode = employeeCode; }
    public String getPunchType() { return punchType; }
    public void setPunchType(String punchType) { this.punchType = punchType; }
    public Instant getPunchTime() { return punchTime; }
    public void setPunchTime(Instant punchTime) { this.punchTime = punchTime; }
    public String getVerificationMode() { return verificationMode; }
    public void setVerificationMode(String verificationMode) { this.verificationMode = verificationMode; }
    public String getSyncStatus() { return syncStatus; }
    public void setSyncStatus(String syncStatus) { this.syncStatus = syncStatus; }
    public Instant getCreatedAt() { return createdAt; }
}
