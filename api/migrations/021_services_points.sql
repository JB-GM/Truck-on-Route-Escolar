-- 021_services_points · Administración (issue #2).
-- Requiere 010_drivers y 020_catalog. Compatible con 030 y la consulta pública.
-- La API debe copiar path/puntos y validar disponibilidad en una transacción.
CREATE TABLE services (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  route_id uuid NOT NULL REFERENCES routes (id),
  truck_id uuid NOT NULL REFERENCES trucks (id),
  driver_id uuid NOT NULL REFERENCES drivers (id),
  service_date date NOT NULL,
  status text NOT NULL DEFAULT 'scheduled'
    CHECK (status IN ('scheduled', 'active', 'paused', 'completed', 'cancelled')),
  path jsonb NOT NULL CHECK (is_valid_route_path(path)),
  revision integer NOT NULL DEFAULT 1 CHECK (revision >= 1)
);

-- Un recurso solo se programa una vez al día, salvo asignaciones canceladas.
-- Un servicio completed sigue reservando sus recursos para esa jornada.
CREATE UNIQUE INDEX services_route_day_unique ON services (route_id, service_date)
  WHERE status <> 'cancelled';
CREATE UNIQUE INDEX services_truck_day_unique ON services (truck_id, service_date)
  WHERE status <> 'cancelled';
CREATE UNIQUE INDEX services_driver_day_unique ON services (driver_id, service_date)
  WHERE status <> 'cancelled';

-- Dos ejecuciones simultáneas no pueden compartir recursos entre días.
-- Además, POST/PATCH validarán contra active/paused antes de reservar scheduled.
CREATE UNIQUE INDEX services_route_running_unique ON services (route_id)
  WHERE status IN ('active', 'paused');
CREATE UNIQUE INDEX services_truck_running_unique ON services (truck_id)
  WHERE status IN ('active', 'paused');
CREATE UNIQUE INDEX services_driver_running_unique ON services (driver_id)
  WHERE status IN ('active', 'paused');
CREATE INDEX services_date_idx ON services (service_date);

-- IDs propios: no referencian los puntos del catálogo. Son una instantánea.
CREATE TABLE service_points (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id uuid NOT NULL REFERENCES services (id),
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 100 AND btrim(name) <> ''),
  latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  sequence integer NOT NULL CHECK (sequence >= 1),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'attended', 'skipped')),
  reason text,
  CHECK (
    (status = 'skipped' AND reason IS NOT NULL AND char_length(btrim(reason)) BETWEEN 1 AND 300)
    OR (status IN ('pending', 'attended') AND reason IS NULL)
  ),
  UNIQUE (service_id, sequence)
);