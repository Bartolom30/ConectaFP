package es.conectafp.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import es.conectafp.entity.SystemStatus;

/** Patrón Repository: encapsula el acceso a la tabla system_status. */
public interface SystemStatusRepository extends JpaRepository<SystemStatus, Integer> {

    Optional<SystemStatus> findByComponent(String component);
}
