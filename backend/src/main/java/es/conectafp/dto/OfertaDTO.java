package es.conectafp.dto;

import es.conectafp.entity.Oferta;

/**
 * DTO plano de una oferta. Solo expone los campos que necesita el Frontend
 * y nunca devuelve la entidad JPA directamente.
 */
public record OfertaDTO(
        Integer id,
        String titulo,
        String localidad,
        Integer plazas,
        String empresa,
        String ciclo) {

    public static OfertaDTO from(Oferta o) {
        return new OfertaDTO(
                o.getId(),
                o.getTitulo(),
                o.getLocalidad(),
                o.getPlazas(),
                o.getEmpresa().getNombre(),
                o.getCiclo().getCodigo());
    }
}
