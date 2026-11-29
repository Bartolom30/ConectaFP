import { lazy, Suspense, useState } from 'react';
import { healthService, ofertasService } from '../services/apiClient.js';
import { useApi } from '../hooks/useApi.js';
import { useDebounce } from '../hooks/useDebounce.js';
import HealthStatus from '../components/HealthStatus.jsx';
import Filters from '../components/Filters.jsx';

// Lazy Loading: la tabla de ofertas se descarga en un chunk aparte
const OfertasTable = lazy(() => import('../components/OfertasTable.jsx'));

// Componente contenedor (Smart): obtiene los datos y se los pasa a los presentacionales.
export default function DashboardContainer() {
  const health = useApi((signal) => healthService.get(signal));

  const [filters, setFilters] = useState({ localidad: '', ciclo: '' });
  const localidad = useDebounce(filters.localidad);
  const ofertas = useApi(
    (signal) => ofertasService.search({ localidad, ciclo: filters.ciclo, size: 10 }, signal),
    [localidad, filters.ciclo],
  );

  return (
    <>
      <HealthStatus {...health} onRetry={health.reload} />
      <section className="card">
        <h2>Ofertas de prácticas activas</h2>
        <p className="muted">Datos leídos de PostgreSQL a través de GET /api/v1/ofertas</p>
        <Filters value={filters} onChange={setFilters} />
        <Suspense fallback={<p className="muted">Cargando tabla…</p>}>
          <OfertasTable {...ofertas} />
        </Suspense>
      </section>
    </>
  );
}
