# Tarea 1 · administración web y catálogo · issue #2

## Pendientes asignados para el cierre · 2026-12-03

Responsable: **JB-GM**. Tarea 1, issue **#2**.
Base revisada: `origin/main` en `2f0e10f`, con #46/#47 fusionados.
Estado: implementación integrada; cierre y aceptación pendientes. No volver a empezar el módulo.

### Ya implementado

LiveAdminDashboard ya conecta catálogos, DriversScreen de Anahi, editor de rutas/puntos, programación, monitoreo, avisos, contacto y chat. API y migraciones 020/021 están en main. No rehacer el dashboard ni crear tablas nuevamente.

### Archivos de trabajo

apps/admin/lib/features/dashboard/live/, features/catalog/, features/scheduling/; tools/; compose.yaml solo si un fallo real lo exige.

### Criterios A3 · entorno compartido

- Arranque, configuración, web y APK reutilizan el host explícito o el issuer de `.env`; localhost solo si todavía no hay configuración.
- Panel y APK rechazan una dirección incompatible con el servidor configurado. APK rechaza loopback. API 8090, Keycloak 8091 y web 4200: valores incompatibles fallan antes de modificar Keycloak.
- Verificación de solo lectura: `/ready`, issuer OIDC, claves públicas y CORS. Mostrar SHA local y URLs públicas, nunca secretos.
- Registrar host/base común y evidencia; repetir el arranque conserva cuentas, base e imágenes. Distinguir comprobación local de otra clonación y acceso físico desde otros equipos.

### Trabajo pendiente (en orden)

- [ ] **A1 · P1 · Corregir la preparación del desvío.** En service_map.dart, DetourEditor inicializa _path con toda la ruta y después antepone la posición. Revisar y precargar únicamente el tramo pendiente, manteniendo una referencia clara a la última ubicación; Borrar trazado no debe inducir a reutilizar el tramo ya recorrido. Rechazar NaN/infinito en las coordenadas manuales. Añadir prueba con progreso intermedio y guardar un desvío válido sin alterar ruta fija ni puntos atendidos. Coordinar con R3.

- [ ] **A2 · P1 · Aceptar la operación completa del panel.** Con API real: crear/editar camión y ruta con dos puntos; programar hoy/otra fecha; comprobar conflictos 409, recursos inactivos, cancelación y consulta tras reiniciar. Probar pausa/desvío/reanudación con Alely y cambios de chofer con Anahi. No repetir como desarrollo lo que ya cubren las pruebas de catálogo.

- [ ] **A3 · P1 · Fijar el entorno de la demostración.** Publicar una única IP/hostname de prueba y commit base. Usar la misma dirección para API_BASE_URL, KEYCLOAK_ISSUER y WEB_ORIGIN. Confirmar arranque desde otra clonación con tools/start_local.ps1 y repetición idempotente; PostgreSQL y chat_images deben conservar datos. Cada persona puede desarrollar con Docker propio; la demostración conjunta usa un mismo servidor. Nunca compartir .env.

- [ ] **A4 · P1 · Cerrar y aprobar la entrega.** Configurar datos municipales válidos; coordinar los ocho escenarios de specs/01-alcance.md; compilar APK/web con la IP acordada y registrar commit/configuración. Revisar los cinco informes, CI y PR antes de cerrar issues. Solo JB-GM aprueba/fusiona o decide el destino del PR #48; no asignar porcentajes ni commits ficticios.

### Criterios A1 · borrador de desvío

- Con posición, iniciar en la última coordenada y conservar solo los vértices posteriores al avance por distancia, usando la proyección local del servidor. Sin posición se copia todo el trazado.
- Borrar y Deshacer conservan la última posición como ancla visible. No enviar menos de dos vértices ni duplicados consecutivos. Rechazar NaN, infinito y valores fuera de rango.
- Durante guardado se bloquea toda edición y el reenvío. Los errores conservan el borrador. PATCH envía solo remaining_path; no modifica el objeto recibido, ruta fija ni puntos atendidos.
- Pruebas: segmentos desiguales, progreso 0/intermedio/1, sin posición, cancelar, borrar/deshacer, entrada inválida y petición lenta/error/reintento. La aceptación física coordinada R3 queda pendiente.

### Dependencias y coordinación

Puede empezar A1/A3 ahora. A2 necesita I1 y R2 para el flujo móvil; A4 requiere la evidencia de las cinco tareas. JB-GM mantiene el editor web; Alely mantiene la operación del chofer.

### Entrega y condición de cierre

Crear una rama propia desde main actualizado, por ejemplo `fix/2-cierre-admin`. Leer `docs/PLAN_CIERRE_EQUIPO.md` antes de editar. Cada corrección debe incluir reproducción, prueba y evidencia real; si un caso funciona, documentarlo sin fabricar cambios. Entregar informe `docs/evidencias/tarea-1.md` con commit, dispositivo/entorno, pasos, resultado observado y pendientes; no incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar análisis/pruebas de cada módulo modificado; si se modifica API, probar con PostgreSQL cuando corresponda y mantener YAML/JSON coherentes. Build web o APK según el cambio. PR con `Refs #2`; no usar `Closes` mientras queden criterios pendientes. Solo JB-GM acepta la evidencia y cierra el issue/fusiona.

---


Responsable: JB-GM. Leer docs/INICIO_AGENTES.md y contrato común. Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md.

## Archivos propios

`apps/admin/lib/features/catalog/`, `features/scheduling/`, `features/contact/`;
`api/lib/src/modules/catalog/`; migraciones `020_*.sql` (camiones/rutas/puntos),
`021_*.sql` (servicios y copia de trazado/puntos). Pruebas en carpetas homólogas.
Coordinar 021 con chofer B antes de crear el esquema; chofer B no crea otra tabla services.
Auth y chat se integran desde tareas 2/5. Coordinar main.dart/router con sus autores.

## Comportamiento que debe implementar

- Tras login administrador, mostrar navegación sencilla: camiones, choferes,
  rutas, programación y mensajes. No dashboard estadístico.
- Camiones: lista/alta/edición/desactivación, matrícula única y validaciones.
- Choferes: integrar formulario/servicio de tarea 2; sin duplicar llamadas a Keycloak.
- Editor de rutas: clics agregan vértices ordenados; permitir deshacer vértice,
  nombrar/guardar y añadir puntos ordenados. No autocompletar vías ni optimización.
- Programación: seleccionar fecha, ruta, chofer y camión activos. Mostrar 409 con
  mensaje claro si hay conflicto. Listar servicios del día y estado/última posición.
- Activar para el día significa crear scheduled; el chofer inicia la ejecución.
- Incidente: pausa administrativa, cambio de tramo pendiente según contrato,
  aviso y reanudación coordinada; no editar trazado fijo para modificar servicios existentes.
- Configurar contacto municipal consumiendo GET/PATCH contact de tarea 5;
  no duplicar su repositorio ni tabla. Mensajería se integra con su componente.

## Historial de entregas anteriores

Los siguientes apartados conservan el alcance y la evidencia de cada etapa previa.
Sus pendientes describen esos snapshots, no el estado actual. La integración
real de todas las pantallas, API y DB se registra en docs/TEAM_HANDOFF.md y
docs/VALIDACION_INTEGRACION.md. Mantener los criterios de aceptación de esta spec.

### Orden inicial de entrega

**Prioridad actual de JB-GM:** [panel visual completo](11-admin-visual.md), dejando
funciones de programación e integración pendientes. Esta solicitud amplía las
vistas del administrador y no asigna implementación de auth/chat a este módulo.

### Entrega 1a · catálogo de camiones en demostración · rama feat/2-admin-trucks

Mientras identidad no esté integrada, implementar únicamente UI web con datos
ficticios en memoria, identificados de forma visible. Acceso opt-in mediante
`--dart-define=DEMO_CATALOG=true`; el inicio predeterminado sigue siendo la base.
No endpoints, SQL, almacenamiento local, credenciales ni cambios de dependencias.
Propiedad: `apps/admin/lib/features/catalog/trucks/`. Coordinar main.dart en issue #2.

- [ ] Listar camiones ficticios mostrando nombre, matrícula y activo/inactivo.
- [ ] Registrar nombre (1–60) y matrícula (1–20); recortar espacios y convertir
  matrícula a mayúsculas al introducirla, conservando el contrato Truck existente.
- [ ] Rechazar matrícula repetida sin distinguir mayúsculas en la demostración.
- [ ] Editar sin duplicar registro; conservar id, permitir activar/desactivar.
- [ ] Cancelar no modifica datos. Estado vacío permite registrar el primer camión.
- [ ] Avisar que los datos son ficticios y se pierden al recargar.
- [ ] Pantalla y formulario utilizables en anchos pequeños, con errores accesibles.
- [ ] Pruebas de alta/edición/duplicado/cancelación, análisis y build web.

Implementación 1a: pantalla y datos de demostración preparados; verificación local
correcta de análisis, 9 pruebas admin (incluida base) y build web con bandera demo.
No revisada visualmente: CLI orca no disponible. La lista anterior conserva los
criterios para la revisión del coordinador y no marca completa la tarea de catálogo real.

Esta entrega es parcial y no cierra el issue #2. La autenticación, integración HTTP,
persistencia y restricciones en servidor se entregan después de la tarea #3.

### Entrega 1b · editor de rutas en demostración · rama feat/2-admin-routes

Extender DEMO_CATALOG=true con secciones Camiones/Rutas; conservar cambios en
memoria al cambiar de sección. Inicio normal sin demo no cambia. Mantener las
rutas sin conexión a API/DB hasta fusionar identidad. No afecta contratos públicos.

- [ ] Crear/editar/desactivar rutas con nombre de 1–100 caracteres.
- [ ] Dibujar trazado con clics ordenados en OSM, mínimo 2 vértices distintos,
  máximo 2000; deshacer último vértice. También entrada de coordenadas para teclado.
- [ ] Añadir puntos de recolección nombrados sobre vértices existentes; ordenarlos
  por recorrido automáticamente. Mínimo un punto para guardar en esta demostración.
- [ ] Editar/quitar puntos, conservar sus IDs al editar y eliminar los asociados
  al último vértice si se deshace. Advertir esta consecuencia junto al botón.
- [ ] Cancelar editor no modifica ruta guardada. Validar latitud/longitud y nombres.
- [ ] Datos ficticios en memoria; atribución y enlace de copyright OSM visibles.
- [ ] Mapa no implica optimización ni ajuste automático a calles: dibujar cada giro.
- [ ] Indicar fallo de teselas sin borrar borrador; coordenadas siguen funcionando.
- [ ] Usar flutter_map acordado con versión compatible de latlong2 resuelta por pub;
  registrar lockfile y versiones para el equipo. Sin servicios de geocodificación.
- [ ] Pruebas sin descargas OSM, análisis y build web. No afirmar revisión visual
  si no se abrió en un navegador.

Archivos: features/catalog/routes/, features/catalog/catalog_demo_shell.dart y
pruebas. main.dart y pubspec.yaml/lock se coordinan en issues #2/#3 antes de editar.
La vista inicial del mapa usa una ubicación de ejemplo, no el municipio real;
su centro se configurará al conocer el municipio. El editor acepta desplazamiento
y coordenadas manuales. La programación de recorridos se entrega en otro PR.

Verificación de 1b (2026-12-02): formato y flutter analyze correctos; 20 pruebas
admin correctas (11 nuevas), incluyendo clics reales sobre mapa sin teselas,
coordenadas, puntos, orden, edición/cancelación, deshacer, ancho 360 y navegación.
Build web con DEMO_CATALOG=true correcto. Revisión visual y carga real de teselas
en navegador pendientes; CLI orca no disponible en el entorno de trabajo.

PR de catálogo → PR de programación → PR de web integrada. Crear criterios y
ejemplos contra specs/02-contrato.md. Pueden avanzarse pantallas con datos ficticios
mientras auth se fusiona; no montar endpoints privados públicamente.

## Criterios de aceptación

- [ ] Admin crea camión y ruta con puntos, los vuelve a consultar tras reiniciar API.
- [ ] Se programa un servicio por día; recursos repetidos/inactivos producen 409.
- [ ] Solo administrador escribe catálogo; ciudadano 401 y chofer 403.
- [ ] Dibujar/editar guarda coordenadas [longitud, latitud] y puntos válidos.
- [ ] Cambiar ruta fija no altera servicio ya programado; el desvío conserva avance recorrido.
- [ ] Se puede consultar estado y ubicación del servicio e integrar chat y perfiles.
- [ ] dart analyze/test y flutter analyze/test; build web correcto.

No tocar features móviles, middleware JWT ni ETA. Cambios compartidos solo
coordinados en el issue. PR termina esperando aprobación explícita de JB-GM.

## Entrega 1c · Camiones dentro del dashboard

Autorización actual: completar únicamente Camiones con interacción local. Esta
sección sustituye su ficha visual por el catálogo de demostración reutilizando
sus modelos y validaciones. No modifica contrato HTTP ni añade dependencias.

- Nombre obligatorio de 1–60 y matrícula de 1–20; recortar espacios, guardar
  matrícula en mayúsculas y rechazar duplicados sin distinguir mayúsculas.
- Alta/edición en memoria; conservar ID al editar y datos al cambiar de sección.
- Buscar por nombre/matrícula y filtrar todos/activos/inactivos; distinguir
  catálogo vacío de búsqueda sin coincidencias.
- Desactivar un camión activo requiere confirmación; cancelarla no cambia datos.
- Formularios y confirmaciones indican demostración sin conexión a API.
- Probar alta, validación, duplicado, cancelación, desactivación y navegación;
  ejecutar formato, análisis, pruebas y build web. Revisión visual separada.

El resto del dashboard sigue siendo visual. Resumen, programación y monitoreo
muestran ejemplos independientes; no representan las altas de este catálogo.

Verificación de 1c (2026-12-03): formato sin diferencias, flutter analyze sin
problemas, 28 pruebas admin aprobadas y build web DEMO_ADMIN=true correcto.
Incluye regresiones de navegación a 1440/390 px y formulario de 360 px.
Revisión visual en navegador, conexión a API y persistencia pendientes.

## Entrega 1d · Rutas y puntos dentro del dashboard

Continuación autorizada: integrar el editor existente en Rutas del dashboard.
Basada en la entrega 1c; sin cambios de contrato, API, paquetes ni móvil.

- Crear/editar rutas con nombre válido, trazado de 2–2000 vértices y al menos
  un punto nombrado; reutilizar validaciones y editor de la entrega 1b.
- Buscar por nombre y filtrar todas/disponibles/desactivadas.
- Listar puntos por orden del recorrido y conservar IDs al editar.
- Confirmar la desactivación; cancelar no modifica el catálogo.
- Conservar rutas al navegar entre secciones; cancelar editor no guarda borrador.
- Advertir guardado solo en memoria, pérdida al recargar y ausencia de cambios
  en recorridos programados. Resumen/programación siguen siendo ejemplos aparte.
- Pruebas de integración con entrada manual y sin teselas; mantener las pruebas
  de mapa, validación, puntos y pantallas estrechas. Formato, análisis y build web.

No marca completo el issue #2 ni implica persistencia, autenticación o API real.

Verificación de 1d (2026-12-03): formato correcto, flutter analyze sin problemas,
30 pruebas admin aprobadas y build web DEMO_ADMIN=true correcto. Nuevas pruebas
cubren creación y validación desde dashboard a 1440/390 px, puntos, filtros,
conservación al navegar y cancelación; la edición conserva IDs y confirma
la desactivación. Sin descargas de teselas en las pruebas. Revisión visual en
navegador, teselas reales y conexión API/persistencia pendientes.

## Entrega 1e · Programación en memoria

Continuación autorizada tras Camiones/Rutas. Solo DEMO_ADMIN, sin contrato nuevo,
API, SQL, paquetes ni modificación de identidad. Usa los catálogos locales del
shell y opciones ficticias de chofer (solo id/nombre/activo para la demostración,
no otro DTO de identidad ni cuentas Keycloak).

- Crear recorrido con fecha estricta YYYY-MM-DD del municipio, ruta/camión/chofer
  activos. Sin hora inventada; estado inicial scheduled, no iniciar desde admin.
- Mostrar faltantes y deshabilitar alta si no hay recursos activos; elegir rutas
  y camiones creados en sus catálogos, sin listas desconectadas.
- Impedir recursos repetidos en servicios no cancelados del mismo día, incluidos
  completed; active/paused impiden reutilización en otros días (spec 02).
- Copia inmutable local de trazado y puntos al crear; editar catálogo no la altera.
  Es una vista de demostración, no un DTO Service ni IDs de puntos de servicio.
- Editar fecha/camión/chofer solo en scheduled, conservando ruta/copia e ID;
  revalidar disponibilidad/conflictos al guardar, sin contar el propio registro.
- Cancelar scheduled con confirmación; mantenerlo visible como cancelado y liberar
  reservas. Cancelar formulario o confirmación no altera registros.
- Filtrar por fecha, conservar asignaciones al navegar y mostrar estado, recursos,
  puntos copiados y ubicación pendiente; ninguna posición ficticia en estos datos.
- Avisos permanentes: datos ficticios, choferes de ejemplo, cambios solo en memoria
  que se pierden al recargar. Resumen/monitoreo continúan como ejemplos aparte.
- Pruebas de fechas, conflictos, inactivos, copias, cancelación/edición y UI en
  ancho pequeño; formato, análisis y build web antes de PR. Visual separado.

Validaciones locales orientan al administrador; la integración deberá validar
los mismos conflictos en servidor/transacción y mostrar HTTP 409. No afirmar
que existen endpoints de servicios o persistencia por esta entrega.

Verificación de 1e (2026-12-03): formato correcto, flutter analyze sin problemas,
41 pruebas admin aprobadas y build web DEMO_ADMIN=true correcto. Incluye fechas
imposibles/bisiestos, conflictos separados por recurso, active/paused entre días,
completed no reutilizable ese día, inactivos, copia inmutable, edición/cancelación,
recorrido creado desde los catálogos y jornada conservada al navegar a 1440/390 px.
Pruebas sin teselas. Revisión visual en navegador, API/Keycloak/PostgreSQL reales,
restricciones transaccionales y estado real del chofer pendientes de integración.

## Entrega 2a · Base de datos de administración

Tras fusionarse JWT/CORS (#35), el siguiente bloqueo son las tablas pendientes
020/021. Crear las migraciones acordadas en spec 03, sin modificar scripts ya
aplicados ni implementar endpoints privados como parte de esta entrega.

- 020: trucks/routes/collection_points, campos del contrato y UUID, nombres y
  matrículas válidos, matrícula única sin distinguir mayúsculas/espacios extremos,
  path ordenado válido de 2–2000 pares [longitud,latitud], coordenadas y secuencias.
- 021: services y service_points; FK a catálogo y drivers (010), estados exactos,
  path independiente, revision >=1, puntos propios con motivo obligatorio skipped.
- Reservas SQL: por día/recurso para todo estado no cancelado; además unicidad de
  recursos entre servicios active/paused aunque sean días diferentes.
- No prometer que estos índices sustituyen reglas de aplicación: el futuro POST/
  PATCH de servicios debe validar recursos activos, copia atómica de path/puntos,
  puntos sobre el trazado/secuencias sin huecos y conflictos con active/paused de
  otros días bajo transacción y bloqueo común. No se implementan esas escrituras aquí.
- Compatible con consultas públicas fusionadas y migración 030 propuesta (#36).
  No editar 010/050 ni crear otra tabla de posiciones. Sin datos reales o secretos.
- Probar aplicador existente en PostgreSQL aislado: idempotencia, rollback,
  validaciones, FK, reservas concurrentes, liberación al cancelar y copias que no
  cambian al editar catálogo. Ejecutar formato/análisis/pruebas de la API.

La web sigue en demostración hasta integrar endpoints protegidos y login web.

Verificación de 2a (2026-12-03): formato/análisis correctos y 144 pruebas API
aprobadas sin omisiones con PostgreSQL 17.12 temporal aislado. Se probó además
compatibilidad de 010/020/021/030 propuesto (#36)/050 y lectura por los repositorios
reales de rutas/posición/contacto/avisos. Base del equipo sin cambios. Guía y
límites: docs/admin-database.md. Sin login web ni persistencia HTTP desde Flutter.

## Entrega 2b · API administrativa para desbloquear tareas 2 y 3

Implementar las operaciones de trucks/routes/services existentes en spec 02,
protegidas por withUser (administrador). Sin sesión 401, chofer 403, error de
entrada 400, inexistente 404, conflicto 409. No registro público ni otro backend.

- Database.write es el punto común de escrituras: transacción y advisory lock
  7301004. Catálogo y futuras acciones/GPS deben usarlo para revalidar estado y
  pertenencia al modificar servicios; no basta una comprobación fuera del bloqueo.
- CRUD parcial acordado: listar/crear/editar camiones y rutas (detalle de ruta);
  listar por fecha/crear/editar asignaciones scheduled y cancelar servicios.
- Copia path/puntos atómicamente con IDs de servicio propios. Rutas editadas no
  alteran copias; preservar IDs de puntos de catálogo al editar y rechazar ajenos.
- Recursos activos, fecha ISO real y conflictos por día o active/paused de otro
  día revalidados bajo bloqueo. Una escritura concurrente incompatible da 409.
- Cancelación de scheduled/active/paused conserva historial de asignación, deja
  de publicarla y genera aviso una vez dentro de la misma transacción.
- GET servicios usa fecha municipal America/Mexico_City si no hay date. PATCH de
  esta entrega no inicia/pausa/reanuda ni cambia remaining_path: tarea 3 ampliará
  esa operación usando el mismo servicio/bloqueo y el módulo detour ya fusionado.
- Mantener OpenAPI implementado y guía de integración; probar permisos, entradas,
  persistencia, copia, límites, inactivos y reservas concurrentes en PostgreSQL.

El SDK de tarea 2 se entrega en #41. Cuenta/perfiles/Keycloak y operación/GPS
siguen con sus autores. No confundir endpoints reales con web aún en demo.

Verificación integrada de 2b: formato/análisis correctos y 215 pruebas API
aprobadas sin omisiones con PostgreSQL 17.12 aislado, después de integrar main
con login/perfiles/operación. Flujo completo de programación→asignación→inicio→
GPS→pausa→cancelación y carrera de reasignación/inicio correctos. OpenAPI YAML
parseado y referencias verificadas. Guía: docs/ADMIN_API_HANDOFF.md, enlazada en
INICIO_AGENTES. La web aún requiere conectar sus catálogos HTTP; no se afirma
login real contra Keycloak ni prueba manual en teléfono por esta entrega.
