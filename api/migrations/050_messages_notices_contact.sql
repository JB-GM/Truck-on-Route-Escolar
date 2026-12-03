-- 050 · Comunicación: contacto municipal, avisos y mensajes (tarea 5, issue #6).
-- Requiere 020_catalog (routes) y 021_services_points (services).
-- No crea cuentas, no guarda contraseñas ni binarios de imágenes.

-- Un único registro. Campos null mientras el administrador no lo configure.
CREATE TABLE municipality_contact (
  id BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
  name VARCHAR(100) CHECK (char_length(btrim(name)) BETWEEN 1 AND 100),
  email VARCHAR(254) CHECK (email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'),
  phone VARCHAR(30) CHECK (char_length(btrim(phone)) BETWEEN 1 AND 30),
  whatsapp VARCHAR(30) CHECK (whatsapp ~ '^\+?[0-9 ().-]{7,30}$'),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE notices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  route_id UUID NOT NULL REFERENCES routes (id),
  message VARCHAR(500) NOT NULL CHECK (char_length(btrim(message)) BETWEEN 1 AND 500),
  -- Clave opcional para avisos automáticos (inicio, pausa, desvío...):
  -- evita duplicarlos si la acción se reintenta.
  event_key VARCHAR(200) UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX notices_created_idx ON notices (created_at DESC);
CREATE INDEX notices_route_created_idx ON notices (route_id, created_at DESC);

-- image_id del contrato = id del mensaje; no hay tabla de adjuntos.
CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services (id),
  sender_id TEXT NOT NULL CHECK (char_length(sender_id) > 0),
  text VARCHAR(2000) CHECK (text IS NULL OR char_length(btrim(text)) BETWEEN 1 AND 2000),
  -- Ruta relativa dentro del volumen privado de imágenes, nunca absoluta.
  image_path TEXT CHECK (image_path IS NULL OR (image_path !~ '^/' AND image_path !~ '\.\.')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (text IS NOT NULL OR image_path IS NOT NULL)
);
CREATE INDEX messages_service_created_idx ON messages (service_id, created_at);
