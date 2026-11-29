package es.conectafp.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import es.conectafp.entity.Oferta;
import es.conectafp.repository.OfertaRepository;

class OfertaServiceTest {

    private final OfertaRepository repository = mock(OfertaRepository.class);
    private final OfertaService service = new OfertaService(repository);

    @Test
    void limitaElTamanoDePaginaYNormalizaFiltrosVacios() {
        when(repository.buscarActivas(any(), any(), any())).thenReturn(Page.<Oferta>empty());

        var result = service.buscar("  ", "DAW", 0, 500);

        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(repository).buscarActivas(isNull(), eq("DAW"), pageable.capture());
        assertThat(pageable.getValue().getPageSize()).isEqualTo(OfertaService.MAX_PAGE_SIZE);
        assertThat(result.content()).isEmpty();
    }
}
