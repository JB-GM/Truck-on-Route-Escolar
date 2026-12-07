# Tarea 5 · ciudadano B, ETA, avisos y chat · issue #6

## Pendientes asignados para el cierre · 2026-12-07

Responsable: **oswaldoaguilar12**. Tarea 5, issue **#6**.
Base: `origin/main` actualizado (SHA fd1f78f o posterior tras PR de JB-GM).
Estado: implementación integrada; C2/C3/C4 y mejora de UI pendientes.

### Ya implementado

ETA en servidor, avisos/contacto públicos y editables, chat real texto/imagen e imágenes autenticadas. C1 corregido por JB-GM (ver abajo). No rehacer API/tabla de mensajes ni usar el chat demo.

### Archivos de trabajo

`apps/mobile/lib/features/chat/chat_screen.dart`; `apps/admin/lib/features/chat/` (si aplica); `features/notices/`, `features/contact/`; `api/lib/src/modules/communication/` y `eta/`. `citizen_map_screen.dart` se coordina con Sandra antes de tocar.

### Trabajo pendiente (en orden)

- [x] **C1 · P1 · Evitar pérdida de texto durante envío lento.** Código corregido por JB-GM en rama `fix/2-spec-cierre` (commit 96e71e2): `_send()` guarda el texto en `text` antes del `await` y solo borra `_draft` si `_draft.text == text` al completar. **Pendiente de Oswaldo**: añadir prueba Flutter de regresión en `test/chat/chat_screen_test.dart` que simule: (1) enviar texto «A», (2) escribir «B» en `_draft` mientras la petición está pendiente, (3) resolver el envío con éxito, (4) verificar que `_draft.text == 'B'`. Usar `ChatController` inyectado con `Future.delayed` para controlar el tiempo. No tocar la lógica corregida ni el chat del panel admin (ya tiene el mismo patrón).

- [ ] **C2 · P1 · Aceptar galería y conversación entre dispositivos.** Tras I1: enviar texto/foto real desde Android y responder desde web. Probar solo texto, solo imagen, ambos, fallo de conexión/reintento y servicio cerrado. Confirmar 5 MB/PNG/JPEG y errores 413/415; reiniciar conserva archivo/mensaje. No subir fotos privadas a Git ni convertir GET /images en URL pública.

- [ ] **C3 · P1 · Aceptar ETA y aviso único con visibilidad.** ETA ≤5 min muestra aviso una vez por servicio/punto en sesión; pausa/sin GPS/antiguo/atendido/omitido no avisan. `_checkAlert` controla `_covered`, pero no el estado visible de la app antes de `shouldAlert`. Coordinar con Sandra la corrección en `citizen_map_screen.dart`; no crear otro tracker ni push.

- [ ] **C4 · P1 · Aceptar contacto y avisos públicos.** Con datos configurados por JB-GM: publicar aviso y comprobarlo sin login; probar teléfono/correo/WhatsApp, estado sin configurar y contactos inválidos. No llamar ni enviar mensajes a números de demostración; no agregar formulario de reportes.

- [ ] **U5 · P2 · Mejorar la pantalla de avisos, contacto y chat móvil.** Ver sección «Mejoras de interfaz móvil» más abajo. Rama sugerida: `ui/5-comunicacion`. PR con `Refs #6 (UI)`. Prerequisito: C2 validado.

### Dependencias y coordinación

C1 (prueba pendiente) puede hacerse ahora. C2 depende de I1/A3; C3 depende de R2 y se coordina con M3; C4 requiere datos de contacto de JB-GM. U5 va después de C2.

### Entrega y condición de cierre

Para C1-C4 usar rama `fix/6-cierre-comunicacion`. Para U5 usar `ui/5-comunicacion`. Leer `docs/PLAN_CIERRE_EQUIPO.md`. Entregar informe `docs/evidencias/tarea-5.md`. No incluir contraseñas, tokens, fotos privadas.

Ejecutar `flutter analyze` y `flutter test apps/mobile` antes de cada PR; si se modifica API, `dart test api/`. Build APK antes de C2 y U5. PR con `Refs #6`; no usar `Closes`. **Solo JB-GM revisa, aprueba y fusiona. Oswaldo no debe usar auto-merge ni solicitar fusión a otra persona.**

---

## Mejoras de interfaz móvil · U5

> **Lectura obligatoria antes de empezar.** Esta sección define todo lo que se puede y no se puede tocar. Cualquier cambio fuera de los archivos autorizados será rechazado en la revisión.

### Objetivo

Mejorar visualmente las pantallas de avisos, contacto y chat del APK: avisos como tarjetas, contacto con avatar por medio y chat con nombres de remitente más legibles.

### Archivos autorizados

| Archivo | Acción |
|---------|--------|
| `apps/mobile/lib/features/notices/notices_screen.dart` | Editar |
| `apps/mobile/lib/features/contact/contact_screen.dart` | Editar |
| `apps/mobile/lib/features/chat/chat_screen.dart` | Editar |

**Prohibido editar** `notices_controller.dart`, `notice.dart`, `municipality_contact.dart`, `proximity_alert.dart`, `demo_data_banner.dart`, `connected_chat.dart`, `chat_controller.dart`, `chat_message.dart`, ni ningún archivo fuera de los tres listados. No tocar nada en `apps/admin/`.

### Cambios OBLIGATORIOS en `notices_screen.dart`

#### 1. Reemplazar el `ListTile` de cada aviso por una `Card`

En el `for (final notice in notices)` sustituir el `ListTile` suelto por:

```dart
Card(
  margin: const EdgeInsets.only(bottom: 8),
  child: ListTile(
    leading: Icon(
      Icons.campaign_outlined,
      color: Theme.of(context).colorScheme.primary,
    ),
    title: Text(notice.message),
    subtitle: Text(
      formatLocalDateTime(notice.createdAt),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  ),
),
```

#### 2. Mejorar el estado vacío

Reemplazar el `ListTile(leading: Icon(Icons.notifications_none), title: Text('Sin avisos por ahora.'))` por:

```dart
Padding(
  padding: const EdgeInsets.symmetric(vertical: 48),
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.notifications_none_outlined,
          size: 56,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          'Sin avisos por ahora.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  ),
),
```

No cambiar el texto de actualización al pie, el `DemoDataBanner` ni la lógica de error.

### Cambios OBLIGATORIOS en `contact_screen.dart`

#### 1. Envolver cada `_ContactTile` en una `Card`

Reemplazar los tres `if (contact.phoneUri != null) _ContactTile(...)`, etc., por:

```dart
if (contact.phoneUri != null)
  Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: _ContactTile(
      icon: Icons.phone_outlined,
      label: 'Teléfono',
      value: contact.phone!,
      uri: contact.phoneUri!,
    ),
  ),
if (contact.emailUri != null)
  Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: _ContactTile(
      icon: Icons.email_outlined,
      label: 'Correo',
      value: contact.email!,
      uri: contact.emailUri!,
    ),
  ),
if (contact.whatsappUri != null)
  Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: _ContactTile(
      icon: Icons.chat_outlined,
      label: 'WhatsApp',
      value: contact.whatsapp!,
      uri: contact.whatsappUri!,
    ),
  ),
```

No tocar la clase `_ContactTile` ni su lógica de `onTap`/copiar.

#### 2. Mejorar el estado sin configurar

Reemplazar el `ListTile(leading: ..., title: ..., subtitle: ...)` del estado `!contact.isConfigured` por:

```dart
Padding(
  padding: const EdgeInsets.symmetric(vertical: 48),
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.contact_support_outlined,
          size: 56,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          'Contacto aún no configurado.',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'El municipio todavía no registra sus medios de contacto.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  ),
),
```

### Cambios OBLIGATORIOS en `chat_screen.dart`

#### 1. Nombre del remitente con color

En la clase `_MessageBubble`, en el `Text` que muestra `mine ? 'Tú' : otherPartyLabel`, añadir estilo de color:

```dart
Text(
  mine ? 'Tú' : otherPartyLabel,
  style: theme.textTheme.labelMedium?.copyWith(
    color: mine
        ? theme.colorScheme.primary
        : theme.colorScheme.secondary,
    fontWeight: FontWeight.bold,
  ),
),
```

#### 2. Tooltip del botón de adjuntar

Cambiar `tooltip: 'Adjuntar imagen (pendiente)'` en el `IconButton` deshabilitado:

```dart
const IconButton(
  tooltip: 'Adjuntar imagen (próximamente)',
  icon: Icon(Icons.add_photo_alternate_outlined),
  onPressed: null,
),
```

No cambiar el `onPressed: null` ni ninguna otra propiedad.

### Restricciones técnicas

- **No agregar imports** nuevos más allá de los ya presentes en cada archivo.
- **No cambiar** `ChatController`, `NoticesController`, `MunicipalityContact` ni ningún archivo `_controller.dart`.
- **No cambiar** la firma de constructores de `ChatScreen`, `NoticesScreen` ni `ContactScreen`: sus callers dependen de ellos.
- **No cambiar** `_send()`, `startAutoRefresh()`, `stopAutoRefresh()` ni `refresh()`.
- **No tocar** `demo_data_banner.dart` ni `proximity_alert.dart`.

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

Adjuntar capturas: (a) lista de avisos con tarjetas, (b) contacto con tarjetas por medio, (c) chat con nombres de remitente en color. No afirmar que el APK funcionó sin instalarlo.

### Criterio de aceptación visual

- Avisos como tarjetas con icono verde y fecha en gris claro.
- Estado vacío de avisos y contacto con icono grande centrado.
- Contacto: cada medio en tarjeta separada.
- Chat: nombre del remitente en azul/verde según emisor.
- Sin texto cortado a 360 dp ni desbordamiento.

---


Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de identidad y recorridos.

## Archivos propios

`apps/mobile/lib/features/notices/`, `features/contact/`, `features/chat/`;
`apps/admin/lib/features/chat/`; `api/lib/src/modules/communication/` y
`api/lib/src/modules/eta/`; migración `050_messages_notices_contact.sql`.
Coordinar router API, modelos de lectura y volumen privado de imágenes antes de editar.
Tarea 3 genera eventos de transición llamando al servicio de avisos; no insertar
otra implementación en operations. Tarea 4 invoca ETA al construir detalle público.

## Implementación

- ETA por punto usando distancia restante sobre ruta y velocidad AVG_SPEED_KMH=10.
  Devolver minutos redondeados arriba, null en pausa/sin GPS/antiguo/atendido/omitido.
  Función pura pequeña compartida desde API, sin servicio de tráfico externo.
- Lista de avisos por ruta y contacto municipal; teléfono/correo/WhatsApp abren
  la aplicación correspondiente con validación de URI. Sin formulario de reportes.
- Implementar GET /public/contact y PATCH /contact (administrador). Admin integra
  su formulario, no implementa otra API de contacto. Este módulo es dueño de la tabla.
- Avisos del servicio cada 60 segundos mientras pantalla visible. Aviso local
  dentro de app cuando ETA de punto seleccionado sea <=5 minutos, una vez por
  punto y servicio en esa sesión. No prometer notificaciones push en segundo plano.
- Chat privado por servicio entre chofer asignado y administrador. UI muestra
  emisor, texto/imagen y hora; refresca cada 60 segundos o al enviar. Sin grupos,
  estados de escritura, audio ni confirmación de lectura.
- Envío multipart text/image según contrato. Validar contenido real JPEG/PNG,
  máximo 5 MB y tamaño de carga total; nombres de archivo propios. Almacenar fuera
  de webroot, servir bytes solo mediante GET /images/{message_id} autenticado.
  Web descarga con header Authorization; no usar URL pública para Image.network.
- Mensajes se leen también al completar el servicio por sus participantes;
  no permitir nuevos mensajes en completed/cancelled. Subir imagen y mensaje en
  una sola operación; borrar archivo si falla guardar mensaje. No tabla de uploads.
- Mostrar "pendiente/error" al fallar envío, conservar borrador para reintento
  manual; nunca afirmar entrega sin 201. No cola offline ni reenvío automático.

## Criterios de aceptación

- [ ] ETA usa longitud real de segmentos y casos pausado/stale/atendido devuelven null.
- [ ] Aviso se ve sin login y el local de cercanía no se repite en la misma sesión.
- [ ] Contacto aún no configurado tiene estado vacío; enlaces funcionan sin exponer privados.
- [ ] Texto, imagen o ambos se envían y se conservan al reiniciar API/Docker.
- [ ] Anónimo 401 y chofer ajeno 403 al leer imágenes o chat; validación 413/415.
- [ ] Ninguna imagen, token ni ruta absoluta del disco aparece en Git o respuesta JSON.
- [ ] Pruebas API/Flutter, builds APK/web e integración con autores 1/3/4 documentadas.

No añadir Firebase, push, reportes ciudadanos ni otra base. Entregar componentes
de chat coordinados y PR para JB-GM; no fusionar cambios.
