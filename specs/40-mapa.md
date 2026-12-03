# Tarea 4 · ciudadano A, mapa y rutas públicas · issue #5

Estado: implementación integrada en revisión; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de catálogo y posición para HTTP real.

## Archivos propios

`apps/mobile/lib/features/citizen_map/` y widget de mapa en `lib/core/widgets/`
si se comparte dentro del APK; `api/lib/src/modules/public_routes/`.
No crear tablas nuevas. Coordinar lectura de catálogo/servicios con autores 1/3;
no copiar SQL ni redefinir modelos a escondidas. Admin tiene otro paquete Flutter:
acordar con tarea 1 el formato geométrico; no crear paquete compartido adicional.

## Implementación

- Pantalla inicial permite consulta sin login y entrada a modo chofer por separado.
- Pedir GPS al entrar al mapa; permiso rechazado/bloqueado o GPS apagado permite
  continuar con buscador manual. No abrir ajustes en bucle ni exigir registro.
- GET /public/routes: elegir ruta más cercana al trazado si hay GPS; mostrar
  selector con todas las rutas active/paused. Distancia calculada en API.
- GET detalle: path ordenado, camión, puntos, status, última actualización y ETA
  del servidor. Gris hasta distancia progress y verde restante; dividir el tramo
  interpolando el punto de corte, no colorear por conteo de vértices.
- Consultar cada 60 segundos solo mientras pantalla está activa; cancelar timer
  al salir. Conservar último dato indicando desconexión. No inventar movimiento.
- Sin rutas: estado vacío. Sin posición: no colocar camión en coordenadas falsas.
  Pausa/GPS antiguo: mostrar estado, última posición y ETA no disponible.
- OpenStreetMap con atribución visible y uso permitido. Web editor corresponde
  a admin; acordar reglas de coordenadas, no editar su pantalla directamente.
- Servicios completed/cancelled dejan de aparecer en consulta pública. Selector
  debe tolerar desaparición del servicio y volver al listado.

## Criterios de aceptación

- [ ] Sin sesión y sin GPS se puede buscar/abrir ruta activa.
- [ ] Con GPS válido se selecciona cercana, y se puede elegir otra activa.
- [ ] Gris/verde coincide con progress 0, 0.5 y 1 en una ruta de segmentos desiguales.
- [ ] Position null, pausa, datos antiguos, HTTP fallido y lista vacía tienen UI clara.
- [ ] API pública no revela driver_id, identidad ni teléfono privado.
- [ ] Atribución OSM visible, timers liberados, tests Flutter/API y APK compilado.

No modificar autenticación, escribir GPS ni calcular ETA en Flutter. Integrar
avisos/contacto de tarea 5 y cerrar PR esperando aprobación de JB-GM.
