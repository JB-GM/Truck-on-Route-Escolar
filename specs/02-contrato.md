# Contrato común de integración

Este archivo coordina campos y reglas comunes. Para saber qué operaciones existen,
consultar el contrato implementado y sus pruebas; no reimplementar las ya integradas.
El contrato HTTP implementado completo está en `api/openapi.yaml`.
Los campos y reglas siguientes son el acuerdo inicial para generar código.
Las ampliaciones se proponen en el issue y las aprueba JB-GM; solo después de
implementar/probar cada operación se incorpora a OpenAPI.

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

No borrar rutas/camiones asignados: desactivarlos. Cambiar la ruta fija solo afecta
futuras programaciones. El servicio guarda copia del trazado y sus puntos.
El desvío de un servicio pausado se modifica mediante remaining_path, descrito abajo.

## Recorridos y comunicación · tareas 3 y 5

- GET /driver/assignment: chofer, únicamente su asignación del día.
- POST /services/{id}/start|pause|resume|complete: chofer asignado.
- PUT /services/{id}/position: chofer asignado, latitude, longitude, recorded_at;
  rechazar actualización si no está activo o si es anterior a la última guardada.
- PATCH /services/{id}/points/{point_id}: chofer asignado, estado y motivo.
- GET/POST /services/{id}/messages: admin o chofer asignado; texto y/o imagen.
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

## Campos, validación y respuestas comunes

Todos los campos son obligatorios salvo los marcados opcionales o null. Un POST
devuelve 201 y objeto creado; GET/PATCH/acciones devuelven 200 y objeto actualizado.
No se implementa DELETE. PATCH admite únicamente campos documentados y al menos
uno; rechazar campos desconocidos con 400. Listas devuelven {"items": [...]}.
El servidor genera id, timestamps, emisor, avance y ETA; nunca confiar en el cliente.

- `Driver`: id UUID, keycloak_id string (sub OIDC), name string 1–100, phone
  string 1–30, active boolean. POST: username 3–50 [a-zA-Z0-9._-], name, phone;
  no contraseña en JSON. PATCH: name, phone o active. Integración de credenciales
  iniciales: spec 20; POST devuelve {driver:Driver,temporary_password:string}
  visible una única vez al administrador, nunca se guarda ni registra.
  GET /me: {id: sub OIDC, name: string, role: administrador|chofer,
  driver_id: UUID|null}. GET /drivers lista perfiles de negocio, no exporta identidades.
- `Truck`: id UUID, label string 1–60, plate string 1–20 única, active boolean.
  POST label/plate; active=true inicial. PATCH label/plate/active.
- `Route`: id UUID, name string 1–100, path pares [longitude,latitude] (2–2000
  vértices, orden de recorrido), points lista ordenada, active boolean.
  Punto: id UUID, name 1–100, latitude -90..90, longitude -180..180, sequence
  entero desde 1 sin huecos. POST: name/path/points (sin id de punto); active=true.
  PATCH: name/path/points/active. En points conservar id al editar; id ausente crea.
  Servidor reemplaza lista atómicamente; no modifica copias de servicios existentes.
- `Service`: id, route_id, truck_id, driver_id UUID; service_date YYYY-MM-DD;
  status enum; path y points copiados; position null o `Position`; revision entero
  desde 1. POST: route_id/truck_id/driver_id/service_date. Estado inicial scheduled.
  GET /services?date=YYYY-MM-DD: lista completa para admin; sin date, día local.
  PATCH antes de inicio: driver_id/truck_id/service_date. PATCH status=cancelled
  cancela scheduled/active/paused. No editar completed/cancelled (409).
- `Position`: latitude, longitude, recorded_at UTC, progress número 0..1.
  PUT acepta solo latitude/longitude/recorded_at. Rechazar coordenadas inválidas,
  tiempo más de 2 minutos en el futuro y posiciones anteriores/iguales a la última.
  El servidor calcula progress por distancia sobre el trazado (no índice de vértice).
- Punto en servicio: id UUID propio, name/latitude/longitude/sequence copiados,
  status pending|attended|skipped, reason string|null. PATCH usa ese id propio,
  status attended o skipped, reason obligatorio 1–300 si skipped; null si attended.
- `Message`: id UUID, service_id UUID, sender_id sub OIDC, text string|null,
  image_id UUID|null, created_at UTC. POST siempre multipart/form-data: `text`
  opcional hasta 2000 caracteres y `image` opcional JPEG/PNG hasta 5 MB. Al menos
  uno presente; texto vacío no cuenta. image_id equivale al id del mensaje si tiene
  imagen. GET /images/{id} usa ese id y devuelve bytes con tipo real. GET messages:
  últimos 100 ordenados de antiguo a reciente; mismos IDs permiten evitar duplicados.
- `Notice`: id UUID, route_id UUID, message string 1–500, created_at UTC. POST
  route_id/message. GET últimos 100; route_id opcional para filtrar. Generar aviso
  también al iniciar/pausar/reanudar/cancelar/desviar; sin duplicarlo por reintento.
- Contact: name 1–100, email válido hasta 254, phone 1–30, whatsapp 1–30
  (número internacional, sin URL). PATCH campos individuales; sin configuración,
  GET devuelve campos null y la UI indica "Contacto aún no configurado".

## Consulta pública y ETA

GET /public/routes solo lista rutas con servicio active o paused. Respuesta por
elemento: id (ruta), name, distance_m number|null y service {id,status,truck_label}.
search filtra nombre sin distinguir mayúsculas. Coordenadas opcionales, pero deben
venir juntas. Ordenar por distancia al trazado si hay GPS; sin GPS por nombre.
No restringir a una sola ruta: seleccionar la más cercana inicialmente en el cliente.

GET /public/routes/{id}: {id,name,path,points,service}. Si no tiene recorrido
active/paused, 404. service contiene id,status,truck_label,revision,position,
stale boolean, eta_by_point [{point_id,eta_minutes:number|null}]. Nunca driver_id,
keycloak_id, teléfono del chofer ni credenciales. Points son los del servicio.
Sin posición, position=null, stale=true, progreso visual cero. stale=true si
recorded_at tiene más de 120 segundos. ETA null si paused, stale, sin posición,
o punto atendido/omitido. Velocidad escolar inicial: AVG_SPEED_KMH=10 en backend;
ETA = distancia pendiente sobre trazado / velocidad, redondeada hacia arriba.
Puntos fuera del trazado (más de 100 m) se rechazan al crear/editar (400).
ETA y distance_m los calcula servidor; ciudadano A solo representa, ciudadano B
es dueño del cálculo de ETA. No prometer tráfico ni localización continua.

## Asignación, acciones e incidentes

Solo una asignación no cancelada por camión, chofer y ruta en un mismo día.
409 si se repite; no asignar recursos inactivos ni reutilizarlos simultáneamente
entre días con un servicio aún active/paused. Resolverlo en transacción y con
restricciones SQL. GET /driver/assignment devuelve el servicio del día o null
si no tiene asignación. Un chofer solo accede al suyo; administrador puede leer todos.

POST start/resume/complete: cuerpo {}. Pause: {reason:string 1–300}. start solo
scheduled; pause solo active; resume solo paused; complete active/paused. Aplicar
acción ya aplicada devuelve el estado actual sin duplicar efectos. Otras
transiciones: 409. El administrador puede pausar/reanudar por un incidente; start
y complete pertenecen al chofer asignado. Al cancelar/finalizar detener publicación
pública y nuevas posiciones. No guardar ubicaciones de descarga durante pausa.

Incidente: admin pausa, PATCH /services/{id} con {remaining_path:[[lon,lat],...]}
reemplaza solo el tramo pendiente en ese servicio (no ruta fija). El nuevo tramo
debe iniciar a menos de 100 m de la última posición válida, conservar paso por
puntos pendientes y tener al menos dos vértices. Sin posición todavía, reemplaza
todo el trazado. Guardar prefijo recorrido y unir al nuevo tramo; recalcular la
fracción progress respecto a la nueva longitud, conservar puntos atendidos,
incrementar revision y generar aviso. Chofer recarga revision antes de reanudar;
GPS fuera del trazado no avanza. Sin cambios de ruta desde la app del chofer.

## Errores que deben probar todos los módulos

400 validation_error; 401 unauthorized; 403 forbidden; 404 not_found;
409 conflict; 413 image_too_large; 415 unsupported_image; 503 dependency_unavailable.
Cuerpo: {"error":{"code":"...","message":"Descripción en español"}}.
Sin token o JWT inválido: 401; JWT válido sin rol/propiedad: 403.
Fallo de Keycloak/DB no se presenta como 200 ni como registro creado. No devolver
stack traces, SQL, tokens ni contraseñas. Implementar CORS solo para WEB_ORIGIN;
OPTIONS de preflight permitido, operaciones privadas siempre verifican JWT.

## Integración final autorizada

Se habilita el alcance pendiente de todas las tareas por instrucción expresa de
JB-GM, conservando contratos y roles. Se completan comunicación privada e imágenes,
contacto/avisos editables, incidentes HTTP, avance conservador y conexiones reales
web/móvil. No se consideran terminadas por verse como demo. Criterio final: los
8 escenarios de aceptación de spec 01 con API/DB local actualizadas y builds.

PATCH contact permite null explícito para limpiar un campo opcional. Mensajes
multipart: máximo 5 MB por imagen, límite total 5 MB +64 KB; solo PNG/JPEG realmente
decodificables. Imágenes privadas en volumen, sin URLs públicas ni credenciales.

Service privado incluye route_name y truck_label (solo lectura) para identificar la asignación sin exponer catálogos al chofer. El contacto se conserva en memoria al entrar para consultarlo si se pierde conexión.

Contacto: teléfono admite 7–15 dígitos con + opcional y separadores; WhatsApp requiere 10–15 dígitos internacionales con los mismos separadores. Rechazar URL o texto no marcable con 400.
