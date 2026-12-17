package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "organization_settings")
public class OrganizationSettings {

    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "office_id")
    private Office office;

    @Column(name = "organization_name", length = 150, nullable = false)
    private String organizationName = "OMS Enterprise";

    @Column(name = "working_days", length = 60, nullable = false)
    private String workingDays = "MON,TUE,WED,THU,FRI";

    @Column(name = "weekend_days", length = 40, nullable = false)
    private String weekendDays = "SAT,SUN";

    @Column(name = "default_shift_start", length = 10, nullable = false)
    private String defaultShiftStart = "09:00";

    @Column(name = "default_shift_end", length = 10, nullable = false)
    private String defaultShiftEnd = "17:30";

    @Column(name = "grace_period_minutes", nullable = false)
    private int gracePeriodMinutes = 15;

    @Column(name = "half_day_threshold_minutes", nullable = false)
    private int halfDayThresholdMinutes = 120;

    @Column(name = "default_casual_leaves", nullable = false)
    private int defaultCasualLeaves = 10;

    @Column(name = "default_sick_leaves", nullable = false)
    private int defaultSickLeaves = 6;

    @Column(length = 60, nullable = false)
    private String timezone = "Asia/Kolkata";

    @Column(name = "backup_retention_days", nullable = false)
    private int backupRetentionDays = 30;

    @Column(name = "auto_daily_backup", nullable = false)
    private boolean autoDailyBackup = true;

    @Column(name = "updated_by", length = 100)
    private String updatedBy;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) {
            this.id = "cfg-" + UUID.randomUUID();
        }
        this.updatedAt = Instant.now();
    }

    @PreUpdate
    public void preUpdate() {
        this.updatedAt = Instant.now();
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }

    public String getOrganizationName() { return organizationName; }
    public void setOrganizationName(String organizationName) { this.organizationName = organizationName; }

    public String getWorkingDays() { return workingDays; }
    public void setWorkingDays(String workingDays) { this.workingDays = workingDays; }

    public String getWeekendDays() { return weekendDays; }
    public void setWeekendDays(String weekendDays) { this.weekendDays = weekendDays; }

    public String getDefaultShiftStart() { return defaultShiftStart; }
    public void setDefaultShiftStart(String defaultShiftStart) { this.defaultShiftStart = defaultShiftStart; }

    public String getDefaultShiftEnd() { return defaultShiftEnd; }
    public void setDefaultShiftEnd(String defaultShiftEnd) { this.defaultShiftEnd = defaultShiftEnd; }

    public int getGracePeriodMinutes() { return gracePeriodMinutes; }
    public void setGracePeriodMinutes(int gracePeriodMinutes) { this.gracePeriodMinutes = gracePeriodMinutes; }

    public int getHalfDayThresholdMinutes() { return halfDayThresholdMinutes; }
    public void setHalfDayThresholdMinutes(int halfDayThresholdMinutes) { this.halfDayThresholdMinutes = halfDayThresholdMinutes; }

    public int getDefaultCasualLeaves() { return defaultCasualLeaves; }
    public void setDefaultCasualLeaves(int defaultCasualLeaves) { this.defaultCasualLeaves = defaultCasualLeaves; }

    public int getDefaultSickLeaves() { return defaultSickLeaves; }
    public void setDefaultSickLeaves(int defaultSickLeaves) { this.defaultSickLeaves = defaultSickLeaves; }

    public String getTimezone() { return timezone; }
    public void setTimezone(String timezone) { this.timezone = timezone; }

    public int getBackupRetentionDays() { return backupRetentionDays; }
    public void setBackupRetentionDays(int backupRetentionDays) { this.backupRetentionDays = backupRetentionDays; }

    public boolean isAutoDailyBackup() { return autoDailyBackup; }
    public void setAutoDailyBackup(boolean autoDailyBackup) { this.autoDailyBackup = autoDailyBackup; }

    public String getUpdatedBy() { return updatedBy; }
    public void setUpdatedBy(String updatedBy) { this.updatedBy = updatedBy; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
