-- Datos de demostración para Truck on Route Escolar
-- Ejecutar UNA vez después de que las migraciones estén aplicadas.
-- NO usar en producción. No contiene contraseñas ni credenciales.
-- Uso: psql -h <host> -U <user> -d <db> -f tools/seed_demo.sql

BEGIN;

-- =====================================================================
-- Contacto del municipio
-- =====================================================================
INSERT INTO municipality_contact (id, name, email, phone, whatsapp)
VALUES (
  TRUE,
  'Municipio de San Marcos',
  'recoleccion@sanmarcos.gob.mx',
  '+52 55 1234 5678',
  '+525512345678'
)
ON CONFLICT (id) DO UPDATE SET
  name     = EXCLUDED.name,
  email    = EXCLUDED.email,
  phone    = EXCLUDED.phone,
  whatsapp = EXCLUDED.whatsapp,
  updated_at = now();

-- =====================================================================
-- Camiones
-- =====================================================================
INSERT INTO trucks (id, label, plate, active)
VALUES
  ('a1000000-0000-4000-8000-000000000001', 'Camión Verde 01', 'TOR-001', true),
  ('a1000000-0000-4000-8000-000000000002', 'Camión Verde 02', 'TOR-002', true)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- Rutas con trazado en CDMX (formato [longitud, latitud])
-- =====================================================================
INSERT INTO routes (id, name, path, active)
VALUES (
  'b2000000-0000-4000-8000-000000000001',
  'Ruta Norte – Colonia del Valle',
  '[[-99.1731,19.3744],[-99.1720,19.3760],[-99.1705,19.3775],[-99.1690,19.3790],[-99.1675,19.3808],[-99.1660,19.3825]]'::jsonb,
  true
),
(
  'b2000000-0000-4000-8000-000000000002',
  'Ruta Sur – Santa Cruz Atoyac',
  '[[-99.1620,19.3690],[-99.1605,19.3705],[-99.1590,19.3720],[-99.1575,19.3738],[-99.1560,19.3755]]'::jsonb,
  true
)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- Puntos de recolección
-- =====================================================================
INSERT INTO collection_points (route_id, name, latitude, longitude, sequence)
VALUES
  ('b2000000-0000-4000-8000-000000000001', 'Esquina Insurgentes / Álvaro Obregón',  19.3760, -99.1720, 1),
  ('b2000000-0000-4000-8000-000000000001', 'Frente a Mercado de Medellín',           19.3790, -99.1690, 2),
  ('b2000000-0000-4000-8000-000000000001', 'Parque Hundido – acceso norte',          19.3825, -99.1660, 3),
  ('b2000000-0000-4000-8000-000000000002', 'Plaza Santa Cruz Atoyac',                19.3705, -99.1605, 1),
  ('b2000000-0000-4000-8000-000000000002', 'Calle Xochicalco esq. Barros Sierra',   19.3720, -99.1590, 2),
  ('b2000000-0000-4000-8000-000000000002', 'Unidad Habitacional CTM',                19.3755, -99.1560, 3)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- Avisos públicos de ejemplo
-- =====================================================================
INSERT INTO notices (route_id, message)
SELECT 'b2000000-0000-4000-8000-000000000001',
       'El servicio de Ruta Norte operará con 15 minutos de retraso este día por obras viales.'
WHERE NOT EXISTS (
  SELECT 1 FROM notices
  WHERE route_id = 'b2000000-0000-4000-8000-000000000001'
  LIMIT 1
);

INSERT INTO notices (route_id, message)
SELECT 'b2000000-0000-4000-8000-000000000002',
       'Ruta Sur operará con normalidad. Gracias por usar el servicio municipal.'
WHERE NOT EXISTS (
  SELECT 1 FROM notices
  WHERE route_id = 'b2000000-0000-4000-8000-000000000002'
  LIMIT 1
);

COMMIT;

-- =====================================================================
-- Para completar la demo necesitas:
-- 1. Crear un chofer desde el panel (Choferes → Nuevo chofer).
--    Anota la contraseña temporal que se muestra.
-- 2. Programar un servicio desde Programación → Nueva programación:
--    elige una ruta, camión y el chofer creado, con fecha de hoy.
-- 3. En el APK el chofer entra con la contraseña temporal,
--    Keycloak pide cambiarla, y luego ve la asignación del día.
-- =====================================================================
