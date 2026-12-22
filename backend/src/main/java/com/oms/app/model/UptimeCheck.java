package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "uptime_checks")
public class UptimeCheck {

    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @Column(length = 60, nullable = false)
    private String component;

    @Column(length = 20, nullable = false)
    private String status;

    @Column(name = "response_time_ms", nullable = false)
    private long responseTimeMs = 0;

    @Column(length = 300)
    private String details;

    @Column(name = "checked_at", nullable = false, updatable = false)
    private Instant checkedAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) {
            this.id = "upt-" + UUID.randomUUID();
        }
        if (this.checkedAt == null) {
            this.checkedAt = Instant.now();
        }
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getComponent() { return component; }
    public void setComponent(String component) { this.component = component; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public long getResponseTimeMs() { return responseTimeMs; }
    public void setResponseTimeMs(long responseTimeMs) { this.responseTimeMs = responseTimeMs; }
    public String getDetails() { return details; }
    public void setDetails(String details) { this.details = details; }
    public Instant getCheckedAt() { return checkedAt; }
    public void setCheckedAt(Instant checkedAt) { this.checkedAt = checkedAt; }
}
