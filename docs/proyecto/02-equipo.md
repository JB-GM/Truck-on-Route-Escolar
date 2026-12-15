# Equipo y Responsabilidades

## Integrantes

| GitHub | Tarea | Issue | Módulo |
|--------|-------|-------|--------|
| **JB-GM** | Coordinador + Admin web | #2 | Panel administrador, integración final, CI/CD, arquitectura |
| **AnahiTrejoG** | Chofer A | #3 | Acceso y perfiles del chofer (spec 20 · Identidad) |
| **alelylira1-bit** | Chofer B | #4 | Recorrido y GPS (spec 30 · Recorridos) |
| **SandraCrz09** | Ciudadano A | #5 | Mapa y rutas públicas (spec 40 · Mapa) |
| **oswaldoaguilar12** | Ciudadano B | #6 | ETA, avisos y chat (spec 50 · Comunicación) |

## Reglas de colaboración

- Solo **JB-GM** aprueba y fusiona PRs.
- Nunca trabajar directamente en `main` — siempre rama + PR.
- Cada cambio de comportamiento actualiza su especificación en `specs/`.
- No modificar archivos de otros módulos sin acordarlo en el issue.
- No editar migraciones ya aplicadas; agregar una nueva numerada.
- Ejecutar `dart format`, `dart analyze` y `dart test` antes de cada PR.

## Revisiones técnicas

Círculo de revisión: 2 revisa a 1, 3 a 2, 4 a 3, 5 a 4 y 1 a 5.
La aprobación final siempre corresponde a JB-GM.

## Especificaciones por módulo

| Archivo | Módulo |
|---------|--------|
| `specs/01-alcance.md` | Alcance del proyecto |
| `specs/02-contrato.md` | Contrato API |
| `specs/03-datos.md` | Modelo de datos |
| `specs/10-admin.md` | Panel administrador |
| `specs/20-identidad.md` | Identidad y acceso |
| `specs/30-recorridos.md` | Recorridos y GPS |
| `specs/40-mapa.md` | Mapa ciudadano |
| `specs/50-comunicacion.md` | ETA, avisos y chat |
