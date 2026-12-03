# Tarea 4 · ciudadano A, mapa y rutas públicas · issue #5

## Pendientes asignados para el cierre · 2026-12-03

Responsable: **SandraCrz09**. Tarea 4, issue **#5**.
Base revisada: `origin/main` en `2f0e10f`, con #46/#47 fusionados.
Estado: implementación integrada; cierre y aceptación pendientes. No volver a empezar el módulo.

### Ya implementado

Consulta anónima, API pública, geolocalización opcional/buscador, mapa gris/verde y acceso a avisos/contacto ya están integrados. Se comprobó lectura real en Android; esa evidencia no acredita por sí sola teselas con calles ni seguimiento físico completo. No crear tablas, autenticación ciudadana ni otro cálculo ETA.

### Archivos de trabajo

apps/mobile/lib/features/citizen_map/ y api/lib/src/modules/public_routes/; cambios puntuales de alertas se coordinan con Oswaldo. No editar el mapa/editor del administrador sin acuerdo con JB-GM.

### Trabajo pendiente (en orden)

- [ ] **M1 · P1 · Validar teselas reales de OpenStreetMap.** En teléfono real y con red: comprobar que aparecen calles/teselas y la atribución, no únicamente el fondo, la polilínea y los marcadores. Si no cargan, reproducir y registrar el error de red/proveedor antes de corregir; no se declara un fallo del proveedor solo por una captura. Mostrar estado comprensible ante fallo, mantener atribución/enlace y no añadir proveedor de pago, descarga masiva ni otra biblioteca.

- [ ] **M2 · P1 · Aceptar ubicación, estados y colores.** Sin login: GPS aceptado/rechazado/bloqueado/apagado, búsqueda manual, varias rutas y selección de otra activa. Con Alely, comparar avance 0/0.5/1 en segmentos desiguales, pausa, GPS antiguo, sin posición, sin red y desaparición por finalización/cancelación. No dibujar posición falsa ni exponer identidad/teléfono del chofer.

- [ ] **M3 · P1 · Comprobar ciclo de vida del mapa.** Verificar consultas cada 60 s solo en pantalla visible, suspensión al abrir avisos/contacto o salir/ocultar y reanudación sin timers duplicados. Coordinar C3: una respuesta que termina con la app oculta no debe consumir silenciosamente el aviso de cercanía. Sandra es responsable de los cambios de UI/ciclo de vida en citizen_map_screen.dart; Oswaldo define y prueba la regla de aviso.

### Dependencias y coordinación

M1 puede comenzar con una ruta de prueba activa. M2 físico depende de I1/R2/A3. M3 se acuerda con C3 antes de tocar citizen_map_screen.dart. No modificar autenticación o escritura GPS.

### Entrega y condición de cierre

Crear una rama propia desde main actualizado, por ejemplo `fix/5-aceptacion-mapa`. Leer `docs/PLAN_CIERRE_EQUIPO.md` antes de editar. Cada corrección debe incluir reproducción, prueba y evidencia real; si un caso funciona, documentarlo sin fabricar cambios. Entregar informe `docs/evidencias/tarea-4.md` con commit, dispositivo/entorno, pasos, resultado observado y pendientes; no incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar análisis/pruebas de cada módulo modificado; si se modifica API, probar con PostgreSQL cuando corresponda y mantener YAML/JSON coherentes. Build web o APK según el cambio. PR con `Refs #5`; no usar `Closes` mientras queden criterios pendientes. Solo JB-GM acepta la evidencia y cierra el issue/fusiona.

---


Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de catálogo y posición para HTTP real.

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
