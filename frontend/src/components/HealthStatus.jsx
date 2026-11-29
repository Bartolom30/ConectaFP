// Componente presentacional (Dumb): solo pinta lo que recibe por props.
export default function HealthStatus({ data, loading, error, onRetry }) {
  if (loading) return <section className="card status pending">Comprobando conexión…</section>;

  if (error) {
    return (
      <section className="card status ko">
        <span className="dot" /> <strong>Sin conexión con la API</strong>
        <p>{error.message}</p>
        <button onClick={onRetry}>Reintentar</button>
      </section>
    );
  }

  return (
    <section className="card status ok">
      <div className="status-title">
        <span className="dot" /> <strong>Sistema operativo: Frontend → Backend → Base de Datos</strong>
      </div>
      <dl>
        <dt>Estado API</dt><dd>{data.status}</dd>
        <dt>Base de datos</dt><dd>{data.database}</dd>
        <dt>Ofertas activas</dt><dd>{data.ofertasActivas}</dd>
        <dt>Timestamp</dt><dd>{new Date(data.timestamp).toLocaleString('es-ES')}</dd>
      </dl>
    </section>
  );
}
