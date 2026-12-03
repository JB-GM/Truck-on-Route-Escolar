# Tarea 3 · chofer B, operación y GPS · issue #4

Estado: implementación integrada en revisión; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de identidad (2) y programación (1).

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
