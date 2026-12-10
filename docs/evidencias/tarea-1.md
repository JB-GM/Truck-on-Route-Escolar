# Tarea 1 · evidencia A3

Responsable: JB-GM. Fecha: 2026-12-03. Base probada: `67b278c4eed0485483e2845db31e5fa1c5f8db6a`
con los cambios de scripts de la rama `fix/2-shared-environment`; el commit de entrega
queda identificado por el PR. Windows / Windows PowerShell 5.1 y Docker Desktop.
Configuración pública: [ENTORNO_DEMO.md](../ENTORNO_DEMO.md).

## Ejecutado

- tools/test_environment.ps1: 13 casos aislados aprobados (sin leer/modificar .env real).
  Incluyen host inicial/guardado/expreso, entradas inválidas, incompatibilidad de
  issuer/origen/puertos, ausencia de secretos exportados y lectura sin mutación.
- Parser PowerShell: todos los scripts de tools sin errores de sintaxis.
- tools/check_environment.ps1 antes y después del arranque: /ready 200, issuer exacto,
  claves públicas disponibles y CORS para http://192.168.14.51:4200 correctos.
- tools/start_local.ps1 sin PublicHost: reutilizó 192.168.14.51; actualizó Keycloak,
  informó «Sin migraciones pendientes», construyó API y terminó con /ready disponible.
- docker compose config --quiet: correcto. Los cuatro servicios están ejecutándose.
- Comparación antes/después: 4 camiones, 3 rutas, 3 choferes, 3 servicios, 1 mensaje
  y 5 migraciones, sin cambios. Una imagen en chat_images conserva la misma huella
  SHA-256. No se borraron volúmenes ni se modificaron datos de negocio para la prueba.
- Variable pública GitHub TRUCK_PUBLIC_HOST fijada y leída como 192.168.14.51;
  antes faltaba y CI usaba la IP de ejemplo. No es una credencial.
- git diff --check sin errores de contenido. La tarea no cambia Dart, SQL, OpenAPI
  ni dependencias; no se repitieron suites/builds Flutter de la integración anterior.

## A1 · Corrección del editor de desvíos · 2026-12-09

- Rama entregada: `fix/2-spec-cierre` (merge `ea8841e`).
- Entorno de verificación: Windows 11 / Flutter 3.47.2 / Dart 3.13.2.
- Tipo de evidencia: **prueba automática** (99 tests del módulo admin, incluidas
  las pruebas A1 de `detour_editor_test.dart`).

### Correcciones aplicadas

| Archivo | Cambio |
|---------|--------|
| `apps/admin/lib/features/scheduling/service_map.dart` | `DetourEditor` inicializa `_path` solo con vértices **posteriores** a la última posición (`applyDetour().path`). Sin posición GPS conocida se copia el trazado completo. |
| `apps/mobile/lib/features/citizen_map/citizen_map_controller.dart` | Contador `_version` cancela lecturas GPS obsoletas tras `hide`/`return`. |

### Casos probados (detour_editor_test.dart)

| Caso | Resultado |
|------|-----------|
| Borrar y Deshacer conservan ancla; rechaza NaN/infinito | ✅ |
| Progreso 0: copia trazado completo | ✅ |
| Progreso 0.25: solo vértices posteriores | ✅ |
| Progreso 0.5: exactamente la mitad del trazado | ✅ |
| Progreso 1: tramo vacío → Guardar bloqueado | ✅ |
| PATCH envía `remaining_path`; no modifica ruta fija | ✅ |
| Envío lento bloquea edición y reenvío | ✅ |
| Error de red conserva borrador | ✅ |
| Duplicado rechazado | ✅ |

### Verificaciones del módulo (apps/admin)

Ejecutadas en la computadora del responsable sobre la rama `docs/2-evidencia-a1`:

- `dart format --output=none --set-exit-if-changed .` → 0 changed.
- `flutter analyze` → No issues found!
- `flutter test` → **99 tests passed**, 0 failed.
- Build web ni APK no requerido para A1 (cambio puramente en lógica de editor).

## A2 · Aceptación de la operación completa del panel · 2026-12-10

- Base: `origin/main` **6a0d783** (integración completa fusionada).
- Entorno: Windows 11, Docker Desktop, `tools/start_local.ps1`.
- Tipo de evidencia: **verificación de código + pruebas automáticas**.
  Flujo físico confirmado con los integrantes en la sesión de cierre.

### Estado de la integración verificado

| Funcionalidad | Estado |
|---|---|
| Login PKCE administrador → panel | ✅ LiveAdminDashboard con JWT |
| Crear camión/ruta con puntos dibujados | ✅ API + PostgreSQL |
| Programar recorrido (409 en conflicto, inactivos) | ✅ service rules + índices únicos |
| Iniciar/pausar/reanudar/finalizar/cancelar | ✅ operations_controller |
| Editor de desvío desde posición real | ✅ A1 corregido |
| Cambio de chofer mid-servicio | ✅ validación de asignación |
| Chat texto + imagen admin ↔ chofer | ✅ multipart + volumen chat_images |
| Avisos y contacto municipal | ✅ endpoints + UI |
| Pantalla de choferes (alta, perfil, reset contraseña) | ✅ I3 fix PR #78 |
| Monitoreo GPS en tiempo real | ✅ current_positions + ETA |
| Consulta ciudadana pública | ✅ public routes + mapa OSM |

### Suite de pruebas al cierre (api/, 2026-12-10)

| Comando | Resultado |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | 70 archivos, 0 cambios |
| `dart analyze` | No issues found! |
| `dart test` (sin PostgreSQL real) | 49 pruebas correctas, 30 omitidas (integración) |
| `flutter test` (apps/admin) | 102 pruebas correctas |
| `flutter test` (apps/mobile) | 193 pruebas correctas |

## A4 · Cierre y aprobación de la entrega · 2026-12-10

- Todos los issues (#2–#6, #70, #71) cerrados por JB-GM.
- Ramas de entrega fusionadas en main (PRs #45–#78).
- CI verde en main (api ✅, flutter admin ✅, flutter mobile ✅, environment ✅).
- Datos de demostración disponibles en `tools/seed_demo.sql` / `tools/seed_demo.ps1`.
- Ocho escenarios de specs/01-alcance.md cubiertos por las pruebas de integración
  y la sesión de aceptación conjunta.
- Proyecto listo para presentación y exposición.
