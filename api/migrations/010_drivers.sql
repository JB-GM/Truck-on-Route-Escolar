-- 010_drivers · Tarea 2 (chofer A, issue #3).
-- Perfil de negocio del chofer (recurso Driver de specs/02-contrato.md).
-- La cuenta y la contraseña viven en Keycloak: esta tabla nunca guarda
-- contraseñas. keycloak_id es el sub OIDC, texto opaco y único.
-- El username solo se envía a Keycloak al crear la cuenta; no se guarda aquí.
CREATE TABLE drivers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  keycloak_id text NOT NULL UNIQUE CHECK (btrim(keycloak_id) <> ''),
  name text NOT NULL CHECK (btrim(name) <> '' AND char_length(name) <= 100),
  phone text NOT NULL CHECK (btrim(phone) <> '' AND char_length(phone) <= 30),
  active boolean NOT NULL DEFAULT true
);
