package es.conectafp.entity;

import java.time.OffsetDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/** Oferta de prácticas publicada por una empresa para un ciclo formativo. */
@Entity
@Table(name = "ofertas")
public class Oferta {

    @Id
    private Integer id;

    @Column(nullable = false, length = 150)
    private String titulo;

    @Column(columnDefinition = "text")
    private String descripcion;

    @Column(nullable = false, length = 100)
    private String localidad;

    @Column(nullable = false)
    private Integer plazas;

    @Column(nullable = false)
    private Boolean activa;

    // LAZY por defecto: el repositorio decide cuándo cargarlas con JOIN (evita N+1)
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "empresa_id", nullable = false)
    private Empresa empresa;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "ciclo_id", nullable = false)
    private CicloFormativo ciclo;

    @Column(name = "created_at", nullable = false)
    private OffsetDateTime createdAt;

    protected Oferta() {
    }

    public Integer getId() { return id; }
    public String getTitulo() { return titulo; }
    public String getDescripcion() { return descripcion; }
    public String getLocalidad() { return localidad; }
    public Integer getPlazas() { return plazas; }
    public Boolean getActiva() { return activa; }
    public Empresa getEmpresa() { return empresa; }
    public CicloFormativo getCiclo() { return ciclo; }
    public OffsetDateTime getCreatedAt() { return createdAt; }
}
