package com.oms.app.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "meeting_rooms", uniqueConstraints = {
        @UniqueConstraint(name = "uq_meeting_room_office_name", columnNames = {"office_id", "name"})
})
public class MeetingRoom {

    @Id
    @Column(length = 64, nullable = false)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "office_id", nullable = false)
    private Office office;

    @Column(length = 120, nullable = false)
    private String name;

    @Column(name = "floor_or_wing", length = 80)
    private String floorOrWing;

    @Column(nullable = false)
    private int capacity = 8;

    @Column(length = 300)
    private String amenities;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        if (this.id == null || this.id.isBlank()) {
            this.id = "rm-" + UUID.randomUUID();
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
    public String getFloorOrWing() { return floorOrWing; }
    public void setFloorOrWing(String floorOrWing) { this.floorOrWing = floorOrWing; }
    public int getCapacity() { return capacity; }
    public void setCapacity(int capacity) { this.capacity = capacity; }
    public String getAmenities() { return amenities; }
    public void setAmenities(String amenities) { this.amenities = amenities; }
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
