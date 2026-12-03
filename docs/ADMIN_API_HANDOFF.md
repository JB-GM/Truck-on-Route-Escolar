# Continuación de tareas 2 y 3 · API administrativa

Leer primero AGENTS.md, specs/02-contrato.md, api/openapi.yaml y la spec propia.
Esta entrega añade catálogos y programación reales a la API existente. No crear
otro backend ni cambiar los DTO. La web del dashboard mantiene catálogos demo
hasta conectar su cliente HTTP; los endpoints descritos aquí sí usan PostgreSQL.

## Preparación

Fusionar y actualizar main después de aprobación de JB-GM. Aplicar todas las
migraciones con api/tool/migrate.dart siguiendo api/migrations/README.md y
reconstruir la API (docker compose up -d --build api). No borrar volúmenes.
Configurar KEYCLOAK_ISSUER/JWKS según docs/IDENTIDAD.md: sin issuer los módulos
privados quedan deshabilitados. Nunca pasar credenciales de servicio a Flutter.

SDK de autenticación entregado en #41 (ya fusionado). Mientras se preparaba esta
API también se fusionaron login web, perfiles de chofer y operaciones. Conservar
esas implementaciones. Login web/manual: docs/manual-acceso.md. No afirmar que
las pruebas del SDK sustituyen una prueba manual de login contra Keycloak.

## Administración disponible

Todo requiere Authorization: Bearer <access_token> del rol administrador.
Usar JSON, prefijo /api/v1; listas devuelven {items:[...]}. Ver OpenAPI para tipos.

- GET/POST /trucks; PATCH /trucks/{id}. POST label/plate, activo inicialmente;
  PATCH label/plate/active. Recorta espacios y normaliza matrícula a mayúsculas.
- GET/POST /routes; GET/PATCH /routes/{id}. POST name/path/points; mínimo dos
  vértices distintos y un punto. Path [longitud,latitud]. Los puntos incluyen
  name/latitude/longitude/sequence (desde 1, sin huecos), a <=100 m del trazado.
  PATCH points reemplaza la lista atómicamente: conservar id del punto existente,
  omitirlo al crear y excluirlo al quitar; nunca usar IDs de otra ruta.
- GET /services?date=YYYY-MM-DD. Sin date usa el día de America/Mexico_City.
- POST /services: route_id/truck_id/driver_id/service_date. Todos activos; estado
  scheduled. Copia path/puntos en la transacción, generando IDs de servicio propios.
- PATCH /services/{id}: truck_id/driver_id/service_date solo en scheduled;
  por separado {status:cancelled} cancela scheduled/active/paused y publica aviso.
  completed/cancelled no se editan. La ruta del servicio no cambia con esta operación.

HTTP: 400 entrada inválida, 401 JWT ausente/inválido, 403 rol incorrecto, 404
inexistente, 409 matrícula/reserva/estado incompatible, 503 dependencia no disponible.
No usar un error 503 como lista vacía. No hay DELETE. POST no acepta active;
si la web ofrece crearlo inactivo debe adaptar su flujo al contrato, no inventar
campos. El servidor nunca inicia un recorrido al programarlo.

## Tarea 2 · acceso y perfiles

Usar los clientes SDK existentes y GET /me; la API verifica permisos, no Flutter.
Los perfiles se crean mediante el módulo identity fusionado, con cuentas en
Keycloak, no INSERTs desde las apps ni contraseñas en PostgreSQL. GET /drivers
permite al administrador obtener los IDs para programar. No sustituir drivers
por el chofer ficticio del dashboard. Continuar con pantallas de perfiles,
expiración/logout y pruebas manuales de Keycloak/dispositivo.

## Tarea 3 · operación y GPS

La programación ya crea services/service_points compatibles con OperationsRepository.
GET /driver/assignment devuelve el servicio del chofer; usar esos IDs de puntos,
no los de collection_points. Reutilizar los endpoints start/pause/resume/complete,
position y points ya fusionados; la consulta pública muestra solo active/paused.

**Concurrencia:** todas las escrituras relacionadas usan core/database.dart,
Database.write y la misma Session del callback. El bloqueo es advisory xact
7301004 y se libera con commit/rollback. Comprobar perfil, asignación y estado
DENTRO del callback antes de modificar; no comprobar afuera y escribir después.
OperationsController recibe Database en producción y enlaza sus repositorios a
esa Session, evitando iniciar como chofer anterior mientras admin reasigna.
No abrir otra conexión ni llamar Database.write anidado desde ese callback.
La gestión de perfiles comparte el bloqueo al escribir su registro de negocio.

El siguiente PATCH de remaining_path por incidente sigue correspondiendo a tarea 3:
coordinar su enrutamiento antes del catálogo y reutilizar el módulo detour con
Database.write. No cambiar la ruta fija ni rehacer las tablas. Las pantallas
móviles/GPS real, desvíos HTTP y mapa deben seguir sus propios criterios pendientes.

## Verificación de esta entrega

Se probaron handlers Shelf con JWT RS256 de prueba y PostgreSQL 17.12 aislado.
Las claves de prueba no son las del municipio. Incluye 401/403 antes de DB,
persistencia, copia, IDs, reservas concurrentes, rollback, cancelación/aviso,
flujo administrador–chofer y carrera de reasignación/inicio. PostgreSQL real no
implica que haya habido login manual ni navegación en un teléfono.

Desde api/: dart format --output=none --set-exit-if-changed ., dart analyze y
dart test. Para activar integración: TEST_DB_HOST/PORT/NAME/USER/PASSWORD de una
base de pruebas; cada suite crea y elimina su esquema temporal. No usar secretos
reales en ejemplos, commits, mensajes o capturas.
