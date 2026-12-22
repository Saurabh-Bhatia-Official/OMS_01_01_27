package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "leave_types")
public class LeaveType {

    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "office_id")
    private Office office;

    @Column(length = 60, nullable = false)
    private String name;

    @Column(length = 20, nullable = false)
    private String code;

    @Column(name = "default_days_per_year", nullable = false)
    private int defaultDaysPerYear = 10;

    @Column(name = "is_paid", nullable = false)
    private boolean paid = true;

    @Column(name = "carry_forward_allowed", nullable = false)
    private boolean carryForwardAllowed = false;

    @Column(name = "max_carry_forward_days", nullable = false)
    private int maxCarryForwardDays = 0;

    @Column(name = "requires_attachment", nullable = false)
    private boolean requiresAttachment = false;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) {
            this.id = "lvt-" + UUID.randomUUID();
        }
        if (this.createdAt == null) {
            this.createdAt = Instant.now();
        }
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }
    public int getDefaultDaysPerYear() { return defaultDaysPerYear; }
    public void setDefaultDaysPerYear(int defaultDaysPerYear) { this.defaultDaysPerYear = defaultDaysPerYear; }
    public boolean isPaid() { return paid; }
    public void setPaid(boolean paid) { this.paid = paid; }
    public boolean isCarryForwardAllowed() { return carryForwardAllowed; }
    public void setCarryForwardAllowed(boolean carryForwardAllowed) { this.carryForwardAllowed = carryForwardAllowed; }
    public int getMaxCarryForwardDays() { return maxCarryForwardDays; }
    public void setMaxCarryForwardDays(int maxCarryForwardDays) { this.maxCarryForwardDays = maxCarryForwardDays; }
    public boolean isRequiresAttachment() { return requiresAttachment; }
    public void setRequiresAttachment(boolean requiresAttachment) { this.requiresAttachment = requiresAttachment; }
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
