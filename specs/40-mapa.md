# Tarea 4 · ciudadano A, mapa y rutas públicas · issue #5

## Pendientes asignados para el cierre · 2026-12-07

Responsable: **SandraCrz09**. Tarea 4, issue **#5**.
Base: `origin/main` actualizado (SHA fd1f78f o posterior tras PR de JB-GM).
Estado: implementación integrada; M1/M2/M3 y mejora de UI pendientes.

### Ya implementado

Consulta anónima, API pública, geolocalización opcional/buscador, mapa gris/verde y acceso a avisos/contacto integrados. No crear tablas, autenticación ciudadana ni otro cálculo ETA.

### Archivos de trabajo

`apps/mobile/lib/features/citizen_map/citizen_map_screen.dart`; `api/lib/src/modules/public_routes/`. Cambios de alerta se coordinan con Oswaldo (C3). No editar el mapa/editor del administrador sin acuerdo con JB-GM.

### Trabajo pendiente (en orden)

- [ ] **M1 · P1 · Validar teselas reales de OpenStreetMap.** En teléfono real y con red: comprobar calles/teselas y atribución. Registrar error antes de corregir; no declarar fallo del proveedor sin reproducirlo. No añadir proveedor de pago, descarga masiva ni otra biblioteca de mapas.

- [ ] **M2 · P1 · Aceptar ubicación, estados y colores.** Sin login: GPS aceptado/rechazado/bloqueado/apagado, búsqueda manual, varias rutas, selección de otra activa. Con Alely: comparar avance 0/0.5/1 en segmentos desiguales, pausa, GPS antiguo, sin posición, sin red y desaparición por cancelación. No exponer identidad/teléfono del chofer.

- [ ] **M3 · P1 · Comprobar ciclo de vida del mapa.** Verificar consultas solo en pantalla visible, suspensión al abrir avisos/contacto y reanudación sin timers duplicados. Coordinar con C3 antes de tocar `citizen_map_screen.dart`.

- [ ] **U4 · P2 · Mejorar la lista de rutas y el detalle del mapa ciudadano.** Ver sección «Mejoras de interfaz móvil» más abajo. Rama sugerida: `ui/4-mapa-ciudadano`. PR con `Refs #5 (UI)`. Prerequisito: M2 validado.

### Dependencias y coordinación

M1 puede comenzar con una ruta de prueba activa. M2 depende de I1/R2/A3. M3 y U4 se coordinan con C3/Oswaldo antes de tocar `citizen_map_screen.dart`. No modificar autenticación ni GPS.

### Entrega y condición de cierre

Para M1/M2/M3 usar rama `fix/5-aceptacion-mapa`. Para U4 usar `ui/4-mapa-ciudadano`. Leer `docs/PLAN_CIERRE_EQUIPO.md`. Entregar informe `docs/evidencias/tarea-4.md`. No incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar `flutter analyze` y `flutter test apps/mobile` antes de cada PR. Build APK antes de entregar M2 y U4. PR con `Refs #5`; no usar `Closes`. **Solo JB-GM revisa, aprueba y fusiona. Sandra no debe usar auto-merge ni solicitar fusión a otra persona.**

---

## Mejoras de interfaz móvil · U4

> **Lectura obligatoria antes de empezar.** Esta sección define todo lo que se puede y no se puede tocar. Cualquier cambio fuera de los archivos autorizados será rechazado en la revisión.

### Objetivo

Mejorar visualmente la lista de rutas y el panel de detalle en `CitizenMapScreen`: rutas como tarjetas, información de distancia más visible y estado de conexión más claro.

### Archivo autorizado

| Archivo | Acción |
|---------|--------|
| `apps/mobile/lib/features/citizen_map/citizen_map_screen.dart` | Único archivo a editar |

**Prohibido editar** `citizen_map_controller.dart`, `citizen_route_map.dart`, `public_routes_api.dart`, `public_route_models.dart`, `map_view_data.dart`, `route_split.dart`, ni ningún archivo fuera de `citizen_map_screen.dart`.

### Cambios OBLIGATORIOS

#### 1. Lista de rutas: cambiar `ListTile` suelto a tarjeta

En la clase `_RouteListView`, método `_listBody()`, en el `itemBuilder` del `ListView.separated`, reemplazar el `ListTile` existente por:

```dart
Card(
  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  child: InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: () => controller.selectRoute(route.id),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            Icons.directions_bus_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(route.name, style: Theme.of(context).textTheme.titleSmall),
                Text(
                  _routeSubtitle(route),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _StatusChip(status: route.service.status),
        ],
      ),
    ),
  ),
);
```

Mantener exactamente la firma `_routeSubtitle(route)` existente sin modificarla.

Cambiar el `separatorBuilder` de `Divider(height: 1)` a `const SizedBox.shrink()` (ya no se necesita separador si las tarjetas tienen margen).

#### 2. Detalle de ruta: encabezado más visible

En la clase `_RouteDetailView`, el `Row` que muestra `service.truckLabel` y el `_StatusChip` (alrededor de la línea `Row(children: [Expanded(child: Text(service.truckLabel,...)), _StatusChip(...)])`): envolverlo en un `Card` con `Padding`:

```dart
Card(
  margin: const EdgeInsets.only(bottom: 12),
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            service.truckLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _StatusChip(status: service.status),
      ],
    ),
  ),
),
```

No cambiar el `ListView` ni el `SizedBox(height: 12)` que sigue ni el widget `_TruckStatusCard`.

#### 3. Mejora visual obligatoria de `_LocationNotice`

Cuando `outcome == LocationOutcome.found`, cambiar el `ListTile` existente a:

```dart
ListTile(
  dense: true,
  leading: Icon(Icons.my_location, color: Theme.of(context).colorScheme.primary),
  title: const Text('Se muestra primero la ruta más cercana a ti.'),
  tileColor: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
),
```

Los otros casos (`blocked`, `serviceDisabled`, etc.) permanecen sin cambios.

### Restricciones técnicas

- **No agregar imports** nuevos más allá de los ya presentes.
- **No cambiar** el `AppBar` ni sus acciones.
- **No cambiar** `_checkAlert()`, `_selectAlert()`, `_covered`, `_lifecycle`, ni ningún método de control.
- **No cambiar** la clase `_StatusChip` existente; usarla tal como está.
- **No cambiar** `_DemoBanner`, `_OfflineBanner`, `_Message`, ni `_ContactPage`.
- **No agregar** nuevas variables de estado ni métodos al `State`.

### Verificación antes del PR

```bash
cd apps/mobile
flutter analyze
flutter test
flutter build apk --debug \
  --dart-define=API_BASE_URL=http://192.168.1.81:8090 \
  --dart-define=KEYCLOAK_ISSUER=http://192.168.1.81:8091/realms/truck \
  --dart-define=KEYCLOAK_CLIENT_ID=truck-mobile \
  --dart-define=ALLOW_INSECURE_DEV_AUTH=true
```

Adjuntar capturas: (a) lista de rutas con tarjetas, (b) detalle con cabecera en tarjeta, (c) aviso de ubicación encontrada con fondo verde claro. No afirmar que el build funcionó sin haberlo ejecutado.

### Criterio de aceptación visual

- Lista de rutas como tarjetas con bordes redondeados, chip de estado visible.
- Nombre de ruta en `titleSmall` y distancia en `bodySmall` gris.
- Cabecera de detalle en tarjeta separada.
- Aviso de ubicación encontrada con fondo verde claro.
- Sin texto cortado a 360 dp ni desbordamiento en nombres largos.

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
