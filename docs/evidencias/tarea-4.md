# Evidencia · Tarea 4 · ciudadano A, mapa y rutas públicas · issue #5

Responsable: SandraCrz09. Aprobación y fusión: solo JB-GM.
Este informe registra únicamente lo ejecutado; los pendientes siguen abiertos.

## Entorno

- Rama: `fix/5-aceptacion-mapa`. Base: `origin/main` **b43e4bf** (sin
  cambios en main entre 2026-12-03 y 2026-12-05).
- Equipo: computadora Windows 11 de la integrante. Flutter 3.47.2 /
  Dart 3.13.2 (versiones fijadas por el repositorio).
- Servidor local: Docker propio con `tools/start_local.ps1 -PublicHost
  <IPv4 LAN de la computadora>`; migraciones 010, 020, 021, 030 y 050
  aplicadas. APK debug con `tools/build_mobile.ps1` y la misma IP.
- Sin cambios de dependencias, lockfiles, contrato, OpenAPI, `main.dart` ni
  `citizen_map_screen.dart`. Cambio de código solo en `citizen_route_map.dart`
  (M1) y un comentario de `public_routes_repository.dart`.
- Tipos de evidencia: pruebas de widget con **HTTP simulado** y ciclo de vida
  simulado; **HTTP real** contra la API y PostgreSQL locales con datos de
  prueba; una petición real a una tesela. **No hubo prueba en teléfono**.

## Consulta pública con migraciones reales · 2026-12-05

Pendiente de la entrega anterior: confirmar las columnas de
`public_routes_repository.dart` contra las migraciones fusionadas.

1. Comparación de la consulta con `020_catalog.sql`,
   `021_services_points.sql` y `030_current_positions.sql`: todas las
   columnas usadas existen con el tipo esperado (`routes.name`, `trucks.label`,
   `services.status/path/revision/service_date`, `service_points.*`,
   `current_positions.latitude/longitude/recorded_at/progress`). No hizo
   falta cambiar el SQL; se actualizó el comentario que decía «a confirmar».
2. Datos de **prueba** insertados solo en el PostgreSQL local (sin cuentas de
   Keycloak, nombres con «PRUEBA», coordenadas de una plaza pública): una ruta
   `active` con 3 puntos en segmentos desiguales y posición con progress 0.5, y
   una ruta `paused`. No se guarda el script en el repositorio.
3. Peticiones HTTP reales desde la computadora a la IP LAN:

| Petición | Resultado observado |
|---|---|
| `GET /api/v1/public/routes` (base vacía) | 200 `{"items":[]}` |
| `GET /api/v1/public/routes?latitude=…&longitude=…` | 200, dos rutas ordenadas por distancia (11.1 m y 227.3 m), `active` y `paused` |
| `GET /api/v1/public/routes/{id}` ruta activa | 200, `Cache-Control: no-store`, path, 3 puntos por `sequence`, posición, `stale: false`, ETA del servidor (`null` en punto atendido) |
| `GET /api/v1/public/routes/{id}` ruta en pausa | 200, `eta_minutes: null` |
| Búsqueda de `driver`, nombre o teléfono del chofer en el detalle | No aparece |
| `GET /api/v1/public/notices` y `/public/contact` (base vacía) | 200, lista vacía y campos `null` |

## M1 · Teselas reales de OpenStreetMap

Estado: **pendiente de prueba física**.

Lo ejecutado:

1. Inspección de `citizen_route_map.dart` en b43e4bf: `TileLayer` con
   `https://tile.openstreetmap.org/{z}/{x}/{y}.png`,
   `userAgentPackageName: com.tuescuela.truck_on_route_mobile` y atribución
   «© OpenStreetMap contributors» visible como botón que abre
   `https://www.openstreetmap.org/copyright`.
2. Petición de una sola tesela (nivel 12) desde la red del equipo con el mismo
   User-Agent que usa la app → **HTTP 200, `image/png`, 44 899 bytes**.
   Confirma que el proveedor responde desde esta red; **no** acredita que el
   teléfono las muestre.
3. Prueba de widget existente «muestra mapa, atribución OSM y leyenda
   gris/verde» (con teselas desactivadas en pruebas) → pasa.

### Estado comprensible ante fallo de teselas · 2026-12-05

La spec pide mostrar un estado comprensible si las teselas fallan.

1. Reproducción: nueva prueba `test/citizen_map/citizen_route_map_test.dart`
   con un proveedor de teselas que siempre falla (simula sin red o proveedor
   caído). Para inyectarlo se agregó el parámetro opcional `tileProvider` a
   `CitizenRouteMap` (null = proveedor de red de siempre). Con el código
   anterior: **`+1 -1: Some tests failed`**; se pedían teselas, fallaban y no
   aparecía ningún aviso, solo el fondo.
2. Corrección en `citizen_route_map.dart`: `errorTileCallback` marca el fallo
   y se muestra sobre el mapa «Mapa base no disponible. La ruta y los puntos
   se muestran sin calles.». Ruta, marcadores y la atribución con su enlace se
   mantienen. Al cambiar de ruta se vuelve a intentar sin el aviso. Sin otro
   proveedor ni biblioteca.
3. Después: **`+2: All tests passed!`** (también comprueba que con teselas
   correctas no aparece el aviso).

### Aviso que no se quitaba al volver la red · 2026-12-08

Observación de oswaldoaguilar12 en la revisión de #52: el aviso solo se
reiniciaba al cambiar de ruta; si volvía la red en la misma ruta, las calles
cargaban pero el aviso seguía encima.

1. Reproducción: prueba «si vuelve la red en la misma ruta se quita el aviso»
   (teselas que fallan, luego vuelven y el mapa se arrastra para pedir
   teselas nuevas). Con el código de `main` ea8841e: **`+0 -1`**, el aviso
   seguía visible.
2. Corrección en `citizen_route_map.dart`: se guarda el momento del último
   fallo y el `tileBuilder` de flutter_map quita el aviso cuando una tesela
   termina de cargar después de ese momento. Los dos cambios de estado se
   aplican al terminar el cuadro, porque flutter_map puede informar el error
   de una tesela ya fallida mientras construye el mapa (en la prueba eso
   lanzaba «setState() called during build»). Sin dependencias nuevas.
3. Después: **`+3: All tests passed!`**. Sin el cambio en
   `citizen_route_map.dart`, la prueba nueva vuelve a fallar.

Pendiente en teléfono real con red: abrir una ruta activa, comprobar calles
y atribución (no solo fondo, polilínea y marcadores), tocar la atribución, y
ver el aviso con el teléfono sin datos.

## M2 · Ubicación, estados y colores

Estado: **pendiente de prueba física** (depende de I1/R2/A3 para una ruta
activa con GPS de dispositivo).

Cubierto hoy solo con pruebas automáticas (HTTP simulado), dentro de la suite
de abajo: GPS aceptado/rechazado/bloqueado/apagado, búsqueda manual, elegir
otra ruta, gris/verde con progress 0, 0.5 y 1 en segmentos desiguales,
pausa, datos antiguos, sin posición, sin red y recorrido terminado.

## M3 · Ciclo de vida del mapa

Estado: **cubierto con pruebas de widget; falta confirmación en teléfono**.

Se agregaron 5 regresiones al grupo «ciclo de vida (M3)» de
`apps/mobile/test/citizen_map/citizen_map_screen_test.dart`, sin tocar la
pantalla:

| Caso | Resultado esperado | Observado |
|---|---|---|
| Ocultar la app y esperar 3 min | Sin consultas; al volver, 1 consulta a los 60 s | Pasa |
| Ocultar y volver 3 veces | Una consulta cada 60 s (sin timers duplicados) | Pasa |
| Volver a la app con Avisos abierto | El mapa sigue suspendido | Pasa |
| Con una ruta abierta | Cada 60 s refresca el detalle, no el listado | Pasa |
| C3: respuesta en vuelo con ETA 12 → 3 min que llega con la app oculta | El aviso de cercanía se muestra al volver | Pasa |

Las pruebas existentes ya cubrían: suspensión al abrir avisos/contacto y
reanudación al cerrar, y cancelación del timer al salir de la pantalla.

Sobre C3 (hallazgo por inspección en `docs/PLAN_CIERRE_EQUIPO.md`):
`_checkAlert` no consulta la visibilidad y consume `shouldAlert` aunque la
app esté oculta, pero muestra el aviso en un `addPostFrameCallback`. Como
Flutter no dibuja cuadros con la app oculta, el aviso se muestra al volver y
no se pierde. La prueba reproduce ese orden: no dibuja cuadros mientras la
app está oculta. **No se reprodujo una pérdida del aviso**, así que no se
cambió código. Falta confirmarlo en el teléfono con Oswaldo (dueño de la
regla C3, #6).

## Comandos y resultados (en esta rama)

| Módulo | Comando | Resultado observado |
|---|---|---|
| mobile | `dart format --output=none --set-exit-if-changed lib test` | 53 archivos, 0 cambios |
| mobile | `flutter analyze` | No issues found! |
| mobile | `flutter test test/citizen_map/citizen_map_screen_test.dart` | `+28: All tests passed!` (23 previas + 5 de M3) |
| mobile | `flutter test test/citizen_map/citizen_route_map_test.dart` | antes de corregir `+1 -1`; después `+2: All tests passed!`. Aviso al volver la red (2026-12-08): antes `+0 -1`; después `+3: All tests passed!` |
| mobile | `flutter test` | `+153: All tests passed!`; el 2026-12-08, sobre `main` ea8841e: `+157: All tests passed!` (format 54 archivos, 0 cambios; analyze sin issues) |
| mobile | `tools/build_mobile.ps1 -PublicHost <IP LAN>` | `Built build\app\outputs\flutter-apk\app-debug.apk` (no versionado) |
| api | `dart format --output=none --set-exit-if-changed .` | 69 archivos, 0 cambios |
| api | `dart analyze` | No issues found! |
| api | `dart test` | `+190 ~30: All tests passed!` (omitidas: integración sin `TEST_DB_HOST`) |

## Pendiente

- M1 en teléfono real: teselas, atribución y enlace, y el aviso sin datos.
  El APK debug y la API local con datos de prueba ya están listos; falta que
  el teléfono, en la misma red, abra la ruta.
- M2 en teléfono con ruta activa y GPS de dispositivo, junto con
  alelylira1-bit (R2) y el entorno común de JB-GM (A3).
- M3 y C3 en teléfono: ocultar/volver con una respuesta en vuelo, con
  oswaldoaguilar12.

## Guía para quien ejecute la prueba en teléfono

La responsable no hará la prueba física. La hace un compañero en la sesión
conjunta del paso 5 de `docs/PLAN_CIERRE_EQUIPO.md` (mismo servidor y red,
entorno A3 de JB-GM, ruta activa iniciada desde la app del chofer según R2).
Anotar aquí solo lo observado, sin coordenadas personales; si algo falla,
registrar primero el error y abrir el hallazgo en #5 antes de corregir.

Preparación: `main` actualizado con esta rama fusionada, o esta rama;
`tools/start_local.ps1 -PublicHost <IPv4 LAN>` en el servidor común y APK con
`tools/build_mobile.ps1 -PublicHost <la misma IP>` (el APK no se sube a Git).

| # | Paso | Resultado esperado | Observado |
|---|---|---|---|
| M1.1 | Abrir como ciudadano una ruta activa con datos móviles o wifi | Calles de OpenStreetMap bajo la ruta gris/verde y los marcadores | |
| M1.2 | Tocar «© OpenStreetMap contributors» | Abre openstreetmap.org/copyright en el navegador | |
| M1.3 | Cerrar la app, quitar internet al teléfono pero seguir en la LAN del servidor (o bloquear tile.openstreetmap.org) y abrir la ruta | Aviso «Mapa base no disponible…»; ruta, marcadores y atribución visibles | |
| M1.4 | Sin salir de la ruta, devolver internet y mover el mapa | Cargan las calles y desaparece el aviso | |
| M2.1 | Aceptar el permiso de ubicación | Rutas ordenadas por cercanía | |
| M2.2 | Rechazar el permiso / apagar el GPS | Mensaje claro y búsqueda manual | |
| M2.3 | Avanzar el chofer por los puntos | Tramo recorrido gris y pendiente verde; ETA y estado del punto cambian | |
| M2.4 | Pausar el recorrido / dejar de enviar posición más de 2 min | «En pausa» sin ETA / última posición marcada «sin actualización» | |
| M3.1 | Con la ruta abierta, mandar la app a segundo plano 3 min y volver | Se actualiza al volver; sin consultas repetidas | |
| M3.2 | Abrir Avisos y volver al mapa | El mapa reanuda la actualización | |
| C3 | Con oswaldoaguilar12: ocultar la app mientras el camión se acerca a menos de 5 min del punto elegido y volver | El aviso de cercanía aparece al volver | |

Sin credenciales, tokens, `.env`, fotos ni coordenadas personales en este
informe.
