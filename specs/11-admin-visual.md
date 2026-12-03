# Panel administrador · diseño visual · issue #2

Solicitud de JB-GM: continuar solo las pantallas del administrador y dejar
programación e integración funcional pendientes. Plataforma: Flutter web, por
acceso desde navegador y menor trabajo de distribución en esta entrega escolar.
No crear app de escritorio ni cambiar API, DB o aplicaciones móviles.

## Alcance y ubicación

`apps/admin/lib/features/dashboard/preview/`: componentes, datos de ejemplo y
pantallas visuales. No editar módulos auth/drivers/chat de otros integrantes.
main.dart añade `DEMO_ADMIN=true` para abrir esta vista. Mantener inicio normal y
`DEMO_CATALOG=true` anteriores. Sin dependencias nuevas ni cambios de contrato.
La aprobación e integración pertenecen exclusivamente a JB-GM.

## Pantallas

- Acceso: botón de continuar con Keycloak pendiente y acceso explícito a la
  demostración visual. No formulario propio de contraseñas, autenticación ni sesión válida.
- Resumen: indicadores operativos de ejemplo, mapa y actividad de la jornada.
  Sin estadísticas históricas, gráficas de negocio ni analítica adicional.
- Rutas: lista, disponibilidad, puntos y vista previa de trazado; ficha/formulario visual.
- Camiones: lista, matrícula, estado y ficha/formulario visual.
- Choferes: perfiles, asignación ilustrativa y ficha/formulario visual; sin crear cuentas.
- Programación: jornada de ejemplo, recorridos y formulario de asignación visual.
- Monitoreo: mapa, tramo gris/verde, detalle de recorrido e incidente ilustrativo.
- Mensajes: lista de conversaciones, texto/adjunto de ejemplo y compositor visual.
- Avisos: lista y formulario para un aviso público, sin enviar notificaciones.
- Configuración: campos del municipio y contactos, sin persistencia ni credenciales.

## Interacción permitida

Navegar, abrir/cerrar fichas y formularios, cambiar selección/filtros de presentación
y escribir borradores locales. Guardar/enviar/activar/login deben informar
"Función pendiente" y no modificar los datos de ejemplo, llamar API, subir archivos,
abrir selectores de archivos, crear cuentas ni producir descargas.
Los catálogos de demostración previos mantienen su comportamiento solo en su modo
separado; no confundirlos con este modo exclusivamente visual.

## Diseño

Material 3 con verde oscuro en menú, fondo claro, tarjetas blancas, tipografía
legible y estados con texto además de color. Menú lateral persistente en escritorio;
menú desplegable en ventana estrecha. Encabezados y acciones consistentes.
Aviso persistente: datos de ejemplo y funciones pendientes. No presentar GPS,
mensajes, conteos o avisos como datos actuales de un municipio real.
Mapas de ejemplo en CDMX con atribución OSM visible; no se añaden seguimientos
ni eventos GPS. Pruebas de widgets sin descargas de teselas.

## Criterios de aceptación

- [ ] Todas las pantallas se alcanzan por navegación y muestran contenido de ejemplo coherente.
- [ ] Vistas legibles a 1440 y 390 px; menú utilizable por teclado, sin desbordamientos.
- [ ] Acciones de negocio no guardan/envían; muestran explicación de pendiente.
- [ ] Acceso visual no valida credenciales ni crea sesiones.
- [ ] Los modos anteriores siguen pasando sus pruebas.
- [ ] Formato, análisis, pruebas de navegación/acciones y build web con DEMO_ADMIN=true.
- [ ] Revisar visualmente en navegador cuando la herramienta esté disponible;
  documentar pantallas/tamaños vistos y cualquier revisión pendiente.

Entregar PR visual parcial, sin cerrar el issue #2 ni afirmar producto completo.

## Verificación de esta entrega · 2026-12-02

- dart format: 28 archivos sin cambios pendientes de formato.
- flutter analyze: No issues found.
- flutter test: 26 pruebas correctas (20 anteriores y 6 nuevas del panel).
- Las nuevas pruebas navegan todas las secciones a 1440 y 390 px sin errores de
  layout; comprueban acciones pendientes sin escritura y acceso sin autenticación.
- flutter build web --dart-define=DEMO_ADMIN=true: correcto.
- Vista local servida por HTTP 200. Sin cambios de paquetes, API, DB o móvil.
- Revisión visual en navegador pendiente: el host de acceso a navegadores no
  estaba disponible y el control nativo de ventana devolvió
  `foreground window did not report a process id`. No se capturaron pantallas.
  Las pruebas de widgets no sustituyen la revisión visual ni prueban teselas reales.

Recomendación de plataforma: conservar web. Flutter soporta aplicaciones con
contenido gráfico e interacción en navegador:
https://docs.flutter.dev/platform-integration/web

## Excepción autorizada · Camiones

La entrega 1c de specs/10-admin.md habilita altas y ediciones exclusivamente
en memoria en Camiones, con confirmación de desactivación y aviso local.
Las otras secciones conservan las acciones pendientes. El resumen y las
asignaciones ilustrativas no se sincronizan con este catálogo.

## Excepción autorizada · Rutas y puntos

La entrega 1d habilita el editor de rutas en memoria desde el dashboard,
con búsqueda, filtros, puntos y confirmación de desactivación. Mantener avisos
de demostración; no afecta recorridos programados ni los ejemplos del resumen.

## Excepción autorizada · Programación

La entrega 1e sustituye la maqueta por programación exclusivamente en memoria,
con catálogos locales y choferes ficticios. No inicia recorridos, no envía avisos
ni modifica el resumen o monitoreo de ejemplo. Sin API ni persistencia.
