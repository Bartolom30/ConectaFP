package es.conectafp.dto;

import java.util.List;
import java.util.function.Function;

import org.springframework.data.domain.Page;

/** Envoltorio estable para respuestas paginadas (no expone la clase Page de Spring). */
public record PageResponseDTO<T>(
        List<T> content,
        int page,
        int size,
        long totalElements,
        int totalPages) {

    public static <E, T> PageResponseDTO<T> from(Page<E> page, Function<E, T> mapper) {
        return new PageResponseDTO<>(
                page.getContent().stream().map(mapper).toList(),
                page.getNumber(),
                page.getSize(),
                page.getTotalElements(),
                page.getTotalPages());
    }
}
