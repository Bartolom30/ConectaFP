package es.conectafp.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "empresas")
public class Empresa {

    @Id
    private Integer id;

    @Column(nullable = false, length = 150)
    private String nombre;

    @Column(nullable = false, length = 100)
    private String localidad;

    protected Empresa() {
    }

    public Integer getId() { return id; }
    public String getNombre() { return nombre; }
    public String getLocalidad() { return localidad; }
}
