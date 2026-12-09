# Tarea 3 · chofer B, operación y GPS · issue #4

## Pendientes asignados para el cierre · 2026-12-07

Responsable: **alelylira1-bit**. Tarea 3, issue **#4**.
Base: `origin/main` actualizado (SHA fd1f78f o posterior tras PR de JB-GM).
Estado: implementación integrada; R0/R2/R3 y mejora de UI pendientes.

### Ya implementado

Endpoints de asignación/acciones/GPS/puntos, cálculo de progreso, desvíos y LiveDriverScreen implementados en main. Migración 030 aplicada. R1 corregido por JB-GM (ver abajo). No crear otra pantalla ni duplicar endpoints.

### Archivos de trabajo

`apps/mobile/lib/features/driver/live_driver_screen.dart`; `api/lib/src/modules/operations/`; `api/openapi.yaml` solo para correcciones coordinadas. **Anahi (Tarea 2) tiene prioridad sobre `main.dart`; no tocar ese archivo.**

### Trabajo pendiente (en orden)

- [ ] **R0 · P0 · Cerrar o actualizar el PR #48.** El PR #48 está CONFLICTING. Comparar su aporte con `api/openapi.yaml` actual: conservar solo mejoras reales de descripción/ejemplos o validación, sin duplicar rutas/esquemas ni renombrar operationId. Actualizar la rama por merge normal (sin force push); si no queda aporte necesario, comunicarlo a JB-GM para que decida cerrar. Si cambia YAML: ejecutar `dart run tool/export_openapi.dart` y `dart test test/openapi_test.dart`.

- [x] **R1 · P1 · Cubrir GPS pendiente al ocultar y volver.** Código corregido por JB-GM en rama `fix/2-spec-cierre` (commit 96e71e2): `onHide` ahora incrementa `_version` antes de cancelar el timer, invalidando lecturas GPS en vuelo. **Pendiente de Alely**: añadir prueba Flutter que simule una lectura GPS pendiente → ocultar app → resolver lectura → verificar que no se publica. Usar `widget.locate` para inyectar una `Future` controlada. No tocar la lógica corregida; solo añadir la prueba en `test/driver/live_driver_screen_test.dart`.

- [ ] **R2 · P1 · Aceptar el recorrido con GPS de dispositivo.** Tras I1: sin asignación, iniciar, al menos dos actualizaciones separadas por 60 s, pausar para descarga, reanudar, atendido/omitido con motivo y finalizar. Probar permiso denegado, GPS apagado, pérdida de conexión, app oculta y cancelación administrativa. Comprobar que no se publican posiciones de descarga ni posteriores al cierre; no confundir coordenadas HTTP sintéticas con recorrido físico.

- [ ] **R3 · P1 · Comprobar incidente coordinado.** Con JB-GM, pausar a mitad de ruta, modificar solo pendiente, recargar revision y revisar antes de reanudar. Comparar prefijo gris, IDs de puntos atendidos y progreso; probar cruce/desvío/ruido sin salto a tramos posteriores. Sandra valida el dibujo y Oswaldo la ETA/avisos. No cambiar la ruta fija para modificar un servicio.

- [ ] **U3 · P2 · Mejorar la pantalla del chofer operativo.** Ver sección «Mejoras de interfaz móvil» más abajo. Rama sugerida: `ui/3-pantalla-chofer`. PR con `Refs #4 (UI)`. Prerequisito: R2 validado (prueba en dispositivo real).

### Dependencias y coordinación

R0 puede resolverse ahora. I1/A3 preceden R2. `live_driver_screen.dart` lo edita Alely; `main.dart` lo edita Anahi. Coordinar con JB-GM antes de tocar `api/openapi.yaml`. Prueba R1 no requiere modificar lógica: solo añadir test.

### Entrega y condición de cierre

Para R0/R1/R2/R3 usar rama `fix/4-cierre-recorridos`. Para U3 usar `ui/3-pantalla-chofer`. Leer `docs/PLAN_CIERRE_EQUIPO.md`. Entregar informe `docs/evidencias/tarea-3.md`. No incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar `flutter analyze` y `flutter test apps/mobile` antes de cada PR; si se modifica API, `dart test api/`. Build APK antes de R2. PR con `Refs #4`; no usar `Closes`. **Solo JB-GM revisa, aprueba y fusiona. Alely no debe usar auto-merge ni solicitar fusión a otra persona.**

---

## Mejoras de interfaz móvil · U3

> **Lectura obligatoria antes de empezar.** Esta sección define todo lo que se puede y no se puede tocar. Cualquier cambio fuera de los archivos autorizados será rechazado en la revisión.

### Objetivo

Mejorar la pantalla del chofer (`LiveDriverScreen`) visualmente: estado del servicio más legible, botones de acción más claros y lista de puntos con indicadores de color. Sin cambiar ninguna lógica de negocio ni GPS.

### Archivo autorizado

| Archivo | Acción |
|---------|--------|
| `apps/mobile/lib/features/driver/live_driver_screen.dart` | Único archivo a editar |

**Prohibido editar cualquier otro archivo.** Si se detecta un cambio fuera de este archivo, el PR será rechazado.

### Cambios OBLIGATORIOS dentro de `build()` en `_LiveDriverScreenState`

Todos los cambios se hacen dentro del método `build()`, en la lista `children:` del `ListView`. **No modificar ningún método fuera de `build()`.**

#### 1. Sección de perfil (ya con sesión iniciada)

Reemplazar el `ListTile` existente del perfil (el que muestra `Icons.account_circle_outlined` y el nombre del chofer) por un `Card` con `margin: EdgeInsets.zero` que contenga un `ListTile` con:

```dart
leading: CircleAvatar(
  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
  child: Icon(Icons.person, color: Theme.of(context).colorScheme.onPrimaryContainer),
),
title: Text(
  _me!['name'] as String,
  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
),
subtitle: const Text('Chofer · cuenta activa'),
```

#### 2. Estado del servicio (el `Row` con la fecha y el `IconButton` de actualizar)

Mantener el `Row` exactamente como está, pero añadir justo después (antes del `ServiceMap`) un `Chip` de estado si `s != null`:

```dart
if (s != null)
  Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Wrap(
      children: [
        Chip(
          label: Text(labels[status] ?? '$status'),
          backgroundColor: switch (status) {
            'active'    => Theme.of(context).colorScheme.primaryContainer,
            'paused'    => Colors.orange.shade100,
            'completed' => Theme.of(context).colorScheme.surfaceContainerHighest,
            'cancelled' => Theme.of(context).colorScheme.errorContainer,
            _           => Theme.of(context).colorScheme.secondaryContainer,
          },
        ),
      ],
    ),
  ),
```

No tocar el `Row` existente ni el widget `ServiceMap(...)`.

#### 3. Botones de acción (el `Wrap` con Iniciar/Pausar/Reanudar/etc.)

Envolver el `Wrap` existente en un `Card` con `Padding`:

```dart
Card(
  margin: const EdgeInsets.symmetric(vertical: 8),
  child: Padding(
    padding: const EdgeInsets.all(12),
    child: /* el Wrap original exactamente igual */,
  ),
),
```

No cambiar ningún botón interno, sus `onPressed`, ni el widget `OutlinedButton.icon` de Mensajes.

#### 4. Lista de puntos de recolección

La línea `const Text('Puntos de recolección', style: TextStyle(fontSize: 20))` puede actualizarse a:

```dart
Padding(
  padding: const EdgeInsets.only(top: 8, bottom: 4),
  child: Text(
    'Puntos de recolección',
    style: Theme.of(context).textTheme.titleLarge,
  ),
),
```

Para cada punto en `for (final point in s['points'] as List)`, cambiar el `leading` del `ListTile` existente a un `CircleAvatar` con color según estado:

```dart
leading: CircleAvatar(
  backgroundColor: switch (point['status'] as String) {
    'attended' => Colors.green.shade100,
    'skipped'  => Theme.of(context).colorScheme.errorContainer,
    _          => Theme.of(context).colorScheme.secondaryContainer,
  },
  child: Text(
    '${point['sequence']}',
    style: const TextStyle(fontSize: 11),
  ),
),
```

No cambiar los `trailing` (los botones de atendido/omitido) ni el `onTap` ni ningún otro campo del `ListTile`.

#### 5. Mensajes de error y GPS

Los textos de error (`_error` y `_gpsError`) actualmente son `Text` sueltos dentro de `Padding`. Deben cambiarse a:

```dart
if (_error != null)
  Card(
    color: Theme.of(context).colorScheme.errorContainer,
    margin: const EdgeInsets.only(top: 8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        _error!,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    ),
  ),
if (_gpsError != null)
  Card(
    color: Theme.of(context).colorScheme.errorContainer,
    margin: const EdgeInsets.only(top: 4),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        _gpsError!,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    ),
  ),
```

Eliminar los `Padding` + `Text` originales de `_error` y `_gpsError` que están al final del `ListView`.

### Restricciones técnicas

- **No modificar ningún método** fuera de `build()`: `_gps()`, `_tick()`, `_action()`, `_point()`, `_login()`, `_logout()`, `_refresh()`, `_chat()`, `_contact()`, `_expired()`, `initState()`, `dispose()`.
- **No cambiar** los argumentos de `ServiceMap(service: s, loadTiles: widget.loadTiles)`.
- **No agregar imports** nuevos. Los colores `Colors.orange.shade100` y `Colors.green.shade100` son parte de `package:flutter/material.dart`.
- **No cambiar** el `AppBar` ni sus acciones.
- **No cambiar** los mensajes de texto para el ciudadano (`'Ubicación cada 60 segundos...'`, `'Ubicación pausada...'`).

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

Adjuntar capturas de pantalla: (a) perfil con nombre del chofer, (b) chip de estado "En recorrido", (c) puntos con colores por estado. No afirmar que el APK funcionó sin instalarlo en un dispositivo.

### Criterio de aceptación visual

- Perfil del chofer con avatar verde y nombre en negrita.
- Chip de estado con color distintivo según estado del servicio.
- Botones de acción dentro de una tarjeta contenedora.
- Puntos con colores: gris=pendiente, verde=atendido, rojo=omitido.
- Errores visibles en tarjeta roja. Sin texto cortado a 360 dp.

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
