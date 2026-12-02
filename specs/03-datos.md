# Modelo mínimo acordado

Base `truck`: drivers, trucks, routes, collection_points, services,
service_points (estado de atención), current_positions (una por servicio), messages,
notices y municipality_contact (un registro). Keycloak usa base `keycloak` separada.

- Route tiene muchos collection_points ordenados; path JSONB [longitud, latitud].
- Service referencia route, truck y driver; sus puntos guardan atención y motivo.
- Current_position se sobrescribe; no crear historial de GPS.
- Message pertenece a un service y emisor autenticado; guardar ruta relativa de
  imagen en almacenamiento privado, no binario en la base ni URL pública.
- Notice pertenece a una route; municipio mantiene email/teléfono/WhatsApp.

Este es diseño pendiente, **las tablas de negocio aún no existen**. Implementarlas
con scripts SQL numerados en api/migrations y registrar qué scripts se aplicaron.
El responsable del módulo crea su migración; coordinar claves foráneas y orden en
el issue. No modificar migraciones ya aplicadas: añadir otra.

UUID como PK, claves foráneas, NOT NULL y validaciones de coordenadas/estados.
Prevenir asignación simultánea de camión, chofer o ruta a recorridos activos con
restricciones y transacción. No guardar contraseñas ni perfiles de ciudadanos.
