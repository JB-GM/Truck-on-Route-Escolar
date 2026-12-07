-- Agrega el nombre de usuario de Keycloak al perfil de negocio del chofer
-- para que el administrador pueda consultarlo sin llamar a Keycloak.
ALTER TABLE drivers ADD COLUMN IF NOT EXISTS username text NOT NULL DEFAULT '';
