package es.conectafp.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import es.conectafp.dto.HealthResponseDTO;
import es.conectafp.service.HealthService;

/** Endpoint de verificación del Walking Skeleton. */
@RestController
public class HealthController {

    private final HealthService healthService;

    public HealthController(HealthService healthService) {
        this.healthService = healthService;
    }

    // /api/health se mantiene por compatibilidad con la Sesión 4
    @GetMapping({"/api/v1/health", "/api/health"})
    public HealthResponseDTO health() {
        return healthService.check();
    }
}
