# Acuerdos comunes

> Estado actualizado: consultar docs/TEAM_HANDOFF.md y docs/VALIDACION_INTEGRACION.md.
> La API y las conexiones Flutter ya están implementadas en la integración final.
> Paquetes acordados añadidos: API image 4.13.1/mime 2.0.0; Flutter url_launcher
> 6.3.3 en ambas apps. Mantener los lockfiles y no duplicar clientes/backends.


## Herramientas

Flutter 3.47.2 y Dart 3.13.2 para ambos clientes y API. PostgreSQL 17.12,
pgAdmin 9.19 y Keycloak 26.8.2 mediante compose. APK Android y web en Chrome;
iOS y publicación en tiendas quedan fuera de esta entrega.

API con Shelf y postgres; SQL directo parametrizado, sin ORM. Un solo servidor,
una base de negocio y el volumen privado chat_images para las imágenes. Sin microservicios, Redis, Kubernetes ni múltiples municipios todavía.
Keycloak administra las contraseñas en su propia base.

Flutter usa Material 3 y ChangeNotifier/Listenable de Flutter para el estado.
Una pantalla consume un servicio HTTP y modelos sencillos. No agregar Riverpod,
Bloc, Firebase, generación de código ni repositorios abstractos por defecto.
Paquetes acordados e instalados en sus módulos: http 1.6.0 (HTTP),
flutter_map 8.4.0 (mapa), geolocator 14.1.2 (GPS), flutter_appauth 13.1.0 (login
móvil), openid_client 0.4.10+2 (OIDC web con PKCE), image_picker 1.2.4 (fotos),
jose 0.3.5+2 (verificación JWT en API). Para el editor admin, pub resolvió
flutter_map 8.4.0 con latlong2 0.10.1; ambas dependencias quedan fijadas
explícitamente en apps/admin/pubspec.yaml y lockfile.
Las versiones y los lockfiles están integrados y verificados con análisis, pruebas
y builds. Añadidos para la integración: image 4.13.1 y mime 2.0.0 en API,
yaml 3.1.4 solo para exportación/pruebas de contrato, url_launcher 6.3.3 en ambas
apps. No actualizar paquetes ni cambiar biblioteca por persona sin coordinarlo.
Referencias: [http](https://pub.dev/packages/http),
[flutter_map](https://pub.dev/packages/flutter_map),
[geolocator](https://pub.dev/packages/geolocator),
[AppAuth](https://pub.dev/packages/flutter_appauth),
[OIDC web](https://pub.dev/packages/openid_client),
[image_picker](https://pub.dev/packages/image_picker), [jose](https://pub.dev/packages/jose).

## Organización

API: `lib/src/modules/<modulo>/{controller,service,repository}.dart`, modelos
simples en el módulo y utilidades pequeñas en `core/`. Añadir archivos al usarlos;
no crear capas vacías. Módulos: identidad, catálogo, recorridos y comunicación.
Flutter: `lib/core/` para HTTP/configuración/tema y `lib/features/<funcionalidad>/`
para pantallas, estado y modelos. Evitar una arquitectura de múltiples capas vacías.

Código en inglés (snake_case en archivos, lowerCamelCase en Dart), interfaz y
documentación en español. Formato dart format y lints del SDK. No copiar modelos
entre ramas con campos distintos; el contrato define los JSON comunes.

## API y datos

REST JSON, prefijo `/api/v1`. Identificadores UUID, fechas ISO 8601 UTC,
`service_date` como YYYY-MM-DD del municipio. Elegir la zona real del municipio
antes de programar horarios; por defecto de desarrollo America/Mexico_City.
JSON snake_case. Listas `{"items": [...]}`, objeto directo en detalle.
Error `{"error":{"code":"...","message":"..."}}`.
HTTP 200/201/204, validación 400, sin sesión 401, permiso 403, inexistente 404,
asignación incompatible 409. Consultas con parámetros SQL, nunca interpolar entradas.

Ruta fija = trazado y puntos guardados. Recorrido = ejecución de una ruta en un
día con camión y chofer. Un camión por recorrido; impedir asignaciones activas
simultáneas del mismo camión/chofer/ruta. Estados: scheduled, active, paused,
completed, cancelled. GPS solo mientras active; enviar cada 60 segundos.
Guardar únicamente última posición y avance; una lectura de GPS no demuestra por
sí sola que se recorrió un tramo. Primer cálculo: proyectar sobre ruta y avanzar
en orden; desviaciones se notifican al admin y no deben saltar a un tramo futuro.

ETA escolar aproximada por distancia restante a puntos y velocidad configurada;
mostrar "aproximado", no prometer tráfico real. En pausa no publicar ETA válida.
Si GPS supera 2 minutos, mostrar última actualización y "sin actualización".
Consultar posición desde clientes cada 60 segundos; sin WebSocket en esta entrega.

## Acceso y configuración

Ciudadano anónimo solo lectura pública. Login Keycloak Authorization Code + PKCE;
roles exactos `administrador` y `chofer`. La API verifica firma, issuer, audience
`truck-api`, caducidad y rol. El rol no se decide en Flutter. No publicar endpoints
privados antes de verificar el middleware y pruebas 401/403.

Las cuentas de chofer las crea el administrador mediante la API integrada con
Keycloak (tarea 2); no existe registro público. La primera cuenta administradora
se crea con tools/start_local.ps1 (o manualmente en el realm), nunca en Git.

Configurar URL con `--dart-define=API_BASE_URL=...` al integrar HTTP. Secretos solo
en el .env de la raíz; nunca `dart-define`, JavaScript, APK o repositorio. Keycloak móvil
debe usar issuer accesible desde el teléfono, no el localhost de la computadora.
El hostname se fijará al probar integración en la red del equipo.

## Mapa y avisos

OpenStreetMap con atribución visible, User-Agent identificable y sin descarga
masiva de teselas. Flutter_map dibuja la ruta del administrador: no se contratará
un servicio de optimización de rutas. Ver [política OSM](https://operations.osmfoundation.org/policies/tiles/).

Gris = recorrido, verde = pendiente. Rechazar GPS permite buscar rutas por nombre.
La ubicación ciudadana se usa localmente/consulta de cercanía; no guardar perfiles
ni historial de ciudadanos. Las coordenadas de chofer nunca se comparten fuera
del recorrido activo; en pausa queda su última ubicación de recolección.

Avisos: inicio, pausa, reanudación, cancelación y cambios de ruta. Primera entrega:
lista de avisos y aviso local mientras se utiliza la app. Push con la app cerrada
se evaluará después; no afirmar que está implementado. Chat privado admin/chofer
con texto e imágenes JPEG/PNG de hasta 5 MB; validar tipo/tamaño y proteger lectura.

## SDK e integración vigentes

Los clientes features/auth están conectados mediante PKCE y sesión en memoria.
LiveAdminDashboard reutiliza features/drivers del PR #46; LiveDriverScreen integra
perfil, asignación y operación. No sustituirlos por los probes SDK o previews.
Leer TEAM_HANDOFF y VALIDACION_INTEGRACION para continuar desde el estado real.
