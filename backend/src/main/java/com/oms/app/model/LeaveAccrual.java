package com.oms.app.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "leave_accruals", uniqueConstraints = {
        @UniqueConstraint(name = "uq_leave_accrual_user_policy_period", columnNames = {"policy_id", "user_id", "period_label"})
})
public class LeaveAccrual {
    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "policy_id", nullable = false)
    private LeavePolicy policy;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "office_id", nullable = false)
    private Office office;

    @Column(name = "period_label", length = 20, nullable = false)
    private String periodLabel;

    @Column(name = "accrued_days", precision = 6, scale = 2, nullable = false)
    private BigDecimal accruedDays = BigDecimal.ZERO;

    @Column(name = "carried_forward_days", precision = 6, scale = 2, nullable = false)
    private BigDecimal carriedForwardDays = BigDecimal.ZERO;

    @Column(length = 255)
    private String notes;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) this.id = "acc-" + UUID.randomUUID();
        if (this.createdAt == null) this.createdAt = Instant.now();
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public LeavePolicy getPolicy() { return policy; }
    public void setPolicy(LeavePolicy policy) { this.policy = policy; }
    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }
    public Office getOffice() { return office; }
    public void setOffice(Office office) { this.office = office; }
    public String getPeriodLabel() { return periodLabel; }
    public void setPeriodLabel(String periodLabel) { this.periodLabel = periodLabel; }
    public BigDecimal getAccruedDays() { return accruedDays; }
    public void setAccruedDays(BigDecimal accruedDays) { this.accruedDays = accruedDays; }
    public BigDecimal getCarriedForwardDays() { return carriedForwardDays; }
    public void setCarriedForwardDays(BigDecimal carriedForwardDays) { this.carriedForwardDays = carriedForwardDays; }
    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
    public Instant getCreatedAt() { return createdAt; }
}
