-- 030_current_positions · Tarea 3 (chofer B, issue #4).
-- Última posición y avance de cada servicio (Position de specs/02-contrato.md).
-- Requiere 021_services_points (services).
-- Una fila por servicio que se sobrescribe: no hay historial de GPS (spec 03).
-- Durante la pausa no se guardan posiciones; la API las rechaza con 409.
-- Columnas alineadas con la consulta pública (public_routes_repository.dart).
CREATE TABLE current_positions (
  service_id uuid PRIMARY KEY REFERENCES services (id),
  latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  recorded_at timestamptz NOT NULL,
  progress double precision NOT NULL CHECK (progress BETWEEN 0 AND 1),
  updated_at timestamptz NOT NULL DEFAULT now()
);
