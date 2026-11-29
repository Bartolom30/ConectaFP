-- =====================================================================
-- ConectaFP · PoC de arquitectura (Sesión 8)
-- Esquema mínimo. PostgreSQL ejecuta este script solo la primera vez
-- que se crea el volumen de datos (docker-entrypoint-initdb.d).
-- =====================================================================

-- Tabla de verificación del Walking Skeleton
CREATE TABLE IF NOT EXISTS system_status (
    id          SERIAL PRIMARY KEY,
    component   VARCHAR(50)  NOT NULL UNIQUE,
    message     VARCHAR(255) NOT NULL,
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Catálogo de ciclos formativos
CREATE TABLE IF NOT EXISTS ciclos_formativos (
    id      SERIAL PRIMARY KEY,
    codigo  VARCHAR(10)  NOT NULL UNIQUE,
    nombre  VARCHAR(150) NOT NULL
);

-- Empresas colaboradoras
CREATE TABLE IF NOT EXISTS empresas (
    id         SERIAL PRIMARY KEY,
    nombre     VARCHAR(150) NOT NULL,
    localidad  VARCHAR(100) NOT NULL
);

-- Ofertas de prácticas (núcleo del MVP: US-04 y US-05)
CREATE TABLE IF NOT EXISTS ofertas (
    id           SERIAL PRIMARY KEY,
    titulo       VARCHAR(150) NOT NULL,
    descripcion  TEXT,
    localidad    VARCHAR(100) NOT NULL,
    plazas       INTEGER      NOT NULL DEFAULT 1 CHECK (plazas > 0),
    activa       BOOLEAN      NOT NULL DEFAULT TRUE,
    empresa_id   INTEGER      NOT NULL REFERENCES empresas(id),
    ciclo_id     INTEGER      NOT NULL REFERENCES ciclos_formativos(id),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Índices para los filtros del buscador (US-05) y las claves foráneas
CREATE INDEX IF NOT EXISTS idx_ofertas_activa_localidad ON ofertas (activa, localidad);
CREATE INDEX IF NOT EXISTS idx_ofertas_ciclo            ON ofertas (ciclo_id);
CREATE INDEX IF NOT EXISTS idx_ofertas_empresa          ON ofertas (empresa_id);
