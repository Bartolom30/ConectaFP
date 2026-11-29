# ConectaFP

Entorno de desarrollo local del proyecto ConectaFP (React + Nginx, Spring Boot y PostgreSQL) con Docker Compose.

La arquitectura y la Prueba de Concepto están documentadas en [`DOCS/ARCHITECTURE.md`](DOCS/ARCHITECTURE.md).

## Requisitos
- Git
- Docker y Docker Compose v2 (`docker compose version`)

## Puesta en marcha
```bash
git clone <URL_DEL_REPOSITORIO>
cd ConectaFP
cp .env.example .env        # En Windows (PowerShell): copy .env.example .env
# Edita .env y cambia DB_PASSWORD
docker compose up --build
```

## Verificación
```bash
docker compose ps           # database y backend (healthy), frontend en estado Up
docker compose logs -f backend
```
- Aplicación web: http://localhost:3000
- API: http://localhost:8080/api/v1/health (también a través de Nginx en http://localhost:3000/api/v1/health)
- PostgreSQL: localhost:5432 (usuario/clave/BD definidos en `.env`)

## Comandos útiles
| Acción | Comando |
|---|---|
| Parar servicios | `docker compose down` |
| Parar y borrar datos de la BD | `docker compose down -v` |
| Reconstruir el backend | `docker compose up -d --build backend` |
| Reconstruir el frontend | `docker compose up -d --build frontend` |
| Acceder a la BD | `docker compose exec database psql -U $DB_USER -d $DB_NAME` |

## Estructura
```
ConectaFP/
├── backend/            # API Spring Boot (Java 21, Maven)
├── frontend/           # SPA React + Vite servida por Nginx
├── db/init/            # Esquema y datos semilla de PostgreSQL
├── DOCS/               # Documentación del proyecto
├── docker-compose.yml
├── .env.example        # Plantilla de variables (sin credenciales reales)
└── .gitignore
```

## Notas
- Nunca subas `.env` al repositorio.
- El backend espera a que PostgreSQL esté `healthy` antes de arrancar.
- Si cambias los scripts de `db/init`, ejecuta `docker compose down -v` para que se vuelvan a cargar.
- Dentro de la red de Docker el backend se conecta a la BD por el host `database`, no `localhost`.
