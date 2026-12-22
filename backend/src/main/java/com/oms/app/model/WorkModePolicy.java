package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "work_mode_policies")
public class WorkModePolicy {
    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "office_id")
    private Office office;

    @Column(length = 120, nullable = false)
    private String name;

    @Column(name = "default_mode", length = 20, nullable = false)
    private String defaultMode = "HYBRID";

    @Column(name = "max_remote_days_per_week", nullable = false)
    private int maxRemoteDaysPerWeek = 2;

    @Column(name = "requires_approval", nullable = false)
    private boolean requiresApproval = true;

    @Column(name = "core_office_days", length = 60)
    private String coreOfficeDays = "TUE,WED";

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) this.id = "wmp-" + UUID.randomUUID();
        if (this.createdAt == null) this.createdAt = Instant.now();
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getDefaultMode() { return defaultMode; }
    public void setDefaultMode(String defaultMode) { this.defaultMode = defaultMode; }
    public int getMaxRemoteDaysPerWeek() { return maxRemoteDaysPerWeek; }
    public void setMaxRemoteDaysPerWeek(int maxRemoteDaysPerWeek) { this.maxRemoteDaysPerWeek = maxRemoteDaysPerWeek; }
    public boolean isRequiresApproval() { return requiresApproval; }
    public void setRequiresApproval(boolean requiresApproval) { this.requiresApproval = requiresApproval; }
    public String getCoreOfficeDays() { return coreOfficeDays; }
    public void setCoreOfficeDays(String coreOfficeDays) { this.coreOfficeDays = coreOfficeDays; }
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
    public Instant getCreatedAt() { return createdAt; }
}
