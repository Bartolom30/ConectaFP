// Capa de servicios: único punto del Frontend que conoce las URLs de la API.
// Usa rutas relativas (/api/...) para que Nginx haga de proxy y no haya CORS.
const API_BASE = import.meta.env.VITE_API_BASE ?? '/api/v1';

async function request(path, { params, signal } = {}) {
  const query = params
    ? '?' + new URLSearchParams(Object.entries(params).filter(([, v]) => v !== '' && v != null))
    : '';
  const headers = { Accept: 'application/json' };
  // Preparado para US-02: el token JWT viajará en cada petición (diseño stateless)
  const token = sessionStorage.getItem('token');
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(`${API_BASE}${path}${query}`, { headers, signal });
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.message || `Error HTTP ${res.status}`);
  }
  return res.json();
}

export const healthService = {
  get: (signal) => request('/health', { signal }),
};

export const ofertasService = {
  search: ({ localidad, ciclo, page = 0, size = 10 }, signal) =>
    request('/ofertas', { params: { localidad, ciclo, page, size }, signal }),
};
