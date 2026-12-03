-- 020_catalog · Administración (issue #2). Requiere el aplicador común.
-- Solo estructura: sin datos del municipio ni credenciales.

-- Path JSON [longitud, latitud], validado también al guardar desde la API.
CREATE FUNCTION is_valid_route_path(path_value jsonb)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE
  vertex jsonb;
  previous_vertex jsonb;
BEGIN
  IF path_value IS NULL OR jsonb_typeof(path_value) <> 'array' THEN
    RETURN false;
  END IF;
  IF jsonb_array_length(path_value) NOT BETWEEN 2 AND 2000 THEN
    RETURN false;
  END IF;
  FOR vertex IN SELECT item FROM jsonb_array_elements(path_value) AS vertices(item) LOOP
    IF jsonb_typeof(vertex) <> 'array' THEN RETURN false; END IF;
    IF jsonb_array_length(vertex) <> 2 THEN RETURN false; END IF;
    IF jsonb_typeof(vertex->0) <> 'number' OR jsonb_typeof(vertex->1) <> 'number' THEN
      RETURN false;
    END IF;
    IF (vertex->>0)::numeric NOT BETWEEN -180 AND 180
       OR (vertex->>1)::numeric NOT BETWEEN -90 AND 90 THEN
      RETURN false;
    END IF;
    IF previous_vertex IS NOT NULL AND previous_vertex = vertex THEN
      RETURN false;
    END IF;
    previous_vertex := vertex;
  END LOOP;
  RETURN true;
END;
$$;

CREATE TABLE trucks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  label text NOT NULL CHECK (char_length(label) BETWEEN 1 AND 60 AND btrim(label) <> ''),
  plate text NOT NULL CHECK (char_length(plate) BETWEEN 1 AND 20 AND btrim(plate) <> ''),
  active boolean NOT NULL DEFAULT true
);
CREATE UNIQUE INDEX trucks_plate_unique ON trucks (upper(btrim(plate)));

CREATE TABLE routes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 100 AND btrim(name) <> ''),
  path jsonb NOT NULL CHECK (is_valid_route_path(path)),
  active boolean NOT NULL DEFAULT true
);

CREATE TABLE collection_points (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  route_id uuid NOT NULL REFERENCES routes (id),
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 100 AND btrim(name) <> ''),
  latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  sequence integer NOT NULL CHECK (sequence >= 1),
  UNIQUE (route_id, sequence)
);