-- =============================================================================
-- ConectaFP - Script de creación de la base de datos (DDL)
-- Equipo TO71: Leo Moreno, Antonio Brenes, Sergio Ropero
-- SGBD objetivo: PostgreSQL 16
-- Proyecto Intermodular (2º DAW) - Sesión 9: Diseño y creación de la BD
--
-- Ejecución (script re-lanzable):
--   psql -U <usuario> -d <basedatos> -f DB/init.sql
-- =============================================================================

SET client_min_messages = WARNING;

-- -----------------------------------------------------------------------------
-- 0. LIMPIEZA (re-lanzamiento): tablas en orden inverso de dependencias
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS notificaciones            CASCADE;
DROP TABLE IF EXISTS historial_candidatura     CASCADE;
DROP TABLE IF EXISTS candidaturas              CASCADE;
DROP TABLE IF EXISTS favoritos                 CASCADE;
DROP TABLE IF EXISTS oferta_ciclos             CASCADE;
DROP TABLE IF EXISTS ofertas                   CASCADE;
DROP TABLE IF EXISTS estudiante_idiomas        CASCADE;
DROP TABLE IF EXISTS estudiante_habilidades    CASCADE;
DROP TABLE IF EXISTS habilidades               CASCADE;
DROP TABLE IF EXISTS administradores           CASCADE;
DROP TABLE IF EXISTS tutores                   CASCADE;
DROP TABLE IF EXISTS empresas                  CASCADE;
DROP TABLE IF EXISTS estudiantes               CASCADE;
DROP TABLE IF EXISTS tokens_accion             CASCADE;
DROP TABLE IF EXISTS usuarios                  CASCADE;
DROP TABLE IF EXISTS sectores                  CASCADE;
DROP TABLE IF EXISTS ciclos_formativos         CASCADE;
DROP TABLE IF EXISTS centros                   CASCADE;

DROP TYPE IF EXISTS notificacion_tipo;
DROP TYPE IF EXISTS token_tipo;
DROP TYPE IF EXISTS estado_candidatura;
DROP TYPE IF EXISTS estado_oferta;
DROP TYPE IF EXISTS modalidad_oferta;
DROP TYPE IF EXISTS estado_validacion_empresa;
DROP TYPE IF EXISTS nivel_idioma;
DROP TYPE IF EXISTS grado_formativo;
DROP TYPE IF EXISTS rol_usuario;

-- -----------------------------------------------------------------------------
-- 1. TIPOS ENUMERADOS (valores cerrados)
-- -----------------------------------------------------------------------------
CREATE TYPE rol_usuario               AS ENUM ('ESTUDIANTE', 'EMPRESA', 'TUTOR', 'ADMINISTRADOR');
CREATE TYPE grado_formativo           AS ENUM ('BASICO', 'MEDIO', 'SUPERIOR');
CREATE TYPE nivel_idioma              AS ENUM ('A1', 'A2', 'B1', 'B2', 'C1', 'C2');
CREATE TYPE estado_validacion_empresa AS ENUM ('PENDIENTE', 'APROBADA', 'RECHAZADA');
CREATE TYPE modalidad_oferta          AS ENUM ('PRESENCIAL', 'HIBRIDA', 'REMOTA');
CREATE TYPE estado_oferta             AS ENUM ('ACTIVA', 'PAUSADA', 'CERRADA');
CREATE TYPE estado_candidatura        AS ENUM ('ENVIADA', 'EN_REVISION', 'ENTREVISTA', 'ACEPTADA', 'RECHAZADA');
CREATE TYPE token_tipo                AS ENUM ('VERIFICACION', 'RECUPERACION_PASSWORD');
CREATE TYPE notificacion_tipo         AS ENUM ('VERIFICACION_CUENTA', 'RECUPERACION_PASSWORD',
                                               'DECISION_VALIDACION_EMPRESA', 'NUEVA_CANDIDATURA',
                                               'CAMBIO_ESTADO_CANDIDATURA');

-- -----------------------------------------------------------------------------
-- 2. SUPERCLASE USUARIO (herencia: tabla por subclase)
-- -----------------------------------------------------------------------------
CREATE TABLE usuarios (
    id                   SERIAL        PRIMARY KEY,
    email                VARCHAR(255)  NOT NULL UNIQUE,
    password_hash        VARCHAR(60)   NOT NULL,                 -- salida bcrypt (coste >= 10)
    nombre               VARCHAR(150)  NOT NULL,
    rol                  rol_usuario   NOT NULL,
    email_verificado     BOOLEAN       NOT NULL DEFAULT FALSE,
    consentimiento_rgpd  BOOLEAN       NOT NULL CHECK (consentimiento_rgpd = TRUE),  -- RF-01 / RNF-06
    fecha_consentimiento TIMESTAMPTZ   NOT NULL DEFAULT now(),
    intentos_fallidos    SMALLINT      NOT NULL DEFAULT 0 CHECK (intentos_fallidos >= 0),
    bloqueado_hasta      TIMESTAMPTZ,                             -- RF-01: bloqueo 15 min tras 5 fallos
    created_at           TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT chk_usuarios_email CHECK (position('@' IN email) > 1)
);

-- Tokens de un solo uso para verificación de cuenta (24 h) y recuperación (60 min)
CREATE TABLE tokens_accion (
    id           SERIAL       PRIMARY KEY,
    usuario_id   INTEGER      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo         token_tipo   NOT NULL,
    token_hash   CHAR(64)     NOT NULL UNIQUE,                    -- SHA-256 del token (nunca en claro)
    expira_at    TIMESTAMPTZ  NOT NULL,
    usado_at     TIMESTAMPTZ,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT chk_token_expira CHECK (expira_at > created_at),
    CONSTRAINT chk_token_uso    CHECK (usado_at IS NULL OR usado_at >= created_at)
);

-- -----------------------------------------------------------------------------
-- 3. CATÁLOGOS
-- -----------------------------------------------------------------------------
CREATE TABLE centros (
    id          SERIAL        PRIMARY KEY,
    codigo      VARCHAR(20)   NOT NULL UNIQUE,
    nombre      VARCHAR(200)  NOT NULL,
    localidad   VARCHAR(100)  NOT NULL
);

CREATE TABLE ciclos_formativos (
    id          SERIAL          PRIMARY KEY,
    codigo      VARCHAR(20)     NOT NULL UNIQUE,
    nombre      VARCHAR(200)    NOT NULL,
    grado       grado_formativo NOT NULL
);

CREATE TABLE sectores (
    id          SERIAL        PRIMARY KEY,
    nombre      VARCHAR(100)  NOT NULL UNIQUE
);

CREATE TABLE habilidades (
    id          SERIAL        PRIMARY KEY,
    nombre      VARCHAR(100)  NOT NULL UNIQUE
);

-- -----------------------------------------------------------------------------
-- 4. SUBCLASES DE USUARIO (PK = FK a usuarios.id)
-- -----------------------------------------------------------------------------
CREATE TABLE estudiantes (
    usuario_id            INTEGER       PRIMARY KEY REFERENCES usuarios(id) ON DELETE CASCADE,
    centro_id             INTEGER       REFERENCES centros(id)           ON DELETE RESTRICT,
    ciclo_id              INTEGER       REFERENCES ciclos_formativos(id) ON DELETE RESTRICT,
    curso                 SMALLINT      CHECK (curso BETWEEN 1 AND 2),
    localidad             VARCHAR(100),
    disponibilidad        VARCHAR(255),                               -- disponibilidad horaria
    movilidad_geografica  BOOLEAN       NOT NULL DEFAULT FALSE,
    presentacion          VARCHAR(1000),                              -- carta/presentación (RF-09)
    cv_ruta               VARCHAR(500),                               -- ruta del PDF almacenado
    cv_tamano_bytes       INTEGER       CHECK (cv_tamano_bytes IS NULL OR cv_tamano_bytes <= 5242880), -- 5 MB (RF-03)
    CONSTRAINT chk_cv_coherente CHECK ((cv_ruta IS NULL) = (cv_tamano_bytes IS NULL))
);

CREATE TABLE empresas (
    usuario_id          INTEGER                    PRIMARY KEY REFERENCES usuarios(id) ON DELETE CASCADE,
    razon_social        VARCHAR(200)               NOT NULL,
    cif                 CHAR(9)                    NOT NULL UNIQUE
                        CHECK (cif ~ '^[ABCDEFGHJNPQRSUVW][0-9]{7}[0-9A-J]$'),   -- RF-04: formato CIF
    sector_id           INTEGER                    REFERENCES sectores(id) ON DELETE RESTRICT,
    descripcion         TEXT,
    localidad           VARCHAR(100),
    persona_contacto    VARCHAR(150),
    web                 VARCHAR(255)               CHECK (web IS NULL OR web ~ '^https?://'),
    estado_validacion   estado_validacion_empresa  NOT NULL DEFAULT 'PENDIENTE',  -- RF-05
    motivo_rechazo      VARCHAR(500),
    CONSTRAINT chk_motivo_obligatorio CHECK (estado_validacion <> 'RECHAZADA' OR motivo_rechazo IS NOT NULL)
);

CREATE TABLE tutores (
    usuario_id   INTEGER      PRIMARY KEY REFERENCES usuarios(id) ON DELETE CASCADE,
    centro_id    INTEGER      NOT NULL REFERENCES centros(id) ON DELETE RESTRICT,
    departamento VARCHAR(100)
);

CREATE TABLE administradores (
    usuario_id   INTEGER      PRIMARY KEY REFERENCES usuarios(id) ON DELETE CASCADE
);

-- -----------------------------------------------------------------------------
-- 5. RELACIONES N:M DEL PERFIL DE ESTUDIANTE (1FN: sin listas en columnas)
-- -----------------------------------------------------------------------------
CREATE TABLE estudiante_habilidades (
    estudiante_id  INTEGER  NOT NULL REFERENCES estudiantes(usuario_id) ON DELETE CASCADE,
    habilidad_id   INTEGER  NOT NULL REFERENCES habilidades(id)         ON DELETE RESTRICT,
    PRIMARY KEY (estudiante_id, habilidad_id)
);

CREATE TABLE estudiante_idiomas (
    estudiante_id  INTEGER       NOT NULL REFERENCES estudiantes(usuario_id) ON DELETE CASCADE,
    idioma         VARCHAR(50)   NOT NULL,
    nivel          nivel_idioma  NOT NULL,
    PRIMARY KEY (estudiante_id, idioma)
);

-- -----------------------------------------------------------------------------
-- 6. OFERTAS DE PRÁCTICAS (RF-06, RF-07)
-- -----------------------------------------------------------------------------
CREATE TABLE ofertas (
    id                  SERIAL          PRIMARY KEY,
    empresa_id          INTEGER         NOT NULL REFERENCES empresas(usuario_id) ON DELETE CASCADE,
    titulo              VARCHAR(200)    NOT NULL,
    descripcion         TEXT            NOT NULL,
    modalidad           modalidad_oferta NOT NULL,
    localidad           VARCHAR(100)    NOT NULL,
    horario             VARCHAR(255),
    duracion_horas      INTEGER         NOT NULL CHECK (duracion_horas > 0),
    numero_plazas      SMALLINT        NOT NULL CHECK (numero_plazas >= 1),
    plazas_disponibles  SMALLINT        NOT NULL CHECK (plazas_disponibles >= 0),
    fecha_inicio        DATE            NOT NULL,
    fecha_limite        DATE            NOT NULL,
    remunerada          BOOLEAN         NOT NULL,
    estado              estado_oferta   NOT NULL DEFAULT 'ACTIVA',
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT now(),
    CONSTRAINT chk_plazas_coherentes CHECK (plazas_disponibles <= numero_plazas),
    CONSTRAINT chk_fechas_oferta     CHECK (fecha_limite <= fecha_inicio)
);

-- Ciclos admitidos por cada oferta (N:M)
CREATE TABLE oferta_ciclos (
    oferta_id  INTEGER  NOT NULL REFERENCES ofertas(id)           ON DELETE CASCADE,
    ciclo_id   INTEGER  NOT NULL REFERENCES ciclos_formativos(id) ON DELETE RESTRICT,
    PRIMARY KEY (oferta_id, ciclo_id)
);

-- -----------------------------------------------------------------------------
-- 7. FAVORITOS (RF-08) Y CANDIDATURAS (RF-09, RF-10)
-- -----------------------------------------------------------------------------
CREATE TABLE favoritos (
    estudiante_id   INTEGER      NOT NULL REFERENCES estudiantes(usuario_id) ON DELETE CASCADE,
    oferta_id       INTEGER      NOT NULL REFERENCES ofertas(id)             ON DELETE CASCADE,
    fecha_guardado  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    PRIMARY KEY (estudiante_id, oferta_id)     -- una oferta una sola vez por usuario
);

CREATE TABLE candidaturas (
    id            SERIAL             PRIMARY KEY,
    estudiante_id INTEGER            NOT NULL REFERENCES estudiantes(usuario_id) ON DELETE CASCADE,
    oferta_id     INTEGER            NOT NULL REFERENCES ofertas(id)             ON DELETE CASCADE,
    mensaje       VARCHAR(1000),
    estado        estado_candidatura NOT NULL DEFAULT 'ENVIADA',
    fecha_envio   TIMESTAMPTZ        NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ        NOT NULL DEFAULT now(),
    CONSTRAINT uk_candidatura_estudiante_oferta UNIQUE (estudiante_id, oferta_id)   -- RF-09: 409 si duplicada
);

-- Historial de cambios de estado (RF-10: cada cambio se registra con fecha)
CREATE TABLE historial_candidatura (
    id                BIGSERIAL          PRIMARY KEY,
    candidatura_id    INTEGER            NOT NULL REFERENCES candidaturas(id) ON DELETE CASCADE,
    estado_anterior   estado_candidatura,
    estado_nuevo      estado_candidatura NOT NULL,
    comentario        VARCHAR(500),
    cambiado_por      INTEGER            REFERENCES usuarios(id) ON DELETE SET NULL,
    fecha_cambio      TIMESTAMPTZ        NOT NULL DEFAULT now()
);

-- -----------------------------------------------------------------------------
-- 8. NOTIFICACIONES POR CORREO (registro de envíos)
-- -----------------------------------------------------------------------------
CREATE TABLE notificaciones (
    id          BIGSERIAL             PRIMARY KEY,
    usuario_id  INTEGER               NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    tipo        notificacion_tipo     NOT NULL,
    asunto      VARCHAR(200)          NOT NULL,
    enviada     BOOLEAN               NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ           NOT NULL DEFAULT now(),
    enviada_at  TIMESTAMPTZ,
    CONSTRAINT chk_envio_coherente CHECK (enviada = FALSE OR enviada_at IS NOT NULL)
);

-- -----------------------------------------------------------------------------
-- 9. ÍNDICES
--    a) Todas las claves foráneas tienen índice (las PK compuestas ya cubren
--       su primera columna; se indexa la columna restante).
--    b) Columnas de búsqueda principales (RF-07).
-- -----------------------------------------------------------------------------

-- a) Claves foráneas
CREATE INDEX idx_tokens_usuario              ON tokens_accion (usuario_id);
CREATE INDEX idx_estudiantes_centro          ON estudiantes (centro_id);
CREATE INDEX idx_estudiantes_ciclo           ON estudiantes (ciclo_id);
CREATE INDEX idx_empresas_sector             ON empresas (sector_id);
CREATE INDEX idx_tutores_centro              ON tutores (centro_id);
CREATE INDEX idx_est_hab_habilidad           ON estudiante_habilidades (habilidad_id);
CREATE INDEX idx_ofertas_empresa             ON ofertas (empresa_id);
CREATE INDEX idx_oferta_ciclos_ciclo         ON oferta_ciclos (ciclo_id);
CREATE INDEX idx_favoritos_oferta            ON favoritos (oferta_id);
CREATE INDEX idx_candidaturas_oferta         ON candidaturas (oferta_id);
CREATE INDEX idx_historial_candidatura       ON historial_candidatura (candidatura_id);
CREATE INDEX idx_historial_cambiado_por      ON historial_candidatura (cambiado_por);
CREATE INDEX idx_notificaciones_usuario      ON notificaciones (usuario_id);

-- b) Búsqueda y filtrado de ofertas (RF-07, RNF-02)
CREATE INDEX idx_ofertas_activas_filtro
    ON ofertas (localidad, modalidad, fecha_inicio)
    WHERE estado = 'ACTIVA';                                    -- solo ofertas visibles
CREATE INDEX idx_ofertas_fts
    ON ofertas USING GIN (to_tsvector('spanish', titulo || ' ' || descripcion));  -- texto libre (q)
CREATE INDEX idx_candidaturas_estado         ON candidaturas (estado);

-- -----------------------------------------------------------------------------
-- 10. REGLAS DE NEGOCIO EN BD (triggers)
-- -----------------------------------------------------------------------------

-- 10.1 Transiciones de estado permitidas (RF-10):
--      ENVIADA -> EN_REVISION -> ENTREVISTA -> ACEPTADA | RECHAZADA
CREATE OR REPLACE FUNCTION fn_validar_transicion_candidatura()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.estado IS DISTINCT FROM OLD.estado THEN
        IF NOT (
               (OLD.estado = 'ENVIADA'     AND NEW.estado = 'EN_REVISION')
            OR (OLD.estado = 'EN_REVISION' AND NEW.estado = 'ENTREVISTA')
            OR (OLD.estado = 'ENTREVISTA'  AND NEW.estado IN ('ACEPTADA', 'RECHAZADA'))
        ) THEN
            RAISE EXCEPTION 'Transición de candidatura no permitida: % -> %', OLD.estado, NEW.estado
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_candidatura_transicion
    BEFORE UPDATE OF estado ON candidaturas
    FOR EACH ROW EXECUTE FUNCTION fn_validar_transicion_candidatura();

-- 10.2 Validaciones al postularse (RF-09): oferta ACTIVA, no vencida,
--      perfil con centro y ciclo, y ciclo admitido por la oferta.
CREATE OR REPLACE FUNCTION fn_validar_alta_candidatura()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_oferta   ofertas%ROWTYPE;
    v_ciclo    INTEGER;
BEGIN
    SELECT * INTO v_oferta FROM ofertas WHERE id = NEW.oferta_id;

    IF v_oferta.estado <> 'ACTIVA' OR v_oferta.fecha_limite < CURRENT_DATE THEN
        RAISE EXCEPTION 'La oferta % no admite candidaturas (cerrada o fuera de plazo)', NEW.oferta_id
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT ciclo_id INTO v_ciclo FROM estudiantes WHERE usuario_id = NEW.estudiante_id;
    IF v_ciclo IS NULL THEN
        RAISE EXCEPTION 'El estudiante % no tiene perfil completo (ciclo formativo)', NEW.estudiante_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM oferta_ciclos WHERE oferta_id = NEW.oferta_id AND ciclo_id = v_ciclo) THEN
        RAISE EXCEPTION 'El ciclo del estudiante no está admitido por la oferta %', NEW.oferta_id
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_candidatura_alta
    BEFORE INSERT ON candidaturas
    FOR EACH ROW EXECUTE FUNCTION fn_validar_alta_candidatura();

-- 10.3 Tras cambiar el estado: registrar historial (RF-10) y, si se acepta,
--      descontar una plaza; si no quedan plazas, la oferta pasa a CERRADA (RF-06).
CREATE OR REPLACE FUNCTION fn_candidatura_despues_cambio()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.estado IS DISTINCT FROM OLD.estado THEN
        INSERT INTO historial_candidatura (candidatura_id, estado_anterior, estado_nuevo)
        VALUES (NEW.id, OLD.estado, NEW.estado);

        IF NEW.estado = 'ACEPTADA' THEN
            UPDATE ofertas
               SET plazas_disponibles = plazas_disponibles - 1,
                   estado = CASE WHEN plazas_disponibles - 1 = 0 THEN 'CERRADA'::estado_oferta ELSE estado END,
                   updated_at = now()
             WHERE id = NEW.oferta_id;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_candidatura_despues
    AFTER UPDATE OF estado ON candidaturas
    FOR EACH ROW EXECUTE FUNCTION fn_candidatura_despues_cambio();

-- 10.4 Registro inicial en historial al crear la candidatura (estado ENVIADA)
CREATE OR REPLACE FUNCTION fn_candidatura_registro_inicial()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO historial_candidatura (candidatura_id, estado_anterior, estado_nuevo)
    VALUES (NEW.id, NULL, NEW.estado);
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_candidatura_registro_inicial
    AFTER INSERT ON candidaturas
    FOR EACH ROW EXECUTE FUNCTION fn_candidatura_registro_inicial();

-- -----------------------------------------------------------------------------
-- 11. VISTA DE APOYO: perfil de estudiante completo (RF-03)
--     Centro y ciclo son obligatorios para postularse. Se calcula, no se
--     almacena, para no duplicar información derivada.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_estudiantes_perfil_completo AS
SELECT e.usuario_id,
       (e.centro_id IS NOT NULL AND e.ciclo_id IS NOT NULL) AS perfil_completo
  FROM estudiantes e;

-- -----------------------------------------------------------------------------
-- 12. COMENTARIOS (documentación en el propio catálogo de la BD)
-- -----------------------------------------------------------------------------
COMMENT ON TABLE usuarios            IS 'Superclase de todos los actores (herencia por subclase).';
COMMENT ON TABLE estudiantes         IS 'Subclase de usuarios: perfil del alumno de FCT (RF-03).';
COMMENT ON TABLE empresas            IS 'Subclase de usuarios: perfil de empresa, validado por un administrador (RF-04, RF-05).';
COMMENT ON TABLE tutores            IS 'Subclase de usuarios: tutor del centro educativo (alta por administrador).';
COMMENT ON TABLE administradores     IS 'Subclase de usuarios: administración del sistema.';
COMMENT ON TABLE ofertas             IS 'Ofertas de prácticas publicadas por empresas validadas (RF-06).';
COMMENT ON TABLE candidaturas        IS 'Postulación de un estudiante a una oferta (RF-09, RF-10).';
COMMENT ON TABLE historial_candidatura IS 'Traza de cambios de estado de una candidatura (RF-10).';
COMMENT ON COLUMN ofertas.plazas_disponibles IS 'Contador de plazas libres; se decrementa por trigger al aceptar una candidatura.';
COMMENT ON COLUMN usuarios.consentimiento_rgpd IS 'Solo puede valer TRUE: sin consentimiento no existe la cuenta (RNF-06).';
