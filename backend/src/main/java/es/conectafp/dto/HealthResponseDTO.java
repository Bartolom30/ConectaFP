package es.conectafp.dto;

import java.time.Instant;

/** DTO de respuesta del endpoint de verificación GET /api/v1/health. */
public record HealthResponseDTO(
        String status,
        String app,
        String database,
        long ofertasActivas,
        Instant timestamp) {
}
