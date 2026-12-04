# Evidencia · Tarea 4 · ciudadano A, mapa y rutas públicas · issue #5

Responsable: SandraCrz09. Aprobación y fusión: solo JB-GM.
Este informe registra únicamente lo ejecutado; los pendientes siguen abiertos.

## Entorno · 2026-12-03

- Rama: `fix/5-aceptacion-mapa`. Base: `origin/main` **b43e4bf**.
- Equipo: computadora Windows 11 de la integrante. Flutter 3.47.2 /
  Dart 3.13.2 (versiones fijadas por el repositorio).
- Sin cambios de código de la app, dependencias, lockfiles, contrato, OpenAPI,
  `main.dart` ni `citizen_map_screen.dart`. Solo se agregan pruebas y este
  informe.
- Tipo de evidencia: pruebas de widget con **HTTP simulado** y ciclo de vida
  simulado con `handleAppLifecycleStateChanged`, más una petición real a una
  tesela desde la red del equipo. **No hubo prueba en teléfono** en esta
  entrega.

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

Pendiente en teléfono real con red: abrir una ruta activa, comprobar calles
y atribución (no solo fondo, polilínea y marcadores) y tocar la atribución.
Observación de código, sin corregir todavía porque primero hay que
reproducirlo: si las teselas fallan, `TileLayer` no muestra ningún mensaje;
solo queda el fondo. Se corregirá solo si la prueba física lo confirma.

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

## Comandos y resultados (apps/mobile, en esta rama)

| Comando | Resultado observado |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 52 archivos, 0 cambios |
| `flutter analyze` | No issues found! |
| `flutter test test/citizen_map/citizen_map_screen_test.dart` | `+28: All tests passed!` (23 previas + 5 nuevas) |
| `flutter test` | `+151: All tests passed!` |

## Pendiente

- M1 en teléfono real: teselas, atribución y enlace; si fallan, registrar el
  error antes de corregir.
- M2 en teléfono con ruta activa y GPS de dispositivo, junto con
  alelylira1-bit (R2) y el entorno común de JB-GM (A3).
- M3 y C3 en teléfono: ocultar/volver con una respuesta en vuelo, con
  oswaldoaguilar12.

Sin credenciales, tokens, `.env`, fotos ni coordenadas personales en este
informe.
