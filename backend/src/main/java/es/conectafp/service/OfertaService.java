package es.conectafp.service;

import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import es.conectafp.dto.OfertaDTO;
import es.conectafp.dto.PageResponseDTO;
import es.conectafp.repository.OfertaRepository;

@Service
public class OfertaService {

    /** Límite máximo de elementos por página para acotar el tamaño del JSON. */
    public static final int MAX_PAGE_SIZE = 50;

    private final OfertaRepository repository;

    public OfertaService(OfertaRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public PageResponseDTO<OfertaDTO> buscar(String localidad, String ciclo, int page, int size) {
        int safeSize = Math.min(Math.max(size, 1), MAX_PAGE_SIZE);
        var pageable = PageRequest.of(Math.max(page, 0), safeSize, Sort.by("createdAt").descending());
        var result = repository.buscarActivas(blankToNull(localidad), blankToNull(ciclo), pageable);
        return PageResponseDTO.from(result, OfertaDTO::from);
    }

    private static String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
