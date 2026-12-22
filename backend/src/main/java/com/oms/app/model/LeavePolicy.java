package com.oms.app.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "leave_policies")
public class LeavePolicy {
    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "office_id")
    private Office office;

    @Column(name = "leave_type_name", length = 60, nullable = false)
    private String leaveTypeName;

    @Column(name = "annual_quota", precision = 6, scale = 2, nullable = false)
    private BigDecimal annualQuota = BigDecimal.valueOf(12.00);

    @Column(name = "accrual_frequency", length = 20, nullable = false)
    private String accrualFrequency = "MONTHLY";

    @Column(name = "accrual_rate", precision = 6, scale = 2, nullable = false)
    private BigDecimal accrualRate = BigDecimal.valueOf(1.00);

    @Column(name = "max_carry_forward", precision = 6, scale = 2, nullable = false)
    private BigDecimal maxCarryForward = BigDecimal.valueOf(5.00);

    @Column(name = "min_tenure_days", nullable = false)
    private int minTenureDays = 0;

    @Column(name = "max_consecutive_days", nullable = false)
    private int maxConsecutiveDays = 15;

    @Column(nullable = false)
    private boolean encashable = false;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) this.id = "lpl-" + UUID.randomUUID();
        Instant now = Instant.now();
        if (this.createdAt == null) this.createdAt = now;
        this.updatedAt = now;
    }

    @PreUpdate
    public void preUpdate() { this.updatedAt = Instant.now(); }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }
    public String getLeaveTypeName() { return leaveTypeName; }
    public void setLeaveTypeName(String leaveTypeName) { this.leaveTypeName = leaveTypeName; }
    public BigDecimal getAnnualQuota() { return annualQuota; }
    public void setAnnualQuota(BigDecimal annualQuota) { this.annualQuota = annualQuota; }
    public String getAccrualFrequency() { return accrualFrequency; }
    public void setAccrualFrequency(String accrualFrequency) { this.accrualFrequency = accrualFrequency; }
    public BigDecimal getAccrualRate() { return accrualRate; }
    public void setAccrualRate(BigDecimal accrualRate) { this.accrualRate = accrualRate; }
    public BigDecimal getMaxCarryForward() { return maxCarryForward; }
    public void setMaxCarryForward(BigDecimal maxCarryForward) { this.maxCarryForward = maxCarryForward; }
    public int getMinTenureDays() { return minTenureDays; }
    public void setMinTenureDays(int minTenureDays) { this.minTenureDays = minTenureDays; }
    public int getMaxConsecutiveDays() { return maxConsecutiveDays; }
    public void setMaxConsecutiveDays(int maxConsecutiveDays) { this.maxConsecutiveDays = maxConsecutiveDays; }
    public boolean isEncashable() { return encashable; }
    public void setEncashable(boolean encashable) { this.encashable = encashable; }
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
