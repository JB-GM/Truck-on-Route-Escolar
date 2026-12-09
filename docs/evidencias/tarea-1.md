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

### Pendiente de A2

La operación completa del panel con API real (crear camión/ruta, 409, cancelación,
pausa/desvío con Alely, cambio de chofer con Anahi) **no se ha ejecutado** todavía.
Requiere el host compartido de A3 y coordinación con I1, R2.

## Pendiente de aceptación conjunta

No se afirma arranque desde una segunda clonación ni acceso desde otro equipo o
teléfono en esta prueba. Ejecutar los comandos de ENTORNO_DEMO desde un integrante
y registrar el resultado. Tampoco se recompiló APK/web ni se verificó login físico;
corresponde a los siguientes pasos de aceptación. A3 queda con esta evidencia parcial;
el issue #2 permanece abierto. A1 (editor de desvíos) todavía no se modifica.
