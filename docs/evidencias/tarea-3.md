# Evidencia · Tarea 3 · chofer B, recorrido y GPS · issue #4

Responsable: alelylira1-bit. Aprobación y fusión: solo JB-GM.
Este informe registra únicamente lo ejecutado; los pendientes siguen abiertos.

## R0 · Actualizar el PR #48 contra main · 2026-12-03

- Rama: `feat/4-openapi-recorridos` (PR #48). Base: `origin/main` **67b278c**.
- Entorno: Windows 11, Dart 3.13.2 (Flutter 3.47.2), sin cambios de dependencias.
- Tipo de evidencia: análisis estático y pruebas automatizadas de la API.
  No hubo prueba en dispositivo ni con GPS real (no aplica a este cambio).

### Pasos

1. `git fetch origin` y `git merge origin/main` (merge normal, sin force push).
   Conflicto en `api/openapi.yaml`.
2. Conflicto resuelto con la versión de main (`b38c6d5`). Main ya documenta las
   siete operaciones de recorrido (`assignment`, `start_service`, `pause_service`,
   `resume_service`, `complete_service`, `position`, `point`) y sus esquemas
   `PauseInput`, `PositionInput`, `PointPatch` y `Position`. Se descartaron las
   rutas, esquemas y `operationId` duplicados que proponía #48.
3. Se conservaron solo tres correcciones de descripción/validación, comprobadas
   contra `operations_controller.dart` y `service_rules.dart` de main:
   - `PUT /services/{id}/position`: descripción de progress calculado por el
     servidor, límite de 2 minutos en el futuro (400) y 409 en pausa, otro
     estado o posición anterior/igual a la última.
   - `PATCH /services/{id}/points/{point_id}`: el código acepta `active` y
     `paused`; el resumen decía solo "activo".
   - `PointPatch.reason`: `nullable`, porque el servidor acepta null en
     `attended` y lo exige en `skipped`.
4. `dart run tool/export_openapi.dart` para mantener YAML y JSON coherentes.

### Comandos y resultados (desde `api/`)

| Comando | Resultado observado |
|---|---|
| `dart pub get --enforce-lockfile` | Correcto, sin cambios de lockfile |
| `dart run tool/export_openapi.dart` | "Contrato exportado a openapi.json." |
| `dart format --output=none --set-exit-if-changed .` | 69 archivos, 0 cambios |
| `dart analyze` | No issues found |
| `dart test test/openapi_test.dart` | 1 prueba correcta |
| `dart test` | 190 correctas, 30 omitidas |

Las 30 omitidas son integraciones PostgreSQL que requieren `TEST_DB_HOST`; no se
ejecutaron porque el cambio es solo de contrato documentado y no modifica código.

Archivos modificados: `api/openapi.yaml`, `api/openapi.json`, este informe.

## R1 · GPS pendiente al ocultar y volver · 2026-12-08

- Rama: `test/4-r1-gps-ocultar`. Base: `origin/main` **ea8841e**.
- Entorno: Windows 11, Flutter 3.47.2 / Dart 3.13.2, lockfiles sin cambios.
- Tipo de evidencia: prueba de widget con **GPS y HTTP simulados**
  (`locate` y `MockClient`). No es una prueba en dispositivo; la aceptación
  física sigue en R2.

### Estado encontrado

La corrección ya estaba en main: `onHide` de `live_driver_screen.dart` incrementa
`_version` desde el commit `96e71e2` (JB-GM, 2026-12-07), sin prueba de
regresión. No se modificó `live_driver_screen.dart`; R1 se resuelve con la prueba
y esta evidencia, sin cambios artificiales.

### Prueba agregada

`apps/mobile/test/integration/live_driver_gps_lifecycle_test.dart` (archivo nuevo):

1. Control: sin ocultar la app, la lectura GPS pendiente se publica al llegar.
2. R1: iniciar recorrido con una lectura pendiente, ocultar y volver
   (inactive → hidden → inactive → resumed), resolver la lectura anterior:
   **no se publica**. En el siguiente ciclo de 60 s se toma una lectura nueva
   y solo esa se publica.

### Reproducción

| Código | Resultado observado |
|---|---|
| main `ea8841e` (con `_version++` en `onHide`) | 2 pruebas correctas |
| Sin la línea `_version++` (cambio temporal, 1 deletion) | Control correcta; R1 **falla**: se publicó la lectura anterior (`latitude 19.0001`) tras volver |
| Archivo restaurado con `git checkout` | Sin cambios en `live_driver_screen.dart` |

### Checks del módulo (desde `apps/mobile`)

| Comando | Resultado observado |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 0 cambios (tras formatear el archivo nuevo) |
| `flutter analyze` | No issues found (tras quitar un import innecesario) |
| `flutter test` | 158 correctas |

Archivos modificados: el archivo de prueba nuevo y este informe. No cambia código
de producción, contrato, dependencias ni archivos compartidos.

## Pendientes de la tarea 3

- **R2:** aceptación con GPS de dispositivo (dos actualizaciones a 60 s, pausa
  para descarga, reanudar, puntos, finalizar, permiso denegado, GPS apagado,
  pérdida de red, app oculta y cancelación administrativa). Requiere la sesión
  conjunta con servidor y red comunes.
- **R3:** incidente coordinado con JB-GM, SandraCrz09 y oswaldoaguilar12.
