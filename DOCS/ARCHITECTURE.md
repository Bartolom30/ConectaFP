# T081: Arquitectura del Sistema y Prueba de Concepto (PoC)

**Integrantes:** Leo Moreno, Antonio Brenes, Sergio Ropero
**Proyecto:** ConectaFP
**Repositorio:** https://github.com/Bartolom30/ConectaFP
**Rama de la PoC:** `feat/poc-architecture`

---

## 1. Visión general de la arquitectura

ConectaFP es una plataforma web que conecta a estudiantes de Formación Profesional, centros educativos y empresas para gestionar las prácticas (FCT). Para desarrollarla se ha elegido una **arquitectura desacoplada de 4 capas**, en la que cada capa tiene una única responsabilidad y se comunica con la siguiente mediante un contrato bien definido.

| Capa | Responsabilidad | Tecnología elegida |
|---|---|---|
| 1. Presentación | Interfaz de usuario, experiencia de uso y estado visual | React 18 + Vite (SPA, renderizado en cliente) |
| 2. Lógica de negocio | Validación, seguridad, reglas de negocio y API REST | Java 21 + Spring Boot 3 (Controller, Service, Repository) |
| 3. Persistencia | Almacenamiento de datos y acceso mediante ORM | PostgreSQL 15 + Spring Data JPA (Hibernate) |
| 4. Infraestructura | Contenedores, red interna, puertos y proxy inverso | Docker + Docker Compose + Nginx |

### 1.1. Principios que se aplican

* **Separación de responsabilidades:** el Frontend solo pinta datos y gestiona la interacción del usuario. Toda validación, regla de negocio (por ejemplo, que una oferta inactiva no aparezca en las búsquedas, US-04) y acceso a datos está en el Backend.
* **Comunicación sin estado (stateless):** el Backend no guarda sesiones en memoria. Cuando se implemente el inicio de sesión (US-02), cada petición llevará su token en la cabecera `Authorization: Bearer <JWT>`. Así se pueden levantar varias réplicas del Backend sin compartir sesión.
* **Contrato de interfaz:** Frontend y Backend se comunican solo mediante JSON sobre HTTP (API REST versionada en `/api/v1`). Esto permite que Antonio (Backend) y Sergio (Frontend) trabajen en paralelo sobre el mismo contrato.

### 1.2. Flujo de datos de una petición

1. El usuario abre `http://localhost:3000`. Nginx devuelve la SPA de React (HTML, CSS y JavaScript).
2. La SPA llama a una ruta relativa, por ejemplo `GET /api/v1/ofertas?localidad=Sevilla&ciclo=DAW`.
3. Nginx detecta el prefijo `/api/` y reenvía la petición al contenedor `backend:8080` por la red interna de Docker. Como el navegador solo ve un origen (`localhost:3000`), **no hay problemas de CORS**.
4. En Spring Boot, la petición pasa por los middlewares (CORS, validación y, en el futuro, autenticación JWT), llega al **Controller**, que delega en el **Service**, que usa el **Repository**.
5. El Repository ejecuta una consulta SQL sobre PostgreSQL (`database:5432`) apoyada en índices.
6. El Service convierte las entidades en **DTO** y el Controller devuelve un JSON con código HTTP 200 (o 400/500 con un JSON de error homogéneo).
7. React actualiza la interfaz con los datos recibidos.

---

## 2. Diagrama de arquitectura

```mermaid
flowchart TB
    subgraph C1 ["Capa 1 · Presentación"]
        SPA["SPA React 18 + Vite<br/>Contenedores, Componentes, Hooks y servicio apiClient"]
    end

    subgraph C4 ["Capa 4 · Infraestructura"]
        NGINX["frontend · Nginx 1.27<br/>Host :3000 → contenedor :80<br/>Sirve la SPA y hace de proxy inverso<br/>Red interna conectafp_net (bridge)"]

        subgraph C2 ["Capa 2 · Lógica de negocio"]
            MW["backend · Spring Boot 3 / Java 21 · :8080<br/>Middlewares: CORS · Bean Validation · ExceptionHandler · JWT (US-02)"]
            CTRL["Controllers REST<br/>HealthController · OfertaController"]
            SVC["Services<br/>HealthService · OfertaService"]
            REPO["Repositories<br/>Spring Data JPA (Hibernate)"]
        end

        subgraph C3 ["Capa 3 · Persistencia"]
            DB[("database · PostgreSQL 15<br/>:5432 · volumen postgres_data")]
            FILES[("Almacenamiento de CV (US-06)<br/>volumen / almacenamiento externo")]
        end
    end

    MAIL["Servicio externo de correo (SMTP)<br/>confirmaciones · fuera de la PoC"]

    SPA -- "HTTP :3000 · GET /" --> NGINX
    SPA -- "HTTP :3000 · /api/v1/* · JSON (REST)<br/>Authorization: Bearer JWT" --> NGINX
    NGINX -- "proxy_pass a backend:8080" --> MW
    MW --> CTRL --> SVC --> REPO
    REPO -- "JDBC · TCP :5432" --> DB
    SVC -. "Adapter" .-> FILES
    SVC -. "Adapter · SMTP :587" .-> MAIL
```

Versión exportada del diagrama en imagen: [`DOCS/img/arquitectura.png`](img/arquitectura.png).

### 2.1. Contenedores, puertos y redes

| Servicio (contenedor) | Imagen | Puerto host → contenedor | Depende de | Healthcheck |
|---|---|---|---|---|
| `frontend` (`conectafp_frontend`) | Build propio: `node:22-alpine` → `nginx:1.27-alpine` | `3000 → 80` | `backend` *healthy* | – |
| `backend` (`conectafp_backend_api`) | Build propio: `maven:3.9-temurin-21` → `temurin:21-jre-alpine` | `8080 → 8080` | `database` *healthy* | `GET /actuator/health` |
| `database` (`conectafp_postgres_db`) | `postgres:15-alpine` | `5432 → 5432` | – | `pg_isready` |

* Los tres servicios están en la red interna `conectafp_net` y se encuentran por su nombre de servicio (`backend`, `database`), nunca por `localhost`.
* Los puertos `8080` y `5432` se publican en el equipo solo para depuración en el entorno de desarrollo. En producción únicamente se expondría Nginx (con HTTPS en el puerto 443).
* Los datos de PostgreSQL se guardan en el volumen `postgres_data`, y los scripts de `db/init` crean el esquema y los datos semilla la primera vez.
* Las credenciales se leen del archivo `.env` (no se sube al repositorio). La plantilla es `.env.example`.

### 2.2. Protocolos de comunicación

| Origen → Destino | Protocolo | Formato |
|---|---|---|
| Navegador → Nginx | HTTP (HTTPS en producción) | HTML, JS, CSS y JSON |
| Nginx → Backend | HTTP interno (`proxy_pass`) | JSON (API REST `/api/v1`) |
| Backend → PostgreSQL | JDBC sobre TCP `5432` | SQL |
| Autenticación (US-02) | Cabecera `Authorization: Bearer <JWT>` | Token JWT firmado |

---

## 3. Patrones de diseño aplicados

### DT-01 · Arquitectura en capas: Controller, Service y Repository (Backend)

* **Problema que resuelve:** en ConectaFP hay reglas de negocio que se repetirán en varios endpoints: una oferta inactiva no debe salir en las búsquedas (US-04), un estudiante no puede inscribirse dos veces en la misma oferta (US-08), solo un tutor autorizado ve el panel de profesores (US-07). Si esas reglas se escriben dentro de las rutas HTTP junto al SQL, el código se duplica y es difícil de probar.
* **Implementación:** el paquete `es.conectafp` se divide en `controller` (recibe la petición, valida los parámetros y devuelve el código HTTP), `service` (lógica de negocio, por ejemplo `OfertaService` limita el tamaño de página y normaliza los filtros) y `repository` (consultas con Spring Data JPA). Las dependencias van siempre en un sentido: Controller → Service → Repository.
* **Ventaja medible:** la lógica del Service se prueba con tests unitarios sin base de datos (`OfertaServiceTest`, con Mockito).

### DT-02 · Patrón Repository (Backend)

* **Problema que resuelve:** la búsqueda de ofertas por localidad y ciclo (US-05) necesita una consulta con filtros opcionales, paginación y carga de la empresa y el ciclo de cada oferta. No queremos que el resto del código conozca SQL ni Hibernate.
* **Implementación:** `OfertaRepository` define `buscarActivas(localidad, ciclo, pageable)`. Dentro se usa una consulta JPQL con `@EntityGraph` para traer empresa y ciclo en la misma consulta. Si en el futuro cambia la forma de consultar (por ejemplo, búsqueda por texto completo), solo se modifica el repositorio.

### DT-03 · Patrón DTO, Data Transfer Object (Backend)

* **Problema que resuelve:** las entidades contendrán datos sensibles (hash de contraseña, DNI, datos del CV de los estudiantes). Devolverlas directamente en JSON podría exponer datos personales (riesgo RT-03 y RGPD) y además provoca errores de serialización con relaciones *lazy*.
* **Implementación:** el Backend nunca devuelve entidades. `OfertaDTO` solo incluye `id`, `titulo`, `localidad`, `plazas`, `empresa` y `ciclo`. `PageResponseDTO<T>` da una respuesta paginada estable y `ErrorResponseDTO` unifica los errores. En US-01 y US-03 se añadirán `CreateUserDTO` (entrada validada) y `UserResponseDTO` (salida sin `password_hash`).

### DT-04 · Middleware / Cadena de responsabilidad (Backend)

* **Problema que resuelve:** tareas transversales como CORS, validación de parámetros, gestión de errores y, en US-02, autenticación JWT y control de roles (Estudiante, Empresa, Tutor, Administrador) se necesitan en casi todos los endpoints.
* **Implementación:** `CorsConfig` (lista de orígenes permitidos configurable por variable de entorno), Bean Validation (`@Min`, `@Max` en `OfertaController`, que devuelve 400 si se pide `size=999`) y `GlobalExceptionHandler`, que convierte cualquier excepción en un JSON sin trazas internas. El filtro JWT de Spring Security se añadirá en esta misma cadena.

### DT-05 · Adapter (Backend)

* **Problema que resuelve:** ConectaFP depende de servicios externos (correo de confirmación, riesgo RT-06) y de un almacenamiento de archivos para los CV (US-06). Si cambiamos de proveedor no queremos tocar la lógica de negocio.
* **Implementación prevista:** interfaces propias `NotificationPort` y `FileStoragePort`, con adaptadores `SmtpNotificationAdapter` y `LocalFileStorageAdapter` (más adelante, uno para almacenamiento en la nube). Los Services solo conocen la interfaz.

### DT-06 · Contenedor / Presentacional y capa de servicios (Frontend)

* **Problema que resuelve:** si cada pantalla hace sus propios `fetch`, las URLs, el manejo de errores y el token JWT quedarían repartidos por toda la aplicación.
* **Implementación en la PoC:**
  * `services/apiClient.js`: único módulo que conoce la API. Añade la cabecera `Authorization` si hay token y unifica el tratamiento de errores.
  * `hooks/useApi.js`: *custom hook* que gestiona los estados de carga, error y datos, y cancela peticiones antiguas con `AbortController`.
  * `containers/DashboardContainer.jsx` (componente *smart*): obtiene los datos y los pasa por props.
  * `components/HealthStatus.jsx`, `Filters.jsx` y `OfertasTable.jsx` (componentes *dumb*): solo renderizan. Se reutilizarán en el buscador real de US-05.

---

## 4. Estrategia de rendimiento y escalabilidad

| Área | Problema previsto en ConectaFP | Medida aplicada | Cómo se mide |
|---|---|---|---|
| Base de datos | Búsquedas lentas cuando haya muchas ofertas filtradas por localidad y ciclo (RT-08) | Índices `idx_ofertas_activa_localidad`, `idx_ofertas_ciclo` e `idx_ofertas_empresa` | `EXPLAIN` muestra *Index Scan using idx_ofertas_activa_localidad* |
| Base de datos | Problema N+1 al cargar empresa y ciclo de cada oferta | `FetchType.LAZY` por defecto y `@EntityGraph` (JOIN) solo en la búsqueda | 2 consultas SQL por página (datos + recuento) en lugar de 1 + 2N |
| API / Backend | Respuestas enormes al listar todas las ofertas | Paginación obligatoria `?page=0&size=10`, máximo 50 elementos | Petición con `size=999` → HTTP 400. Payload de una página < 50 KB |
| API / Backend | Escalar ante picos (inicio de periodo de FCT) | Diseño *stateless* con JWT, sin sesión en memoria | Se pueden añadir réplicas del contenedor `backend` detrás de Nginx sin cambiar código |
| API / Backend | Tamaño de las respuestas JSON | Compresión `server.compression` en Spring Boot y `gzip` en Nginx | Cabecera `Content-Encoding: gzip` |
| API / Backend (previsto) | Lecturas repetidas de catálogos que casi no cambian (ciclos formativos, localidades) | Caché con `@Cacheable` (Caffeine en memoria y, si hay varias réplicas, Redis) con TTL de 1 hora | Objetivo: tiempo de respuesta p95 < 300 ms en los catálogos |
| Frontend | Tiempo de carga inicial | *Lazy loading* con `React.lazy` y `Suspense`: la tabla de ofertas se descarga en un chunk aparte | `vite build` genera `OfertasTable-*.js` separado del bundle principal |
| Frontend | Una petición por cada tecla en el buscador | *Debouncing* de 400 ms (`useDebounce`) en el filtro de localidad | Una sola petición cuando el usuario deja de escribir |
| Frontend | Descarga repetida de JS y CSS | Archivos con hash en el nombre y `Cache-Control: immutable` de 30 días en Nginx | Segunda visita sin descargar los *assets* |

---

## 5. Validación mediante Prueba de Concepto (PoC)

La PoC es un *Walking Skeleton*: la mínima expresión del sistema completo que demuestra que las 4 capas se comunican de extremo a extremo con datos reales (sin *mocks*).

### 5.1. Elementos verificables

1. **Orquestación (`docker-compose.yml`):** levanta `frontend`, `backend` y `database` en la red `conectafp_net`, con volumen persistente y arranque ordenado por *healthchecks*.
2. **Base de datos:** `db/init/01_schema.sql` crea las tablas `system_status`, `ciclos_formativos`, `empresas` y `ofertas` con sus índices. `db/init/02_seed.sql` inserta el registro *"Conexión DB operativa"* y datos ficticios de prueba.
3. **Backend:**
   * `GET /api/v1/health` consulta la tabla `system_status` y cuenta las ofertas activas.
   * `GET /api/v1/ofertas?localidad=&ciclo=&page=&size=` devuelve ofertas activas paginadas (primer paso de US-05).
4. **Frontend:** al cargar, consume ambos endpoints a través de Nginx y muestra un indicador verde con el estado de las 4 capas y la tabla de ofertas con filtros.

Respuesta real de `GET /api/v1/health`:

```json
{
  "status": "OK",
  "app": "ConectaFP",
  "database": "Conexión DB operativa",
  "ofertasActivas": 5,
  "timestamp": "2026-11-29T13:35:21.193863437Z"
}
```

### 5.2. Estructura de carpetas

```
ConectaFP/
├── docker-compose.yml          # Orquesta frontend + backend + database
├── .env.example                # Plantilla de variables (sin credenciales reales)
├── db/
│   └── init/
│       ├── 01_schema.sql       # Tablas e índices
│       └── 02_seed.sql         # Datos semilla de prueba
├── backend/                    # API REST · Spring Boot 3 · Java 21
│   ├── Dockerfile              # Build multi-etapa (Maven → JRE)
│   ├── pom.xml
│   └── src/main/java/es/conectafp/
│       ├── config/             # CorsConfig (middleware)
│       ├── controller/         # HealthController, OfertaController
│       ├── service/            # HealthService, OfertaService
│       ├── repository/         # SystemStatusRepository, OfertaRepository
│       ├── entity/             # Entidades JPA
│       ├── dto/                # DTO de entrada y salida (Health, Oferta, Page, Error)
│       └── exception/          # GlobalExceptionHandler
├── frontend/                   # SPA · React 18 + Vite
│   ├── Dockerfile              # Build multi-etapa (Node → Nginx)
│   ├── nginx.conf              # Servidor estático + proxy inverso /api
│   └── src/
│       ├── services/           # apiClient.js
│       ├── hooks/              # useApi.js, useDebounce.js
│       ├── containers/         # DashboardContainer.jsx
│       └── components/         # HealthStatus, Filters, OfertasTable
└── DOCS/
    ├── ARCHITECTURE.md         # Este documento
    └── img/                    # Diagrama y capturas de la PoC
```

### 5.3. Instrucciones de arranque

Requisitos: Git y Docker con Docker Compose v2.

```bash
git clone https://github.com/Bartolom30/ConectaFP.git
cd ConectaFP
git checkout feat/poc-architecture
cp .env.example .env            # En Windows (PowerShell): copy .env.example .env
# Editar .env y cambiar DB_PASSWORD
docker compose up --build
```

Comprobación:

| Qué | URL o comando | Resultado esperado |
|---|---|---|
| Estado de los contenedores | `docker compose ps` | `database` y `backend` *healthy*, `frontend` *Up* |
| Aplicación web | http://localhost:3000 | Indicador verde y tabla de ofertas |
| API a través de Nginx | http://localhost:3000/api/v1/health | JSON con `"status": "OK"` |
| API directa | http://localhost:8080/api/v1/ofertas?ciclo=DAW | JSON paginado |
| Parar | `docker compose down` | – |
| Parar y borrar datos (vuelve a cargar la semilla) | `docker compose down -v` | – |

Desarrollo del Frontend sin Docker: con el backend levantado, `cd frontend && npm install && npm run dev` abre Vite en http://localhost:5173. Vite redirige `/api` al puerto 8080 igual que Nginx.

### 5.4. Evidencias de funcionamiento

**Arranque de los contenedores y respuesta del endpoint de verificación:**

![Arranque con Docker Compose](img/poc-terminal.png)

**Frontend consumiendo la API (sin errores de red ni de CORS):**

![Frontend de la PoC](img/poc-frontend.png)

**Filtros por localidad y ciclo (Sevilla + DAW) resueltos en el Backend con paginación:**

![Filtros de la PoC](img/poc-frontend-filtros.png)

### 5.5. Conclusión

La PoC confirma que la arquitectura elegida es viable: el contenedor del Frontend sirve la SPA y hace de proxy hacia el Backend, el Backend consulta datos reales de PostgreSQL siguiendo la estructura Controller · Service · Repository con DTO, y todo se levanta con un solo comando. Sobre esta base se empezará el desarrollo de US-01 (registro de estudiantes) el 30/11/2026, como estaba previsto en la planificación.
