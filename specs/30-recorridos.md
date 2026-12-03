# Tarea 3 · chofer B, operación y GPS · issue #4

## Pendientes asignados para el cierre · 2026-12-03

Responsable: **alelylira1-bit**. Tarea 3, issue **#4**.
Base revisada: `origin/main` en `2f0e10f`, con #46/#47 fusionados.
Estado: implementación integrada; cierre y aceptación pendientes. No volver a empezar el módulo.

### Ya implementado

Endpoints de asignación/acciones/GPS/puntos, cálculo de progreso, desvíos y LiveDriverScreen están implementados en main. Migración 030 aplicada y pruebas PostgreSQL existentes. No crear otra pantalla basada en datos de ejemplo ni duplicar los endpoints.

### Archivos de trabajo

apps/mobile/lib/features/driver/live_driver_screen.dart y service_map.dart; api/lib/src/modules/operations/; api/openapi.yaml y JSON generado únicamente para correcciones de contrato coordinadas.

### Trabajo pendiente (en orden)

- [ ] **R0 · P0 · Actualizar el PR #48 contra main.** El PR #48 está CONFLICTING y propone endpoints que main ya documenta. Comparar su aporte con api/openapi.yaml actual: conservar solo mejoras reales de descripción/ejemplos o validación, sin duplicar rutas/esquemas ni renombrar operationId existentes. Actualizar la rama desde main por merge normal, sin force push; no resolver el conflicto aceptando todo el archivo antiguo. Si no queda aporte necesario, explicarlo a JB-GM para que decida cerrar el PR. Si cambia YAML, ejecutar dart run tool/export_openapi.dart y dart test test/openapi_test.dart; entregar ambos archivos coherentes.

- [ ] **R1 · P1 · Cubrir GPS pendiente al ocultar y volver.** Inspección: onHide detiene timer y cambia _visible, pero no invalida _version; _gps espera una lectura y después comprueba esos valores. Añadir prueba con una lectura GPS pendiente, ocultar y volver a la app, y resolver esa lectura anterior: no debe publicarse como lectura nueva. Corregir generación/cancelación si la prueba lo reproduce; mantener descarte en pausa/logout/finalización. No implementar colas offline ni servicio en segundo plano.

- [ ] **R2 · P1 · Aceptar el recorrido con GPS de dispositivo.** Tras I1: sin asignación, iniciar, al menos dos actualizaciones separadas por 60 s, pausar para descarga, reanudar, atendido/omitido con motivo y finalizar. Probar permiso denegado, GPS apagado, pérdida de conexión, app oculta y cancelación administrativa. Comprobar que no se publican posiciones de descarga ni posteriores al cierre; no confundir coordenadas HTTP sintéticas con recorrido físico.

- [ ] **R3 · P1 · Comprobar incidente coordinado.** Con JB-GM, pausar a mitad de ruta, modificar solo pendiente, recargar revision y revisar antes de reanudar. Comparar prefijo gris, IDs de puntos atendidos y progreso; probar cruce/desvío/ruido sin salto a tramos posteriores. Sandra valida el dibujo y Oswaldo la ETA/avisos. No cambiar la ruta fija para modificar un servicio.

### Dependencias y coordinación

R0 puede resolverse ahora. I1/A3 preceden R2. Coordinar el archivo live_driver_screen.dart con Anahi; el editor administrativo A1 pertenece a JB-GM. OpenAPI es compartido: avisar antes de editarlo.

### Entrega y condición de cierre

Crear una rama propia desde main actualizado, por ejemplo `fix/4-cierre-recorridos`. Leer `docs/PLAN_CIERRE_EQUIPO.md` antes de editar. Cada corrección debe incluir reproducción, prueba y evidencia real; si un caso funciona, documentarlo sin fabricar cambios. Entregar informe `docs/evidencias/tarea-3.md` con commit, dispositivo/entorno, pasos, resultado observado y pendientes; no incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar análisis/pruebas de cada módulo modificado; si se modifica API, probar con PostgreSQL cuando corresponda y mantener YAML/JSON coherentes. Build web o APK según el cambio. PR con `Refs #4`; no usar `Closes` mientras queden criterios pendientes. Solo JB-GM acepta la evidencia y cierra el issue/fusiona.

---


Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de identidad (2) y programación (1).

## Archivos propios y coordinación

`apps/mobile/lib/features/driver/`; `api/lib/src/modules/operations/`;
migración `030_current_positions.sql`. Los servicios y sus puntos se crean en
021 de admin: acordar campos antes de editar, no duplicar esquema. Integrar mapa
de tarea 4 y componente chat de tarea 5 mediante interfaces acordadas en el issue.

## Implementación

- GET /driver/assignment: pantalla sin asignación si null; si existe, mostrar
  camión, fecha, trazado, puntos y estado. Nunca mostrar asignaciones ajenas.
- Botones según estado: scheduled iniciar; active pausar/finalizar; paused
  reanudar/finalizar. Pausa con motivo; confirmar finalización en UI.
- Tras inicio/reanudación, obtener GPS y enviar cada 60 segundos. Al pausar,
  finalizar, cancelar o cerrar sesión, detener envío. No guardar posiciones de
  descarga ni subirlas después. Si falta permiso GPS, explicar y no simular envío.
- Mostrar falta de conexión y teléfono municipal; no afirmar que mensajes/acciones
  se enviaron si HTTP falla. Sin cola offline ni sincronización compleja.
- Servidor valida asignación, perfil activo, transición y tiempo/coordenadas.
  Última posición se sobrescribe; sin tabla de historial. Reintentos de acciones
  no duplican avisos. Usar transacciones para acciones y publicación de avisos.
- Calcular avance conservador sobre path ordenado, guardar prefijo recorrido y
  no saltar a tramos posteriores en cruces. Fuera de un corredor de 100 m, mantener
  avance y permitir avisar al admin. Probar cruces y regreso tras descarga.
- PATCH punto con attended/skipped y motivo si omitido. API usa ID del punto del
  servicio, no el ID de catálogo. Atendido no depende de pulsar finalizar.
- Implementar pausa/reanudación administrativa e incidente de contrato común:
  conservar prefijo gris, modificar solo pendiente e incrementar revision.
- Exponer posición/progreso al módulo público sin datos personales; ETA se
  integra desde tarea 5. Contrato del adaptador compartido se coordina en el issue.

## Criterios de aceptación

- [ ] Chofer ve solo lo suyo; otro chofer recibe 403 al escribir/leer servicio ajeno.
- [ ] Transiciones válidas funcionan; posición durante pausa se rechaza con 409.
- [ ] Pausa conserva última posición pública y reanudación no publica el traslado de descarga.
- [ ] GPS viejo/futuro/incorrecto se rechaza; se muestra falta de conexión en UI.
- [ ] Avance no retrocede por ruido ni salta una vuelta por proximidad de tramos.
- [ ] Punto omitido requiere motivo; desvío conserva atendidos y tramo recorrido.
- [ ] Finalizar/cancelar detiene publicación pública y actualización de ubicación.
- [ ] Tests y APK compilado; distinguir GPS simulado de prueba real en dispositivo.

No implementar login, editor de rutas ni cálculo ETA. PR revisable y sin auto-merge.
