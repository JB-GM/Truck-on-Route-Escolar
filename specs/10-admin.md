# Tarea 1 · administración web y catálogo · issue #2

Responsable: JB-GM. Leer docs/INICIO_AGENTES.md y contrato común. Estado: pendiente.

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

## Entregar primero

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
