# ConectaFP

**Plataforma web que conecta a estudiantes de FP, centros educativos y empresas para facilitar la búsqueda y gestión de prácticas (FCT).**

Funciona de forma similar a un portal de empleo, pero orientado exclusivamente a prácticas curriculares. Está pensada para centros que no cuentan con un departamento dedicado a gestionar las prácticas.

> **Proyecto Intermodular · 2º DAW · Hito 2: Plan de Trabajo Integral y ERS**

## Equipo

| Integrante | Rol en el proyecto |
|---|---|
| **Antonio Brenes** | Backend |
| **Leo Moreno** | DevOps |
| **Sergio Ropero** | Frontend y QA/DBA |

Repositorio: https://github.com/Bartolom30/ConectaFP
Tablero del proyecto (GitHub Projects): https://github.com/users/Bartolom30/projects/2

---

## Índice de entregables del Hito 2

| Sesión | Entregable | Documento |
|---|---|---|
| 3 | Metodología y Product Backlog en GitHub Projects | [Tablero de GitHub Projects](https://github.com/users/Bartolom30/projects/2) · `DOCS/Sesion3-Backlog.pdf` |
| 4 | Selección del Tech Stack y auditoría de licencias | `DOCS/Sesion4-Stack.pdf` |
| 5 | Matriz de riesgos técnicos, contingencias y PRL | `DOCS/Sesion5-Riesgos.pdf` |
| 6 | Alcance, Story Points, Matriz RACI y Diagrama de Gantt | `DOCS/Sesion6-Alcance.pdf` |
| 7 | Especificación de Requisitos Software (ERS) | [`DOCS/ERS.md`](DOCS/ERS.md) |

> Ajustar los nombres de los PDF a los que haya realmente en `DOCS/`.

---

## 1. Metodología y Product Backlog (Sesión 3)

**Metodología:** desarrollo ágil por iteraciones (sprints) con tablero Kanban en GitHub Projects. Las columnas son *Product Backlog → Todo → In Progress → In Review → Done*.

**Estimación:** escala de Story Points de Fibonacci (1, 2, 3, 5, 8, 13), estimada de forma conjunta según complejidad técnica, esfuerzo, dependencias e incertidumbre. Una historia de 13 SP se divide en otras más pequeñas.

**Definition of Done:** una historia pasa a *Done* cuando:
- Cumple sus criterios de aceptación.
- Ha superado las pruebas correspondientes.
- Su código está en GitHub y ha sido revisado por otro miembro del equipo.
- No tiene errores críticos.
- La documentación está actualizada si hace falta.

**Estructura del trabajo (EDT/WBS):**

| Épica | Historias |
|---|---|
| Épica 1: Usuarios y perfiles | Registro de estudiantes y empresas, inicio de sesión, perfil de alumno y CV |
| Épica 2: Buscador de prácticas | Publicación de ofertas, búsqueda por localidad y ciclo, catálogos de empresas y centros |
| Épica 3: Solicitudes y gestión educativa | Solicitud y seguimiento de prácticas, panel de profesores, valoraciones de empresas |

**Product Backlog (37 SP en total):**

| ID | Historia | Épica | SP | Prioridad |
|---|---|---|---|---|
| US-01 | Registro de estudiantes | Usuarios | 3 | Must |
| US-02 | Inicio de sesión | Usuarios | 2 | Must |
| US-03 | Registro de empresas | Usuarios | 3 | Must |
| US-04 | Publicación de ofertas | Buscador | 5 | Must |
| US-05 | Búsqueda por localidad y ciclo | Buscador | 3 | Should |
| US-06 | Perfil del estudiante y CV | Usuarios | 5 | Must |
| US-07 | Panel de profesores | Solicitudes y gestión educativa | 5 | Should |
| US-08 | Solicitud de prácticas | Solicitudes y gestión educativa | 5 | Must |
| US-09 | Seguimiento de candidaturas | Solicitudes y gestión educativa | 3 | Should |
| US-10 | Valoración de empresas | Solicitudes y gestión educativa | 3 | Could |

---

## 2. Tech Stack y licencias (Sesión 4)

Arquitectura cliente-servidor que separa interfaz, lógica de negocio y almacenamiento.

| Capa | Tecnología | Licencia |
|---|---|---|
| Frontend | HTML5, CSS3, JavaScript, React | MIT |
| Backend | Java + Spring Boot (API REST) | OpenJDK: GPLv2 + Classpath Exception · Spring Boot: Apache 2.0 |
| Base de datos | PostgreSQL | PostgreSQL License |
| Servidor web / proxy inverso | Nginx | BSD de 2 cláusulas |
| Testing | JUnit 5 + Spring Boot Test | EPL 2.0 / Apache 2.0 (según módulo) |
| Entorno local | Docker + Docker Compose | Apache 2.0 |
| Control de versiones | Git + GitHub (GitHub Projects) | n/a |

**Entornos:**

| Entorno | Dónde | Datos |
|---|---|---|
| Desarrollo | Ordenadores del equipo con Docker Compose (backend + PostgreSQL) | Ficticios |
| Staging | Frontend en Vercel, backend en Render, PostgreSQL independiente | Ficticios o anonimizados |
| Producción | Frontend en Vercel, backend en Render, PostgreSQL en Render | Reales (tras cumplir RGPD) |

**Protección de datos:** minimización de datos, bases de datos separadas por entorno, credenciales en variables de entorno, HTTPS, control de acceso por rol, protección de currículums y copias de seguridad. Se propone alojar PostgreSQL en una región europea (Frankfurt) y se verificará su ubicación efectiva. El cumplimiento del RGPD se completará antes de usar datos reales.

**Prueba de entorno local:** el entorno con `backend` y `postgres` (healthy) arranca con Docker Compose. La captura está en el documento de la Sesión 4.

---

## 3. Riesgos técnicos, contingencias y PRL (Sesión 5)

Escala 1-5 de probabilidad (P) e impacto (I). Riesgo R = P × I: 1-4 baja, 5-11 moderada, 12-25 crítica.

| Código | Área | Riesgo | P | I | R | Severidad |
|---|---|---|---|---|---|---|
| RT-01 | Backend | Errores al registrar usuarios, consultar ofertas o presentar candidaturas | 3 | 4 | 12 | Crítica |
| RT-02 | Base de datos | Pérdida o corrupción de datos | 3 | 5 | 15 | Crítica |
| RT-03 | Seguridad | Exposición de datos personales | 2 | 5 | 10 | Moderada |
| RT-04 | Frontend | Errores de interfaz o incompatibilidad entre navegadores | 3 | 3 | 9 | Moderada |
| RT-05 | Infraestructura | Fallos de configuración o despliegue | 3 | 4 | 12 | Crítica |
| RT-06 | Integraciones | Fallos en servicios externos (correo) | 3 | 3 | 9 | Moderada |
| RT-07 | Equipo | Retrasos por falta de coordinación o problemas con Git | 4 | 3 | 12 | Crítica |
| RT-08 | Rendimiento | Consultas lentas | 2 | 4 | 8 | Moderada |

**Prioridad de actuación y fichas de contingencia:**

| Riesgo | Disparador principal | Plan B (resumen) | Responsable |
|---|---|---|---|
| RT-02 | Contenedor de BD *unhealthy* o tablas con menos del 90 % de filas del último backup | Parar backend, recrear volumen y restaurar el último backup `pg_dump` (o `db/seeds.sql`) | Database Admin (suplente: Backend Lead) |
| RT-01 | `mvn test` falla en `main` o más del 5 % de errores 5xx en 5 min | Revertir el commit con `git revert` o volver al último tag estable | Backend Lead |
| RT-05 | `docker compose up -d --build` falla o la app no responde 200 a los 3 min | Revisar `.env` frente a `.env.example`, reconstruir sin caché o hacer *rollback* | DevOps Lead (suplente: Backend Lead) |

**Protocolo de ergonomía y PRL** (Ley 31/1995, RD 488/1997 y art. 88 LOPDGDD):
- Ergonomía del puesto de trabajo.
- Regla 20-20-20 y técnica Pomodoro.
- Desconexión digital: sin respuesta esperada entre las 21:00 y las 08:00, ni en fines de semana y festivos.

---

## 4. Alcance, Story Points, RACI y Gantt (Sesión 6)

### Alcance del MVP (v1.0)

**Dentro:** registro de usuarios, inicio de sesión, publicación de ofertas, búsqueda y filtrado por localidad y ciclo, y solicitud de prácticas.

**Fuera (versiones futuras):** app móvil nativa, recomendaciones con IA, videollamadas integradas y sistema avanzado de valoraciones.

### Matriz RACI

| Tarea | Antonio (Backend) | Leo (DevOps) | Sergio (Frontend / QA-DBA) |
|---|---|---|---|
| Análisis de requisitos y alcance | A/R | C | C |
| Diseño de la base de datos | A/R | C | C |
| Configuración del entorno y Docker | C | A/R | I |
| Desarrollo del Backend | A/R | C | I |
| Desarrollo del Frontend | C | I | A/R |
| Integración Backend-Frontend | A/R | C | R |
| Pruebas y validación | C | I | A/R |
| Despliegue de la aplicación | C | A/R | R |
| Documentación del proyecto | A | R | R |

### Planificación (Gantt)

**Fase 1: MVP antes de las FCT**

| Fechas | Tarea |
|---|---|
| 16/11/2026 | **Hito 2:** aprobación de planificación y alcance |
| 17/11 – 29/11/2026 | Diseño (arquitectura, BD, interfaces) |
| 30/11 – 06/12/2026 | US-01 Registro de estudiantes |
| 07/12 – 10/12/2026 | US-02 Inicio de sesión |
| 11/12 – 17/12/2026 | US-03 Registro de empresas |
| 18/12 – 27/12/2026 | US-04 Publicación de ofertas |
| 28/12/2026 – 03/01/2027 | US-05 Búsqueda por localidad y ciclo |
| 04/01 – 10/01/2027 | US-08 Solicitud de prácticas |
| 11/01 – 13/01/2027 | Integración |
| 14/01 – 17/01/2027 | Pruebas del MVP |
| 18/01/2027 | **Hito 3:** revisión y validación del MVP |
| 19/01 – 21/01/2027 | Despliegue de la v1.0 |

**Fase 2: ampliación durante las FCT**

| Fechas | Tarea |
|---|---|
| 22/01/2027 | Inicio de las FCT |
| 25/01 – 14/02/2027 | US-06 Perfil del estudiante y CV |
| 15/02 – 07/03/2027 | US-07 Panel de profesores |
| 08/03 – 28/03/2027 | US-09 Seguimiento de candidaturas |
| 29/03 – 18/04/2027 | US-10 Valoración de empresas |
| 19/04 – 07/05/2027 | Integración y pruebas finales |
| 17/05 – 20/05/2027 | Preparación de la entrega |
| 21/05/2027 | **Hito 4:** entrega definitiva |

Demos funcionales previstas: 19/02, 19/03, 16/04 y 14/05/2027. Dependencias de tipo Fin-Inicio entre diseño, desarrollo, integración, pruebas y despliegue.

---

## 5. Especificación de Requisitos Software (Sesión 7)

El documento completo está en [`DOCS/ERS.md`](DOCS/ERS.md). Resumen:

- **Roles:** Invitado, Estudiante, Empresa, Tutor del centro y Administrador.
- **Requisitos funcionales:** RF-01 a RF-10 con ficha detallada (prioridad MoSCoW, entradas, reglas de negocio y salidas).
- **Requisitos no funcionales:** RNF-01 a RNF-10, todos con métrica verificable. Cubren rendimiento, seguridad, RGPD, accesibilidad WCAG 2.1 AA, disponibilidad y despliegue con Docker (`docker compose up -d`).

### Matriz de trazabilidad RF → Historias de Usuario

| Requisito | Nombre | MoSCoW | Historia(s) del Backlog | Prueba |
|---|---|---|---|---|
| RF-01 | Registro e inicio de sesión | Must | US-01, US-02, US-03 | TC-AUTH-01 |
| RF-02 | Recuperación de contraseña | Should | US-02 | TC-AUTH-02 |
| RF-03 | Perfil de estudiante | Must | US-06 | TC-PRF-01 |
| RF-04 | Perfil de empresa | Must | US-03 | TC-PRF-02 |
| RF-05 | Validación de empresas | Must | US-03, US-04 | TC-ADM-01 |
| RF-06 | Publicación y gestión de ofertas | Must | US-04 | TC-OFE-01 |
| RF-07 | Búsqueda y filtrado de ofertas | Must | US-05 | TC-OFE-02 |
| RF-08 | Ofertas favoritas | Could | US-05 | TC-OFE-03 |
| RF-09 | Postulación a una oferta | Must | US-08 | TC-CAN-01 |
| RF-10 | Gestión de candidaturas | Must | US-08, US-09 | TC-CAN-02 |
| RF-11 | Panel de seguimiento del tutor | Should | US-07 | TC-TUT-01 |
| RF-12 | Valoración de empresas | Could | US-10 | TC-VAL-01 |

### Cobertura inversa: Historia → Requisito

| Historia | Requisitos que la respaldan |
|---|---|
| US-01 | RF-01 |
| US-02 | RF-01, RF-02 |
| US-03 | RF-01, RF-04, RF-05 |
| US-04 | RF-05, RF-06 |
| US-05 | RF-07, RF-08 |
| US-06 | RF-03 |
| US-07 | RF-11 |
| US-08 | RF-09, RF-10 |
| US-09 | RF-10 |
| US-10 | RF-12 |

Todos los requisitos funcionales tienen al menos una historia, y todas las historias tienen al menos un requisito. No hay requisitos huérfanos ni historias sin respaldo funcional.

---

## Cómo ejecutar el entorno local

```bash
git clone https://github.com/Bartolom30/ConectaFP.git
cd ConectaFP
cp .env.example .env        # completar las variables necesarias
docker compose up -d --build
docker compose ps           # backend y base de datos en estado "healthy"
```

Comprobación del backend: http://localhost:8080/api/health


## Trabajo en equipo y control de versiones

- Todo el trabajo se coordina mediante issues y Pull Requests, y cada PR requiere la revisión de otro miembro antes de fusionarse a `main`.
- Las historias de usuario están como issues en GitHub, con responsable, Story Points y prioridad en el tablero.
- La participación de cada integrante es verificable en el historial de commits y en *Insights → Contributors* del repositorio.


