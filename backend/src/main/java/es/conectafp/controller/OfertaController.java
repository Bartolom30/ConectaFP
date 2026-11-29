package es.conectafp.controller;

import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import es.conectafp.dto.OfertaDTO;
import es.conectafp.dto.PageResponseDTO;
import es.conectafp.service.OfertaService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

/** GET /api/v1/ofertas?localidad=Sevilla&ciclo=DAW&page=0&size=10 */
@Validated
@RestController
@RequestMapping("/api/v1/ofertas")
public class OfertaController {

    private final OfertaService ofertaService;

    public OfertaController(OfertaService ofertaService) {
        this.ofertaService = ofertaService;
    }

    @GetMapping
    public PageResponseDTO<OfertaDTO> listar(
            @RequestParam(required = false) String localidad,
            @RequestParam(required = false) String ciclo,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "10") @Min(1) @Max(OfertaService.MAX_PAGE_SIZE) int size) {
        return ofertaService.buscar(localidad, ciclo, page, size);
    }
}
