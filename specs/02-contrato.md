# Contrato propuesto · pendiente de implementación

Este archivo coordina al equipo; **no significa que los endpoints existan**.
El contrato ejecutable actual está en `api/openapi.yaml`: health y ready.
Antes de implementar cada familia, añadir aquí campos/ejemplos exactos y criterios
en el issue; solo después de probarla se incorpora a OpenAPI.

Base `/api/v1`. Roles: público, chofer, administrador. Fechas UTC, UUID y snake_case.

## Público · tareas 4 y 5

- GET /public/routes?search=&latitude=&longitude=: rutas activas/cercanas.
- GET /public/routes/{id}: trazado, puntos y recorrido activo con última posición,
  updated_at, estado, avance y ETA por punto. Solo campos de operación; sin datos
  personales del chofer ni coordenadas de descarga.
- GET /public/notices?route_id=: avisos del servicio.
- GET /public/contact: name, email, phone, whatsapp del municipio.

## Identidad y catálogos · tareas 2 y 1

- GET /me: identidad y rol autenticados.
- GET/POST /drivers; PATCH /drivers/{id}: administrador; crea identidad en Keycloak.
- GET/POST /trucks; PATCH /trucks/{id}: administrador.
- GET/POST /routes; GET/PATCH /routes/{id}: administrador; trazado y puntos.
- GET/POST /services; PATCH /services/{id}: administrador; programación/asignación.
- PATCH /contact: administrador.

No borrar rutas/camiones asignados: desactivarlos. Un cambio de ruta durante un
recorrido debe notificar y reiniciar/recalcular su avance según acuerdo del issue.

## Recorridos y comunicación · tareas 3 y 5

- GET /driver/assignment: chofer, únicamente su asignación del día.
- POST /services/{id}/start|pause|resume|complete: chofer asignado.
- PUT /services/{id}/position: chofer asignado, latitude, longitude, recorded_at;
  rechazar actualización si no está activo o si es anterior a la última guardada.
- PATCH /services/{id}/points/{point_id}: chofer asignado, estado y motivo.
- GET/POST /services/{id}/messages: admin o chofer asignado; texto y/o imagen.
- POST /services/{id}/images: multipart, admin o chofer asignado; devuelve image_id.
- GET /images/{id}: lectura protegida para participantes del mismo servicio.
- POST /notices: administrador, route_id, message.

Las acciones separadas permiten validar transiciones: scheduled → active,
active ↔ paused, active/paused → completed. Cancelar desde administración.
El administrador puede ver todos los servicios; chofer solo los asignados.

## Modelos mínimos

Driver: id, keycloak_id, name, phone, active (sin contraseña).
Truck: id, label, plate, active.
Route: id, name, path, points, active. Path = lista de pares [longitude, latitude];
point = id, name, latitude, longitude, sequence.
Service: id, route_id, truck_id, driver_id, service_date, status.
Position: service_id, latitude, longitude, recorded_at, progress.
Message: id, service_id, sender_id, text, image_id, created_at.
Notice: id, route_id, message, created_at.

OpenAPI debe detallar esquemas, validaciones y permisos al implementar cada grupo.
No programar clientes basándose en campos inventados fuera de este acuerdo.
