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

## Pendientes de la tarea 3

- **R1:** regresión de lectura GPS pendiente al ocultar/volver en
  `live_driver_screen.dart`. Por inspección, `onHide` no invalida `_version`;
  falta reproducirlo con prueba. Coordinar el archivo con la tarea 2 (#3).
- **R2:** aceptación con GPS de dispositivo; depende de I1 (#3) y A3 (#2).
- **R3:** incidente coordinado con JB-GM, SandraCrz09 y oswaldoaguilar12.
