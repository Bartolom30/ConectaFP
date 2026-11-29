package es.conectafp.repository;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import es.conectafp.entity.Oferta;

/**
 * Patrón Repository para las ofertas. La consulta usa los índices
 * idx_ofertas_activa_localidad / idx_ofertas_ciclo y carga empresa y ciclo
 * en la misma consulta (EntityGraph = JOIN) para evitar el problema N+1.
 */
public interface OfertaRepository extends JpaRepository<Oferta, Integer> {

    @EntityGraph(attributePaths = {"empresa", "ciclo"})
    @Query("""
            SELECT o FROM Oferta o
            WHERE o.activa = true
              AND (:localidad IS NULL OR o.localidad = :localidad)
              AND (:ciclo IS NULL OR o.ciclo.codigo = :ciclo)
            """)
    Page<Oferta> buscarActivas(@Param("localidad") String localidad,
                               @Param("ciclo") String ciclo,
                               Pageable pageable);

    long countByActivaTrue();
}
