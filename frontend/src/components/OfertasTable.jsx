export default function OfertasTable({ data, loading, error }) {
  if (loading) return <p className="muted">Cargando ofertas…</p>;
  if (error) return <p className="error">{error.message}</p>;
  if (!data.content.length) return <p className="muted">No hay ofertas que coincidan con los filtros.</p>;

  return (
    <>
      <table>
        <thead>
          <tr><th>Oferta</th><th>Empresa</th><th>Localidad</th><th>Ciclo</th><th>Plazas</th></tr>
        </thead>
        <tbody>
          {data.content.map((o) => (
            <tr key={o.id}>
              <td>{o.titulo}</td><td>{o.empresa}</td><td>{o.localidad}</td>
              <td><span className="tag">{o.ciclo}</span></td><td>{o.plazas}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="muted small">
        Página {data.page + 1} de {data.totalPages} · {data.totalElements} resultado(s)
      </p>
    </>
  );
}
