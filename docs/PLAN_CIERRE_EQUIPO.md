# Plan de cierre del equipo · 2026-12-03

Base auditada: `origin/main` **2f0e10f**, integración #47 fusionada. #46 también figura fusionado; conservar su autoría. El único PR funcional/documental pendiente encontrado es **#48**, con conflicto en OpenAPI. Esta auditoría asigna correcciones y aceptación; no vuelve a implementar las cinco tareas.

## Qué ya está hecho

- API Dart modular, JWT Keycloak, catálogos/perfiles, asignaciones/acciones/GPS, consulta pública/ETA, contacto/avisos, chat e imágenes privadas.
- Diez tablas de negocio y schema_migrations; PostgreSQL/Keycloak/pgAdmin/Docker, scripts de arranque y volumen chat_images. No faltan tablas por crear según el alcance vigente.
- Panel LiveAdminDashboard y DriversScreen integrados; LiveDriverScreen y consulta ciudadana conectados; demos separadas.
- Evidencia previa registrada: 220 pruebas API, 142 móvil y 87 admin (449), builds web/APK, lectura ciudadana en teléfono y flujos HTTP reales. En esta auditoría se verificó que los checks de #47 y el CI de main 2f0e10f están verdes; no se volvió a ejecutar toda la suite ni se realizó un recorrido físico nuevo.
- Las pruebas automatizadas y HTTP sintético no sustituyen login/cambio de contraseña, GPS de teléfono, galería ni apps externas. Ver VALIDACION_INTEGRACION.md.

## Reparto confirmado

Responsables identificados por sus PR previos y comprobados contra los colaboradores del repositorio; no se inventan nombres ni aportaciones. Los issues deben mantenerse abiertos hasta aceptación, aunque el código base ya esté integrado.

### Tarea 1 · JB-GM · issue #2

Administrador web e integración final. Instrucciones completas: [specs/10-admin.md](../specs/10-admin.md).

- **A1 · P1: Corregir la preparación del desvío.**
- **A2 · P1: Aceptar la operación completa del panel.**
- **A3 · P1: Fijar el entorno de la demostración.**
- **A4 · P1: Cerrar y aprobar la entrega.**

### Tarea 2 · AnahiTrejoG · issue #3

Chofer A: acceso y perfiles. Instrucciones completas: [specs/20-identidad.md](../specs/20-identidad.md).

- **I1 · P1: Validar el primer acceso real del chofer.**
- **I2 · P1: Aceptar expiración y fallos del proveedor.**
- **I3 · P1: Aceptar perfiles y desactivación de extremo a extremo.**

### Tarea 3 · alelylira1-bit · issue #4

Chofer B: recorrido y GPS. Instrucciones completas: [specs/30-recorridos.md](../specs/30-recorridos.md).

- **R0 · P0: Actualizar el PR #48 contra main.**
- **R1 · P1: Cubrir GPS pendiente al ocultar y volver.**
- **R2 · P1: Aceptar el recorrido con GPS de dispositivo.**
- **R3 · P1: Comprobar incidente coordinado.**

### Tarea 4 · SandraCrz09 · issue #5

Ciudadano A: mapa y rutas públicas. Instrucciones completas: [specs/40-mapa.md](../specs/40-mapa.md).

- **M1 · P1: Validar teselas reales de OpenStreetMap.**
- **M2 · P1: Aceptar ubicación, estados y colores.**
- **M3 · P1: Comprobar ciclo de vida del mapa.**

### Tarea 5 · oswaldoaguilar12 · issue #6

Ciudadano B: ETA, avisos y chat. Instrucciones completas: [specs/50-comunicacion.md](../specs/50-comunicacion.md).

- **C1 · P1: Evitar pérdida de texto durante envío lento.**
- **C2 · P1: Aceptar galería y conversación entre dispositivos.**
- **C3 · P1: Aceptar ETA y aviso único con visibilidad.**
- **C4 · P1: Aceptar contacto y avisos públicos.**

## Hallazgos y tipo de evidencia

- **R0, confirmado en GitHub:** #48 está CONFLICTING; añade operaciones de recorrido que ya existen en el OpenAPI de main y solo cambia YAML. No fusionarlo aceptando ciegamente la versión antigua; exportar JSON y pasar openapi_test.
- **A1, inspección de código:** [service_map.dart](../apps/admin/lib/features/scheduling/service_map.dart#L136), DetourEditor copia la ruta completa y antepone posición; el borrador puede incluir tramos que ya se recorrieron. Las coordenadas manuales tampoco comprueban isFinite. Reproducir y cubrir con prueba antes de corregir.
- **R1, riesgo por inspección:** [live_driver_screen.dart](../apps/mobile/lib/features/driver/live_driver_screen.dart#L64), onHide no cambia _version; una lectura pendiente podría terminar tras ocultar/volver. Falta la regresión específica, no se declara una publicación física reproducida.
- **C1, pérdida de borrador por secuencia de código:** [connected_chat.dart](../apps/mobile/lib/features/chat/connected_chat.dart#L114), el editor sigue habilitado al enviar y se limpia después del éxito. Cubrir escritura durante una respuesta lenta en ambos clientes antes de darlo por corregido.
- **C3/M3, riesgo por inspección:** [citizen_map_screen.dart](../apps/mobile/lib/features/citizen_map/citizen_map_screen.dart#L82), _checkAlert no consulta visibilidad de la app antes de consumir shouldAlert. Probar respuesta en vuelo oculta y regreso.
- **I1, M1/M2, R2, C2/C4:** falta evidencia física completa. No describirlo como endpoint inexistente o módulo sin implementar; diagnosticar primero y cambiar código solo donde falle.

## Orden para trabajar sin bloquearse

1. **Ahora:** todos actualizan main y leen README, TEAM_HANDOFF, este plan y el bloque superior de su spec. JB-GM fija A3 (host/commit común); Alely resuelve R0 y no mezcla #48 sin revisión.
2. **En paralelo:** JB-GM A1/A3; Anahi I1/I2; Alely prepara la regresión R1 sin pisar acceso; Sandra M1; Oswaldo C1. No esperar a rehacer API/DB que ya existen.
3. **Archivo móvil compartido:** Anahi entrega acceso/perfil de live_driver_screen.dart primero si requiere cambios. Tras integrar esa rama, Alely actualiza main y modifica GPS/recorrido. Ambas pueden trabajar paralelamente en archivos de prueba distintos, pero no compartir rama.
4. **Mapa/avisos compartido:** Sandra y Oswaldo acuerdan M3/C3 en #5/#6. Sandra es dueña del ciclo de vida en citizen_map_screen.dart; Oswaldo mantiene la regla/tracker y las dos copias de chat. Integrar un cambio antes de abrir otro sobre el mismo bloque.
5. **Después de I1:** ejecutar en conjunto A2/R2/R3/M2/C2/C3/C4 en la misma red/servidor con cuentas y datos de prueba acordados.
6. **Cierre:** los cinco entregan evidencia; JB-GM revisa PR, checks y los ocho escenarios de spec 01. Solo entonces cierra issues y aprueba la entrega.

## Reglas de sincronización

- Una cuenta/autor real, una rama y PR por corrección. Crear ramas desde main actualizado; no hacer force push, trabajar en main, compartir ramas o atribuir cambios a otro integrante.
- Los responsables de cada issue coordinan cambios antes de tocar archivos compartidos. main.dart, core HTTP, pubspec/locks, compose, scripts de arranque y contrato requieren aviso y acuerdo con JB-GM.
- Un solo contrato implementado: api/openapi.yaml y su JSON exportado. No crear otro backend, DTO incompatible, tabla services/positions/chat ni otro mecanismo de migración. No editar migraciones aplicadas.
- Mantener Flutter 3.47.2 / Dart 3.13.2 y lockfiles; no resolver instalaciones con upgrades o bibliotecas distintas. Sin Firebase, push, multitenencia, colas offline ni navegación adicional.
- IP/hostname y commit de prueba comunes. APK, web y API deben concordar en API_BASE_URL/KEYCLOAK_ISSUER/WEB_ORIGIN. Para la demostración conjunta no mezclar contenedores de equipos diferentes.
- La actualización del issue y el informe deben identificar el SHA probado. Si main cambia un archivo compartido, actualizar la rama, resolver diferencias y repetir solo los checks afectados antes de revisión.
- El dueño del chat cambia ambas copias de ConnectedChat juntas; no aplicar un parche solo en móvil y dejar la web con otra conducta.
- Usar Refs #N en entregas parciales; Closes #N solo cuando todo el issue esté realmente aceptado. Un PR de pruebas/evidencia es válido si confirma que el código ya funciona; no generar cambios artificiales.

## Qué entregar en cada PR

Informe en `docs/evidencias/tarea-N.md` (crear cuando se haya ejecutado, no rellenar resultados de antemano):

1. SHA probado, fecha, sistema/dispositivo y configuración pública de red.
2. IDs A/I/R/M/C atendidos, pasos reproducibles y resultado esperado/observado.
3. Comandos y resultados de tests/análisis/build; distinguir HTTP simulado, GPS sintético y prueba física.
4. Fallos pendientes, dependencia con otro issue y enlace a PR/evidencia conjunta.
5. Sin credenciales, tokens, .env, fotos privadas o coordenadas personales. No grabar pantallas de contraseña ni subir imágenes privadas para demostrar el chat.

## Checks del módulo

API (desde api):

```powershell
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
# Solo si se modifica OpenAPI:
dart run tool/export_openapi.dart
dart test test/openapi_test.dart
```

Las pruebas SQL necesitan TEST_DB_HOST/PORT/NAME/USER/PASSWORD y esquemas aislados; no probar borrando las tablas de negocio del equipo. Ejecutar también la suite general después de exportar cambios de contrato.

Flutter (desde cada app modificada):

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Compilar web/APK con las mismas opciones públicas del README cuando se cambie la aplicación; no guardar binarios en Git. Los cambios solo de documentación no necesitan rehacer pruebas de comportamiento, pero sí comprobar enlaces, responsables y consistencia de los issues.
