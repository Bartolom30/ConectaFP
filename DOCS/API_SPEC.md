# T101: Diseño de APIs y Contratos de Interfaz

**Integrantes:** Leo Moreno, Antonio Brenes, Sergio Ropero
**Proyecto:** ConectaFP
**Repositorio:** https://github.com/Bartolom30/ConectaFP
**Contrato:** [`API/openapi.yaml`](../API/openapi.yaml) (OpenAPI 3.0.3)

---

## 1. Estilo arquitectónico y convenciones

### 1.1. Por qué REST (y no GraphQL)

Hemos seguido la metodología **Design-First**: antes de programar los controladores de Spring Boot y las pantallas de React, el equipo ha acordado el contrato completo en `API/openapi.yaml`. Así Antonio (Backend) y Sergio (Frontend) pueden trabajar en paralelo, el Frontend puede usar un servidor *mock* (Prism) desde el primer día y Leo (DevOps) puede publicar la documentación en Docker Compose.

Elegimos una API **RESTful** por estos motivos:

* **Encaja con el dominio.** ConectaFP gira en torno a pocos recursos bien definidos (usuarios, empresas, ofertas, candidaturas y catálogos) que ya están modelados como tablas en la Sesión 9. Un CRUD por recurso se traduce casi uno a uno a REST.
* **Encaja con el stack.** Spring Boot 3 (Spring Web, Spring Security, Bean Validation) y la PoC de la Sesión 8 ya siguen este estilo. GraphQL añadiría otra librería y otra forma de autorizar consultas sin aportar ventajas, porque las pantallas del MVP no necesitan combinar muchos recursos en una sola petición.
* **Caché y semántica HTTP.** Los catálogos y el buscador público son `GET` cacheables, y los códigos HTTP (201, 204, 409...) ya expresan el resultado sin inventar un formato propio.

### 1.2. Convenciones aplicadas

| Convención | Regla | Ejemplo |
|---|---|---|
| Ruta base y versionado | Versión mayor en la URL. Un cambio incompatible crea `/api/v2` y `/api/v1` se mantiene mientras haya clientes | `/api/v1/ofertas` |
| Recursos | Sustantivos en plural, en minúsculas y con guiones (*kebab-case*). Nunca verbos en la URL | `/ciclos-formativos`, `/candidaturas` |
| Jerarquía | Como máximo un nivel de anidamiento, solo cuando el hijo no tiene sentido sin el padre | `/ofertas/{id}/candidaturas` |
| Recurso del usuario actual | `me` en lugar del id, que se toma del JWT. Evita que un usuario pida datos de otro cambiando el id | `/estudiantes/me/favoritos` |
| Acciones de negocio | Se modelan como cambio de estado (`PATCH`) o como subrecurso, no como verbo | `PATCH /candidaturas/{id}` con `{"estado":"ENTREVISTA"}`; `PUT /empresas/{id}/validacion` |
| Verbos HTTP | `GET` lee, `POST` crea (201 + cabecera `Location`), `PUT` sustituye completo, `PATCH` cambia el estado, `DELETE` borra (204) | |
| Idempotencia | `PUT` y `DELETE` son idempotentes. Guardar un favorito es `PUT` porque repetirlo no lo duplica (PK compuesta en BD) | `PUT /estudiantes/me/favoritos/42` |
| JSON | `camelCase`, sin tildes en los nombres de campo, fechas ISO 8601 (`2027-03-15`, `2026-12-20T10:15:30Z`) | `fechaLimite`, `razonSocial` |
| Enumerados | Mismos valores que los `ENUM` de PostgreSQL de la Sesión 9 | `ACTIVA`, `EN_REVISION`, `HIBRIDA` |

### 1.3. Paginación, filtrado y ordenación

Todas las colecciones que pueden crecer están paginadas. Usamos el mismo formato que ya devuelve la PoC (`PageResponseDTO` de Spring), para que el Frontend no tenga que cambiar.

| Parámetro | Valor por defecto | Regla |
|---|---|---|
| `page` | `0` | Número de página empezando en 0 |
| `size` | `10` | Entre 1 y 50. Un valor mayor devuelve `400 VALIDATION_ERROR` (protege la BD, riesgo RT-08) |
| `sort` | Depende del recurso (`createdAt,desc` en ofertas) | `campo,asc` o `campo,desc`. Solo se admiten los campos enumerados en el contrato |
| Filtros | Opcionales y combinados con AND | `?q=react&localidad=Sevilla&modalidad=HIBRIDA&cicloId=3&remunerada=true` |

Respuesta paginada:

```json
{
  "content": [ { "id": 42, "titulo": "Prácticas de desarrollo web frontend (React)" } ],
  "page": 0,
  "size": 10,
  "totalElements": 37,
  "totalPages": 4
}
```

Los filtros del buscador (RF-07) aprovechan los índices creados en la Sesión 9: `idx_ofertas_activas_filtro` (localidad, modalidad y fecha de inicio de las ofertas activas) y el índice GIN `idx_ofertas_fts` para el texto libre `q`. Los catálogos pequeños (`/sectores`, `/habilidades`) se devuelven como lista sin paginar.

### 1.4. Recursos y coherencia con la base de datos (Sesión 9)

| Recurso API | Tablas de `init.sql` | Requisitos |
|---|---|---|
| `/auth` | `usuarios`, `tokens_accion` | RF-01, RF-02 |
| `/estudiantes` | `estudiantes`, `estudiante_habilidades`, `estudiante_idiomas`, `favoritos` | RF-03, RF-08 |
| `/empresas` | `empresas` | RF-04, RF-05 |
| `/ofertas` | `ofertas`, `oferta_ciclos` | RF-06, RF-07 |
| `/candidaturas` | `candidaturas`, `historial_candidatura` | RF-09, RF-10 |
| `/tutores` | `tutores` | Panel del tutor (RF-11, base para la fase 2) |
| `/centros`, `/ciclos-formativos`, `/sectores`, `/habilidades` | Tablas de catálogo | Datos maestros de los formularios |
| `/usuarios` | `usuarios`, `administradores` | Administración y derecho de supresión (RGPD) |

La tabla `notificaciones` no tiene endpoint: la escribe el Backend cuando envía un correo (registro, decisión de validación, nueva candidatura o cambio de estado) y sirve de registro interno.

Las restricciones de la BD se repiten en los esquemas para que el error llegue antes y con un mensaje claro: longitudes `VARCHAR` (`maxLength`), `CHECK` del CIF (`pattern`), `numero_plazas >= 1` (`minimum`), `curso BETWEEN 1 AND 2`, tamaño máximo del CV de 5 MB y `consentimientoRgpd` que solo puede ser `true`.

---

## 2. Seguridad y autenticación

### 2.1. Flujo de obtención y envío del JWT

```mermaid
sequenceDiagram
    participant U as SPA React
    participant N as Nginx
    participant B as Spring Boot
    participant D as PostgreSQL
    U->>N: POST /api/v1/auth/login {email, password}
    N->>B: proxy_pass
    B->>D: SELECT usuario por email
    B->>B: bcrypt.matches(password, password_hash)
    B-->>U: 200 {accessToken, tokenType: "Bearer", expiresIn: 3600, usuario}
    Note over U: Guarda el token en memoria (apiClient.js)
    U->>N: GET /api/v1/estudiantes/me<br/>Authorization: Bearer eyJ...
    N->>B: proxy_pass
    B->>B: Filtro JWT: firma, caducidad y rol
    B-->>U: 200 EstudianteResponseDTO
```

1. **Registro** (`POST /auth/registro/estudiantes` o `/empresas`). Es obligatorio aceptar el RGPD. La contraseña se guarda como hash bcrypt (coste ≥ 10) y se envía un correo con un token de verificación de un solo uso (24 h, en BD solo se guarda su SHA-256).
2. **Verificación** (`POST /auth/verificaciones-email`). Hasta verificar el correo, el login devuelve `403 EMAIL_NO_VERIFICADO`.
3. **Login** (`POST /auth/login`). Devuelve un JWT firmado con HS256 y una caducidad de 60 minutos. Contiene `sub` (id), `email`, `rol`, `iat` y `exp`. Tras 5 intentos fallidos la cuenta se bloquea 15 minutos (`423 AUTH_ACCOUNT_LOCKED`), usando las columnas `intentos_fallidos` y `bloqueado_hasta`.
4. **Peticiones protegidas.** El servicio `apiClient.js` del Frontend añade `Authorization: Bearer <token>` a todas las llamadas. Si recibe `401`, borra el token y lleva al usuario al login.
5. **Recuperación de contraseña** (`POST /auth/recuperaciones-password` y `POST /auth/restablecimientos-password`). La primera responde siempre `202` para no revelar qué correos están registrados.

La API no guarda sesión en el servidor (*stateless*), así que se pueden añadir réplicas del Backend sin compartir estado. En el contrato el esquema se declara así:

```yaml
components:
  securitySchemes:
    BearerAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT
security:
  - BearerAuth: []     # por defecto todo requiere token
```

Las rutas públicas lo anulan con `security: []`, y las que sirven a la vez a invitados y usuarios (por ejemplo, `GET /ofertas/{id}`) usan `security: [{}, {BearerAuth: []}]`.

### 2.2. Control de acceso por roles (RBAC)

| Rol | Qué puede hacer |
|---|---|
| Invitado (sin token) | Registrarse, iniciar sesión, buscar ofertas activas, ver empresas aprobadas y los catálogos |
| `ESTUDIANTE` | Gestionar su perfil, CV, favoritos y candidaturas; postularse a ofertas |
| `EMPRESA` | Gestionar su perfil; si está `APROBADA`, publicar y gestionar sus ofertas y cambiar el estado de las candidaturas recibidas |
| `TUTOR` | Consultar los alumnos de su centro y sus candidaturas |
| `ADMINISTRADOR` | Validar empresas, dar de alta tutores, mantener los catálogos y gestionar usuarios |

El control se hace en dos niveles en Spring Security:

* **Por rol:** `@PreAuthorize("hasRole('EMPRESA')")` en el controlador. Si el rol no coincide se devuelve `403 ACCESS_DENIED_ROLE`.
* **Por propiedad del recurso:** en el Service se comprueba que la oferta es de la empresa del token, que la candidatura es del estudiante, etc. Si no lo es, `403 ACCESS_DENIED_OWNER`. Para no revelar que existen, los recursos no públicos de otros usuarios (empresas no aprobadas, ofertas pausadas) devuelven `404`.

### 2.3. Datos sensibles que nunca salen de la API

Los DTO de salida (`...ResponseDTO`) están separados de los de entrada (`Create...DTO`, `Update...DTO`) y de las entidades JPA. Ninguna respuesta incluye `password_hash`, `token_hash`, `intentos_fallidos`, `bloqueado_hasta` ni `cv_ruta`. Del CV solo se expone `tieneCv`, y el fichero se descarga por un endpoint que comprueba permisos. El email de una empresa solo lo ven ella misma y el administrador.

---

## 3. Catálogo de endpoints

El contrato define **60 operaciones sobre 38 rutas**. Todas las rutas empiezan por `/api/v1`. Además de los códigos indicados, cualquier operación puede devolver `500 INTERNAL_ERROR` con el mismo formato de error.

Notas de la columna de roles:
¹ EMPRESA solo si el estudiante se ha postulado a una de sus ofertas.
² TUTOR solo para alumnos de su mismo centro.
³ EMPRESA propietaria de la oferta.
⁴ El estudiante autor, la empresa de la oferta y el tutor del centro del estudiante.

**Sistema**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/health` | Público | Estado de la API y de la base de datos | 200, 503 |

**Autenticación**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `POST` | `/api/v1/auth/registro/estudiantes` | Público | Registrar una cuenta de estudiante | 201, 400, 409 |
| `POST` | `/api/v1/auth/registro/empresas` | Público | Registrar una cuenta de empresa | 201, 400, 409 |
| `POST` | `/api/v1/auth/login` | Público | Iniciar sesión y obtener el token JWT | 200, 400, 401, 403, 423 |
| `GET` | `/api/v1/auth/me` | Autenticado | Datos del usuario autenticado | 200, 401 |
| `POST` | `/api/v1/auth/verificaciones-email` | Público | Verificar el correo con el token recibido | 204, 400 |
| `POST` | `/api/v1/auth/recuperaciones-password` | Público | Solicitar la recuperación de contraseña | 202, 400 |
| `POST` | `/api/v1/auth/restablecimientos-password` | Público | Establecer una nueva contraseña con el token de recuperación | 204, 400 |

**Estudiantes**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/estudiantes/me` | ESTUDIANTE | Consultar mi perfil de estudiante | 200, 401, 403 |
| `PUT` | `/api/v1/estudiantes/me` | ESTUDIANTE | Actualizar mi perfil de estudiante | 200, 400, 401, 403, 404 |
| `GET` | `/api/v1/estudiantes/me/cv` | ESTUDIANTE | Descargar mi CV | 200, 401, 403, 404 |
| `PUT` | `/api/v1/estudiantes/me/cv` | ESTUDIANTE | Subir o reemplazar mi CV (PDF, máximo 5 MB) | 200, 400, 401, 403, 413, 415 |
| `DELETE` | `/api/v1/estudiantes/me/cv` | ESTUDIANTE | Eliminar mi CV | 204, 401, 403, 404 |
| `GET` | `/api/v1/estudiantes/me/favoritos` | ESTUDIANTE | Listar mis ofertas favoritas | 200, 400, 401, 403 |
| `PUT` | `/api/v1/estudiantes/me/favoritos/{ofertaId}` | ESTUDIANTE | Guardar una oferta en favoritos | 204, 401, 403, 404 |
| `DELETE` | `/api/v1/estudiantes/me/favoritos/{ofertaId}` | ESTUDIANTE | Quitar una oferta de favoritos | 204, 401, 403, 404 |
| `GET` | `/api/v1/estudiantes/me/candidaturas` | ESTUDIANTE | Listar mis candidaturas | 200, 400, 401, 403 |
| `GET` | `/api/v1/estudiantes/{id}` | EMPRESA¹, TUTOR², ADMIN | Consultar el perfil de un estudiante | 200, 401, 403, 404 |
| `GET` | `/api/v1/estudiantes/{id}/cv` | EMPRESA¹, TUTOR², ADMIN | Descargar el CV de un estudiante | 200, 401, 403, 404 |

**Empresas**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/empresas` | Público (ADMIN filtra estado) | Listar empresas | 200, 400, 403 |
| `GET` | `/api/v1/empresas/me` | EMPRESA | Consultar mi perfil de empresa | 200, 401, 403 |
| `PUT` | `/api/v1/empresas/me` | EMPRESA | Actualizar mi perfil de empresa | 200, 400, 401, 403, 404 |
| `GET` | `/api/v1/empresas/me/ofertas` | EMPRESA | Listar las ofertas de mi empresa (en cualquier estado) | 200, 400, 401, 403 |
| `GET` | `/api/v1/empresas/{id}` | Público | Consultar el perfil público de una empresa | 200, 404 |
| `PUT` | `/api/v1/empresas/{id}/validacion` | ADMIN | Aprobar o rechazar una empresa | 200, 400, 401, 403, 404, 409 |

**Ofertas**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/ofertas` | Público | Buscar y filtrar ofertas activas | 200, 400 |
| `POST` | `/api/v1/ofertas` | EMPRESA validada | Publicar una oferta de prácticas | 201, 400, 401, 403, 404 |
| `GET` | `/api/v1/ofertas/{id}` | Público | Consultar el detalle de una oferta | 200, 404 |
| `PUT` | `/api/v1/ofertas/{id}` | EMPRESA³ | Modificar una oferta | 200, 400, 401, 403, 404, 409 |
| `PATCH` | `/api/v1/ofertas/{id}` | EMPRESA³, ADMIN | Cambiar el estado de una oferta (pausar, reactivar o cerrar) | 200, 400, 401, 403, 404, 409 |
| `DELETE` | `/api/v1/ofertas/{id}` | EMPRESA³, ADMIN | Eliminar una oferta | 204, 401, 403, 404, 409 |
| `GET` | `/api/v1/ofertas/{id}/candidaturas` | EMPRESA³, ADMIN | Listar las candidaturas recibidas en una oferta | 200, 400, 401, 403, 404 |
| `POST` | `/api/v1/ofertas/{id}/candidaturas` | ESTUDIANTE | Postularse a una oferta | 201, 400, 401, 403, 404, 409, 422 |

**Candidaturas**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/candidaturas/{id}` | Implicados⁴, ADMIN | Consultar una candidatura | 200, 401, 403, 404 |
| `PATCH` | `/api/v1/candidaturas/{id}` | EMPRESA³ | Cambiar el estado de una candidatura | 200, 400, 401, 403, 404, 409 |
| `DELETE` | `/api/v1/candidaturas/{id}` | ESTUDIANTE (autor) | Retirar mi candidatura | 204, 401, 403, 404, 409 |
| `GET` | `/api/v1/candidaturas/{id}/historial` | Implicados⁴, ADMIN | Consultar el historial de estados de una candidatura | 200, 401, 403, 404 |

**Tutores**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/tutores` | ADMIN | Listar tutores | 200, 400, 401, 403 |
| `POST` | `/api/v1/tutores` | ADMIN | Dar de alta un tutor de centro | 201, 400, 401, 403, 404, 409 |
| `GET` | `/api/v1/tutores/me/estudiantes` | TUTOR | Listar los alumnos de mi centro y el resumen de sus candidaturas | 200, 400, 401, 403 |

**Catálogos**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/centros` | Público | Listar centros educativos | 200, 400 |
| `POST` | `/api/v1/centros` | ADMIN | Crear un centro educativo | 201, 400, 401, 403, 409 |
| `GET` | `/api/v1/centros/{id}` | Público | Consultar un centro educativo | 200, 404 |
| `PUT` | `/api/v1/centros/{id}` | ADMIN | Modificar un centro educativo | 200, 400, 401, 403, 404, 409 |
| `DELETE` | `/api/v1/centros/{id}` | ADMIN | Eliminar un centro educativo | 204, 401, 403, 404, 409 |
| `GET` | `/api/v1/ciclos-formativos` | Público | Listar ciclos formativos | 200, 400 |
| `POST` | `/api/v1/ciclos-formativos` | ADMIN | Crear un ciclo formativo | 201, 400, 401, 403, 409 |
| `GET` | `/api/v1/ciclos-formativos/{id}` | Público | Consultar un ciclo formativo | 200, 404 |
| `PUT` | `/api/v1/ciclos-formativos/{id}` | ADMIN | Modificar un ciclo formativo | 200, 400, 401, 403, 404, 409 |
| `DELETE` | `/api/v1/ciclos-formativos/{id}` | ADMIN | Eliminar un ciclo formativo | 204, 401, 403, 404, 409 |
| `GET` | `/api/v1/sectores` | Público | Listar sectores de actividad | 200 |
| `POST` | `/api/v1/sectores` | ADMIN | Crear un sector | 201, 400, 401, 403, 409 |
| `PUT` | `/api/v1/sectores/{id}` | ADMIN | Renombrar un sector | 200, 400, 401, 403, 404, 409 |
| `DELETE` | `/api/v1/sectores/{id}` | ADMIN | Eliminar un sector | 204, 401, 403, 404, 409 |
| `GET` | `/api/v1/habilidades` | Público | Listar habilidades | 200, 400 |
| `POST` | `/api/v1/habilidades` | ADMIN | Crear una habilidad | 201, 400, 401, 403, 409 |
| `DELETE` | `/api/v1/habilidades/{id}` | ADMIN | Eliminar una habilidad | 204, 401, 403, 404, 409 |

**Administración**

| Método | Ruta | Rol permitido | Descripción | Códigos HTTP |
|---|---|---|---|---|
| `GET` | `/api/v1/usuarios` | ADMIN | Listar usuarios | 200, 400, 401, 403 |
| `DELETE` | `/api/v1/usuarios/me` | ESTUDIANTE, EMPRESA, TUTOR | Eliminar mi cuenta (derecho de supresión RGPD) | 204, 401, 403 |
| `DELETE` | `/api/v1/usuarios/{id}` | ADMIN | Eliminar un usuario | 204, 401, 403, 404, 409 |

### 3.1. Cobertura de los requisitos del MVP

| Requisito | Endpoints que lo cubren |
|---|---|
| RF-01 Registro e inicio de sesión | `POST /auth/registro/estudiantes`, `POST /auth/registro/empresas`, `POST /auth/login`, `POST /auth/verificaciones-email`, `GET /auth/me` |
| RF-02 Recuperación de contraseña | `POST /auth/recuperaciones-password`, `POST /auth/restablecimientos-password` |
| RF-03 Perfil de estudiante | `GET/PUT /estudiantes/me`, `GET/PUT/DELETE /estudiantes/me/cv`, `GET /estudiantes/{id}` |
| RF-04 Perfil de empresa | `GET/PUT /empresas/me`, `GET /empresas`, `GET /empresas/{id}` |
| RF-05 Validación de empresas | `GET /empresas?estadoValidacion=PENDIENTE`, `PUT /empresas/{id}/validacion` |
| RF-06 Publicación y gestión de ofertas | `POST /ofertas`, `PUT/PATCH/DELETE /ofertas/{id}`, `GET /empresas/me/ofertas` |
| RF-07 Búsqueda y filtrado | `GET /ofertas` (filtros, paginación y orden), `GET /ofertas/{id}`, catálogos |
| RF-08 Ofertas favoritas | `GET /estudiantes/me/favoritos`, `PUT/DELETE /estudiantes/me/favoritos/{ofertaId}` |
| RF-09 Postulación | `POST /ofertas/{id}/candidaturas` |
| RF-10 Gestión de candidaturas | `GET /ofertas/{id}/candidaturas`, `GET /estudiantes/me/candidaturas`, `GET/PATCH/DELETE /candidaturas/{id}`, `GET /candidaturas/{id}/historial` |

---

## 4. Gestión estandarizada de errores

### 4.1. Estructura JSON

Todas las respuestas 4xx y 5xx usan el esquema único `ErrorResponse`, definido una sola vez en `components/schemas` y reutilizado mediante `components/responses` (`BadRequest`, `Unauthorized`, `Forbidden`, `NotFound`, `Conflict`...). Amplía el `ErrorResponseDTO` de la PoC con `code`, `path` y `details`. El `GlobalExceptionHandler` del Backend lo genera y nunca incluye trazas internas.

```json
{
  "timestamp": "2026-12-20T10:15:30Z",
  "status": 400,
  "error": "Bad Request",
  "code": "VALIDATION_ERROR",
  "message": "La petición contiene campos no válidos",
  "path": "/api/v1/ofertas",
  "details": [
    { "field": "duracionHoras", "issue": "debe ser mayor que 0" },
    { "field": "fechaLimite", "issue": "no puede ser posterior a fechaInicio" }
  ]
}
```

| Campo | Uso |
|---|---|
| `status`, `error` | Código HTTP y su frase estándar |
| `code` | Código de negocio estable. El Frontend decide qué mensaje mostrar con él, sin depender del texto |
| `message` | Mensaje en español apto para el usuario |
| `path` | Ruta que falló |
| `details` | Errores campo a campo, solo en `400 VALIDATION_ERROR`. El formulario de React los pinta junto a cada campo |

### 4.2. Uso de los códigos HTTP

| Código | Cuándo se usa en ConectaFP |
|---|---|
| `200 OK` | Lectura o modificación correcta con cuerpo |
| `201 Created` | Alta de recurso. Incluye la cabecera `Location` |
| `202 Accepted` | Solicitud de recuperación de contraseña (se procesa por correo) |
| `204 No Content` | Borrado, favoritos y operaciones sin cuerpo de respuesta |
| `400 Bad Request` | Validación del cuerpo o de los parámetros, o token de correo no válido |
| `401 Unauthorized` | Falta el JWT, está caducado o las credenciales son incorrectas |
| `403 Forbidden` | El rol no tiene permiso, el recurso es de otro usuario, empresa no validada o email sin verificar |
| `404 Not Found` | El recurso no existe (o no es visible para quien lo pide) |
| `409 Conflict` | Choque con el estado actual o con una restricción `UNIQUE`/`FOREIGN KEY` |
| `413` / `415` | CV de más de 5 MB o que no es PDF |
| `422 Unprocessable Entity` | Petición bien formada que incumple una regla de negocio del estudiante (perfil incompleto, ciclo no admitido) |
| `423 Locked` | Cuenta bloqueada 15 minutos por 5 intentos fallidos |
| `503 Service Unavailable` | La base de datos no responde (`/health`) |

### 4.3. Catálogo de códigos de negocio

| `code` | HTTP | Cuándo ocurre |
|---|---|---|
| `VALIDATION_ERROR` | 400 | Un campo incumple el esquema (vacío, longitud, formato, rango, `fechaLimite > fechaInicio`...) |
| `TOKEN_INVALIDO` | 400 | Token de verificación o recuperación caducado, usado o inexistente |
| `AUTH_INVALID_CREDENTIALS` | 401 | Email o contraseña incorrectos en `/auth/login` |
| `AUTH_TOKEN_INVALID` | 401 | JWT ausente, mal firmado o caducado |
| `EMAIL_NO_VERIFICADO` | 403 | Login antes de verificar el correo |
| `ACCESS_DENIED_ROLE` | 403 | El rol del token no puede usar el endpoint |
| `ACCESS_DENIED_OWNER` | 403 | El recurso pertenece a otro usuario |
| `EMPRESA_NO_VALIDADA` | 403 | Empresa `PENDIENTE` o `RECHAZADA` intenta publicar una oferta (RF-05) |
| `RESOURCE_NOT_FOUND` | 404 | El id indicado no existe |
| `EMAIL_YA_REGISTRADO` | 409 | Registro con un email ya usado (`UNIQUE usuarios.email`) |
| `CIF_YA_REGISTRADO` | 409 | Registro de empresa con un CIF ya usado |
| `CODIGO_DUPLICADO` | 409 | Centro, ciclo, sector o habilidad con código o nombre repetido |
| `EMPRESA_YA_VALIDADA` | 409 | Se intenta validar una empresa que ya no está `PENDIENTE` |
| `OFERTA_NO_DISPONIBLE` | 409 | Postulación a una oferta pausada, cerrada o fuera de plazo |
| `OFERTA_CERRADA` | 409 | Se intenta reabrir una oferta `CERRADA` |
| `OFERTA_CON_CANDIDATURAS` | 409 | Borrar una oferta que ya tiene candidaturas (debe cerrarse) |
| `PLAZAS_INSUFICIENTES` | 409 | `numeroPlazas` menor que las candidaturas ya aceptadas |
| `CANDIDATURA_DUPLICADA` | 409 | Segunda candidatura a la misma oferta (`uk_candidatura_estudiante_oferta`) |
| `TRANSICION_NO_PERMITIDA` | 409 | Cambio de estado fuera de `ENVIADA → EN_REVISION → ENTREVISTA → ACEPTADA/RECHAZADA` (trigger de la Sesión 9) |
| `CANDIDATURA_NO_RETIRABLE` | 409 | El estudiante intenta retirar una candidatura que ya no está `ENVIADA` |
| `INTEGRITY_CONSTRAINT_VIOLATION` | 409 | Borrar un catálogo que está en uso (`ON DELETE RESTRICT`) |
| `ULTIMO_ADMINISTRADOR` | 409 | Borrar al único administrador |
| `PERFIL_INCOMPLETO` | 422 | Postulación sin centro o ciclo en el perfil |
| `CICLO_NO_ADMITIDO` | 422 | El ciclo del estudiante no está entre los de la oferta |
| `AUTH_ACCOUNT_LOCKED` | 423 | Cuenta bloqueada por intentos fallidos |
| `CV_DEMASIADO_GRANDE` | 413 | CV de más de 5 MB |
| `CV_FORMATO_NO_VALIDO` | 415 | El CV no es un PDF |
| `DATABASE_UNAVAILABLE` | 503 | La BD no responde |
| `INTERNAL_ERROR` | 500 | Error no controlado. Se registra en el log con un id de correlación |

---

## 5. Validación en Swagger UI

### 5.1. Archivo y validación de sintaxis

* Contrato: [`API/openapi.yaml`](../API/openapi.yaml), OpenAPI **3.0.3**.
* Se ha comprobado en Swagger Editor y con dos validadores por línea de comandos, con **0 errores**:

```text
$ npx @redocly/cli lint API/openapi.yaml
validating API/openapi.yaml...
Woohoo! Your API description is valid. 🎉

$ npx @apidevtools/swagger-cli validate API/openapi.yaml
API/openapi.yaml is valid
```

Los únicos avisos de Redocly son de estilo: los servidores apuntan a `localhost` (es el entorno de desarrollo) y `/health` y `GET /sectores` no tienen respuestas 4xx porque no reciben parámetros.

* Estructura: 60 operaciones, 65 esquemas, 11 respuestas y 9 parámetros reutilizables. Todo lo que se repite está en `components` y se referencia con `$ref`, y cada propiedad tiene un `example` realista.

### 5.2. Despliegue local con Docker Compose

Se ha añadido el servicio `swagger-ui` al `docker-compose.yml`. Monta el contrato en solo lectura, así que cualquier cambio en `API/openapi.yaml` se ve al recargar la página:

```yaml
swagger-ui:
  image: swaggerapi/swagger-ui:v5.17.14
  container_name: conectafp_swagger_ui
  ports:
    - "${SWAGGER_PORT:-8081}:8080"
  environment:
    SWAGGER_JSON: /spec/openapi.yaml
  volumes:
    - ./API/openapi.yaml:/spec/openapi.yaml:ro
```

```bash
docker compose up -d swagger-ui
# Abrir http://localhost:8081
```

### 5.3. Capturas

**Cabecera del contrato, servidores y botón Authorize:**

![Cabecera de Swagger UI](img/01-cabecera.png)

**Panel de rutas (1/2): Sistema, Autenticación, Estudiantes, Empresas y Ofertas.** El candado indica las rutas que requieren JWT:

![Endpoints 1](img/02a-endpoints.png)

**Panel de rutas (2/2): Candidaturas, Tutores, Catálogos y Administración:**

![Endpoints 2](img/02b-endpoints.png)

**Detalle de `POST /ofertas/{id}/candidaturas`** con cuerpo de ejemplo, respuesta `201` con cabecera `Location` y error `400` estandarizado:

![POST candidatura](img/03-post-candidatura.png)

**Esquemas expandidos:** `OfertaResponseDTO` (DTO de salida) y `ErrorResponse`:

![Esquema OfertaResponseDTO](img/04-schema-OfertaResponseDTO.png)

![Esquema ErrorResponse](img/04-schema-ErrorResponse.png)

**Autenticación Bearer JWT** definida en `securitySchemes`:

![Authorize](img/05-authorize.png)

### 5.4. Prueba contra el servidor mock (Prism)

Para que el Frontend pueda empezar sin esperar al Backend, el contrato se sirve como *mock*:

```bash
npx @stoplight/prism-cli mock API/openapi.yaml -p 4010
```

**«Try it out» desde Swagger UI** con el servidor mock seleccionado: `GET /ofertas?localidad=Sevilla` devuelve `200` con el ejemplo del contrato:

![Try it out GET /ofertas](img/06-try-get-ofertas-resp.png)

**Comprobación con `curl`:**

```text
$ npx @stoplight/prism-cli mock API/openapi.yaml -p 4010

$ curl -i "http://127.0.0.1:4010/ofertas?localidad=Sevilla&page=0&size=10"
HTTP/1.1 200 OK

{"content":[{"id":42,"titulo":"Prácticas de desarrollo web frontend (React)","empresa":{"id":12,"razonSocial":"Soluciones Web del Sur S.L.","localidad ...

$ curl -i -X POST http://127.0.0.1:4010/ofertas/42/candidaturas -H "Authorization: Bearer token_jwt_prueba" -H "Content-Type: application/json" -d '{"mensaje":"Me interesa la oferta"}'
HTTP/1.1 201 Created

$ curl -i -X DELETE http://127.0.0.1:4010/estudiantes/me/favoritos/42 -H "Authorization: Bearer token_jwt_prueba"
HTTP/1.1 204 No Content

$ curl -i http://127.0.0.1:4010/estudiantes/me   # sin token
HTTP/1.1 401 Unauthorized
```

Prism valida también la seguridad: sin la cabecera `Authorization` devuelve `401` en las rutas protegidas.

---

## 6. Trabajo en equipo

* El contrato se ha desarrollado en la rama `feat/api-openapi` y se integra en `main` mediante Pull Request revisada por otro miembro del equipo.
* A partir de aquí, el contrato es la referencia: cualquier cambio en un endpoint se hace primero en `API/openapi.yaml` y se revisa en la PR antes de tocar el código.
