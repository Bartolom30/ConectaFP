-- =====================================================================
-- ConectaFP · Datos semilla (ficticios) para la PoC
-- =====================================================================

INSERT INTO system_status (component, message) VALUES
    ('database', 'Conexión DB operativa')
ON CONFLICT (component) DO NOTHING;

INSERT INTO ciclos_formativos (codigo, nombre) VALUES
    ('DAW',  'Desarrollo de Aplicaciones Web'),
    ('DAM',  'Desarrollo de Aplicaciones Multiplataforma'),
    ('ASIR', 'Administración de Sistemas Informáticos en Red'),
    ('SMR',  'Sistemas Microinformáticos y Redes')
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO empresas (nombre, localidad) VALUES
    ('Innova Software S.L.',   'Sevilla'),
    ('Redes del Sur S.A.',     'Málaga'),
    ('CloudAndalucía S.L.',    'Córdoba'),
    ('Datos y Apps Coop.',     'Sevilla');

INSERT INTO ofertas (titulo, descripcion, localidad, plazas, activa, empresa_id, ciclo_id) VALUES
    ('Desarrollador/a Frontend en prácticas', 'Desarrollo de interfaces con React.',              'Sevilla', 2, TRUE,  1, 1),
    ('Prácticas Backend Java',               'API REST con Spring Boot y PostgreSQL.',           'Sevilla', 1, TRUE,  4, 1),
    ('Técnico/a de soporte y redes',          'Mantenimiento de equipos y redes locales.',        'Málaga',  3, TRUE,  2, 4),
    ('Administración de sistemas cloud',     'Despliegue de contenedores y monitorización.',     'Córdoba', 1, TRUE,  3, 3),
    ('Desarrollo de apps móviles',            'Aplicaciones multiplataforma con Kotlin.',         'Sevilla', 2, TRUE,  1, 2),
    ('Prácticas QA y testing',                'Pruebas automatizadas de aplicaciones web.',       'Málaga',  1, FALSE, 2, 1);
