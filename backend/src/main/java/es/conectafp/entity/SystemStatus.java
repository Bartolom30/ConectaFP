package es.conectafp.entity;

import java.time.OffsetDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Entidad JPA de la tabla de verificación {@code system_status}. */
@Entity
@Table(name = "system_status")
public class SystemStatus {

    @Id
    private Integer id;

    @Column(nullable = false, unique = true, length = 50)
    private String component;

    @Column(nullable = false)
    private String message;

    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;

    protected SystemStatus() {
    }

    public Integer getId() { return id; }
    public String getComponent() { return component; }
    public String getMessage() { return message; }
    public OffsetDateTime getUpdatedAt() { return updatedAt; }
}
