package es.conectafp.service;

import java.time.Instant;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import es.conectafp.dto.HealthResponseDTO;
import es.conectafp.entity.SystemStatus;
import es.conectafp.repository.OfertaRepository;
import es.conectafp.repository.SystemStatusRepository;

/** Lógica de negocio del chequeo de salud: consulta real a la BD. */
@Service
public class HealthService {

    private final SystemStatusRepository statusRepository;
    private final OfertaRepository ofertaRepository;

    public HealthService(SystemStatusRepository statusRepository, OfertaRepository ofertaRepository) {
        this.statusRepository = statusRepository;
        this.ofertaRepository = ofertaRepository;
    }

    @Transactional(readOnly = true)
    public HealthResponseDTO check() {
        String dbMessage = statusRepository.findByComponent("database")
                .map(SystemStatus::getMessage)
                .orElse("Tabla system_status sin datos");
        long activas = ofertaRepository.countByActivaTrue();
        return new HealthResponseDTO("OK", "ConectaFP", dbMessage, activas, Instant.now());
    }
}
