# Modelo mínimo acordado

Base `truck`: drivers, trucks, routes, collection_points, services,
service_points (estado de atención), current_positions (una por servicio), messages,
notices y municipality_contact (un registro). Keycloak usa base `keycloak` separada.

- Route tiene muchos collection_points ordenados; path JSONB [longitud, latitud].
- Service referencia route, truck y driver; sus puntos guardan atención y motivo.
- Al programar, copiar path en services y datos de cada punto en service_points
  con IDs propios. Editar route no modifica servicios ya programados.
- services guarda revision desde 1; current_positions guarda progress 0..1,
  coordenadas y recorded_at. El cambio de tramo pendiente conserva prefijo recorrido.
- Current_position se sobrescribe; no crear historial de GPS.
- Message pertenece a un service y emisor autenticado; guardar ruta relativa de
  imagen en almacenamiento privado, no binario en la base ni URL pública.
- Si hay imagen, su image_id es el mismo id del mensaje. No tabla de adjuntos
  ni subida separada; una solicitud multipart crea texto/imagen y registro juntos.
- Notice pertenece a una route; municipio mantiene email/teléfono/WhatsApp.

Este es diseño pendiente, **las tablas de negocio aún no existen**. Implementarlas
con scripts SQL numerados en api/migrations y registrar qué scripts se aplicaron.
El responsable del módulo crea su migración; coordinar claves foráneas y orden en
el issue. No modificar migraciones ya aplicadas: añadir otra.

Orden y responsables: 010_drivers (chofer A); 020_catalog y 021_services_points
(admin, con revisión de campos por chofer B); 030_current_positions (chofer B);
050_messages_notices_contact (ciudadano B). Usar números siguientes para cambios
posteriores y anunciar dependencias en el issue. Ciudadano A no crea tablas.
Chofer A prepara el aplicador de scripts y su tabla técnica schema_migrations;
ningún módulo crea otro mecanismo de migración ni ejecuta SQL ad hoc desde Flutter.

UUID como PK, claves foráneas, NOT NULL y validaciones de coordenadas/estados.
Prevenir asignación simultánea de camión, chofer o ruta a recorridos activos con
restricciones y transacción. No guardar contraseñas ni perfiles de ciudadanos.
También impedir duplicados no cancelados por día según spec 02. UUID PK; el sub
de Keycloak es texto opaco único en drivers.keycloak_id y en messages.sender_id.
Las migraciones no crean cuentas de Keycloak ni incluyen datos reales.
