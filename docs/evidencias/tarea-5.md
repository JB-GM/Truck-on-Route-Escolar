# Evidencia · Tarea 5 · ciudadano B, ETA, avisos y chat · issue #6

Responsable: oswaldoaguilar12. Aprobación y fusión: solo JB-GM.
Este informe registra únicamente lo ejecutado; los pendientes siguen abiertos.

## Hallazgo de C4 · mensajes de validación del contacto · 2026-12-06

- Rama: `fix/6-mensaje-contacto`. Base: `origin/main` **b43e4bf**.
- Origen: prueba local de C4 (contacto rechazado mostraba el nombre interno
  del campo). Archivo propio: `api/lib/src/modules/communication/private_communication_service.dart`.
- Cambio: el mensaje de rechazo usa el nombre visible del campo
  («teléfono», «WhatsApp») en lugar de la clave JSON (`phone`, `whatsapp`).
  Mismas reglas de validación y mismo 400 `validation_error`; sin cambios de
  contrato, OpenAPI, esquema ni clientes.
- Tipo de evidencia: prueba unitaria del servicio (sin base de datos) y
  comprobación manual en el panel contra la API real de Docker local.

| Paso | Resultado observado |
|---|---|
| `dart test test/communication/contact_validation_test.dart` antes de corregir | `+0 -3: Some tests failed` (`Número de whatsapp inválido.`) |
| La misma prueba después de corregir | `+3: All tests passed!` |
| `dart format --output=none --set-exit-if-changed .` | 70 archivos, 0 cambios |
| `dart analyze` | No issues found! |
| `dart test` | `+193`, 30 omitidas (integración PostgreSQL sin `TEST_DB_HOST`) |
| `docker compose up -d --build api` y panel: Teléfono `llamar al municipio` | «Número de teléfono inválido.» |
| Panel: WhatsApp `https://wa.me/525500000000` | «Número de WhatsApp inválido.» |

En ambos casos se canceló el formulario y el contacto ficticio guardado no cambió.

## C1 · Evitar pérdida de texto durante envío lento · 2026-12-03

- Rama: `fix/6-c1-borrador-envio-lento`. Base: `origin/main` **d19932e**.
- Entorno: computadora Windows del integrante, Flutter del entorno local
  (versión fijada por el repositorio: 3.47.2). Sin cambios de dependencias,
  lockfiles, contrato, OpenAPI ni `main.dart`.
- Tipo de evidencia: pruebas de widget con **HTTP simulado** (`MockClient` con
  respuesta retenida para simular un envío lento) y análisis estático.
  No hubo prueba en dispositivo ni contra el servidor real: no aplica a este
  cambio, que solo afecta el estado local del editor.

### Problema

En `ConnectedChat._send` (copias idénticas en `apps/mobile` y `apps/admin`) el
campo de texto sigue editable mientras la petición está pendiente y, al recibir
201, se ejecutaba `_draft.clear()`. Todo lo escrito durante la espera se perdía.

### Pasos

1. Se agregaron las regresiones a
   `apps/{mobile,admin}/test/integration/connected_chat_test.dart`, **sin**
   tocar el código del chat:
   - enviar «Mensaje A», escribir «Mensaje A y luego B» con la petición
     pendiente y confirmar 201 → debe quedar «y luego B»;
   - enviar «Mensaje A», reemplazar por «Mensaje B» y confirmar 201 → debe
     quedar «Mensaje B»;
   - enviar «Mensaje A», escribir más y responder 503 → se conserva todo y se
     muestra «No se envió.».
2. Reproducción con el código original en `apps/admin`:
   `flutter test test/integration/connected_chat_test.dart` →
   **`+2 -2: Some tests failed`**. Fallaron los dos primeros casos con
   `Expected: 'Mensaje B'` / `Actual: ''` (el texto quedaba vacío).
   En `apps/mobile` la reproducción previa no quedó registrada; el código del
   chat es idéntico al de admin.
3. Corrección (mismo cambio en ambas copias de `connected_chat.dart`):
   - se fija el texto y la imagen que se envían antes de la petición;
   - al recibir confirmación, `draftAfterSend` quita solo el texto enviado:
     si se agregó texto al final se conserva lo agregado; si se reemplazó,
     se conserva completo; la imagen se quita solo si es la misma enviada;
   - ante error se conserva todo el borrador; nada se muestra como enviado
     sin la respuesta 201.
4. Se agregó una prueba directa de `draftAfterSend` (incluye envío de solo
   imagen, donde lo escrito mientras tanto se conserva).

### Comandos y resultados

| App | Comando | Resultado observado |
|---|---|---|
| admin | `flutter test test/integration/connected_chat_test.dart` (antes de corregir) | `+2 -2: Some tests failed` |
| admin | `flutter test test/integration/connected_chat_test.dart` (después) | `+5: All tests passed!` |
| admin | `flutter analyze` | No issues found! |
| admin | `flutter test` | `+91: All tests passed!` (87 previas + 4 nuevas) |
| admin | `flutter build web` | Compilación correcta (`build/web` generado, no versionado) |
| mobile | `flutter analyze` | No issues found! |
| mobile | `flutter test` | `+146: All tests passed!` (142 previas + 4 nuevas) |
| mobile | `flutter build apk --debug` | `Built build\app\outputs\flutter-apk\app-debug.apk` (no versionado) |
| admin | `dart format --output=none --set-exit-if-changed lib test` | 66 archivos, 0 cambios |
| mobile | `dart format --output=none --set-exit-if-changed lib test` | 52 archivos, 0 cambios |

### Pendiente

- Comprobación manual opcional en teléfono y navegador con red lenta real;
  queda para la sesión conjunta con servidor común (A3).
- C2 (galería y conversación entre dispositivos): depende de I1 y A3.
- C3 (aviso único con visibilidad): se coordina con SandraCrz09 en #5/#6;
  `citizen_map_screen.dart` es de su módulo.
- C4 (contacto y avisos públicos): requiere el contacto configurado por JB-GM
  y la prueba sin conexión con alelylira1-bit.

Sin credenciales, tokens, `.env`, fotos ni coordenadas personales en este informe.

## C4 · Contacto y avisos públicos · prueba local · 2026-12-06

- Rama: `test/6-c4-contacto-avisos-local`. Base: `origin/main` **b43e4bf**.
- Entorno: computadora Windows del integrante con Docker Desktop;
  `tools/start_local.ps1` con host `localhost` (base nueva, datos ficticios).
  Panel web en Microsoft Edge (`flutter run -d edge` con los mismos
  `--dart-define` de `tools/run_admin.ps1`, porque Chrome no está instalado).
  APK debug en emulador Android 16 (API 36, «Medium Phone»), con
  `API_BASE_URL=http://10.0.2.2:8090`. El emulador está en hora UTC.
- Tipo de evidencia: **prueba local en emulador** contra la API y PostgreSQL
  reales de Docker. **No** es la prueba conjunta en teléfono con el servidor
  común (A3) ni con los contactos reales que configure JB-GM.
- Datos usados: contacto ficticio («Municipio de prueba», `contacto@example.com`,
  `+52 55 0000 0000`) y ruta ficticia «Prueba C4» en una zona genérica.
  No se llamó ni se envió nada a esos números.

| Paso | Esperado | Observado |
|---|---|---|
| Ciudadano sin login abre Contacto con base vacía | Estado vacío | «Contacto aún no configurado» · Pasa |
| Ciudadano sin login abre Avisos con base vacía | Lista vacía | «Sin avisos por ahora.» · Pasa |
| Admin guarda teléfono `llamar al municipio` | Rechazo 400 | Error mostrado, no se guarda · Pasa (ver hallazgo 1) |
| Admin guarda WhatsApp `https://wa.me/525500000000` | Rechazo 400 | Error mostrado, no se guarda · Pasa (ver hallazgo 1) |
| Admin guarda contacto ficticio válido | Se guarda | Panel muestra los cuatro campos · Pasa |
| Ciudadano sin login vuelve a abrir Contacto | Muestra los medios | Municipio, teléfono, correo y WhatsApp · Pasa |
| Tocar Teléfono | Abre el marcador | Marcador con `+52 55 0000 0000`, sin llamar · Pasa |
| Tocar Correo | Abre app de correo | Abre Gmail; sin cuenta en el emulador no se pudo ver el destinatario prellenado · Parcial |
| Tocar WhatsApp | Abre WhatsApp o `wa.me` | Chrome con «Chat on WhatsApp with +52 55 0000 0000» · Pasa |
| Botón copiar | Copia y confirma | «Correo copiado» · Pasa |
| Admin publica aviso en la ruta «Prueba C4» | Aparece en el panel | Aviso listado con su ruta · Pasa |
| Ciudadano sin login abre Avisos y actualiza | Ve el aviso | Aviso visible con fecha y hora del dispositivo · Pasa |

### Hallazgos

1. **Tarea 5 (este módulo):** los rechazos de contacto muestran el nombre
   interno del campo: «Número de phone inválido.» y «Número de whatsapp
   inválido.». Origen: `api/lib/src/modules/communication/private_communication_service.dart`
   (`'Número de $key inválido.'`). Se corregirá en un PR propio con prueba.
2. **Archivo compartido (JB-GM, #2):** la pantalla inicial del APK muestra
   «Consulta la recolecci?n de tu municipio»; `apps/mobile/lib/main.dart`
   contiene un `?` literal en lugar de «ó». No se modifica sin acuerdo.
3. **Panel (JB-GM, #2):** la lista de avisos del administrador muestra la fecha
   en formato crudo UTC (`2026-12-07T02:02:11.811269Z`) en lugar de hora local.

### Pendiente de C4

- Repetir en teléfono real con el servidor común (A3) y los contactos reales
  acordados con JB-GM; comprobar el destinatario prellenado en una app de
  correo con cuenta.
- Contacto conservado sin conexión (pantalla del chofer), con alelylira1-bit.

## C2 · Galería y conversación entre dispositivos · prueba local · 2026-12-07/08

- Rama: `test/6-c2-chat-local`. Base: `origin/main` **ea8841e** (7 dic) y
  **7a8c901** (8 dic, sin cambios en el código de la API ni del chat).
- Entorno: computadora Windows del integrante con Docker Desktop
  (`tools/start_local.ps1`, host `localhost`; API reconstruida con
  `docker compose up -d --build api`). Panel en Microsoft Edge con los
  `--dart-define` de `tools/run_admin.ps1`. APK debug en emulador Android 16
  (API 36) con `adb reverse tcp:8090` y `tcp:8091`,
  `API_BASE_URL=http://localhost:8090` y
  `KEYCLOAK_ISSUER=http://localhost:8091/realms/truck` (mismo issuer que la API,
  igual que la evidencia de I1). El emulador está en hora UTC.
- Tipo de evidencia: **prueba local en emulador** contra Keycloak, API y
  PostgreSQL reales de Docker. **No** es la prueba en teléfono físico con el
  servidor común (A3).
- Datos ficticios: camión «Camión prueba C2b», chofer `chofer.prueba.c2` creado
  desde el panel (contraseña temporal cambiada en Keycloak; no se registra),
  ruta «Prueba C4». Imágenes **generadas** para la prueba (PNG verde y JPG azul
  con el texto «PRUEBA C2 · Imagen generada · sin datos»), copiadas a la galería
  del emulador con `adb push`; no son fotos reales y no se suben a Git.

| Paso | Esperado | Observado |
|---|---|---|
| Chofer entra en el APK con la cuenta creada por el admin | Perfil y asignación | «Chofer de prueba C2», ruta, camión, puntos y Mensajes · Pasa |
| Chofer envía solo texto | Llega al panel | Recibido como «Participante del recorrido» · Pasa |
| Admin responde desde el panel | Llega al chofer | Visible en el APK al actualizar · Pasa |
| Chofer envía solo imagen (PNG, galería) | Llega y se ve en el panel | Imagen descargada con autorización en ambos lados · Pasa |
| Chofer envía texto con imagen (JPG, galería) | Llega y se ve en el panel | Texto e imagen visibles en ambos lados · Pasa |
| API detenida (`docker compose stop api`) y envío | Error, borrador conservado, sin marcar como enviado | «No se envió…», texto en el cuadro · Pasa (ver hallazgo 1) |
| API iniciada de nuevo y reintento manual | Se guarda una vez | Un solo mensaje en el panel · Pasa |
| Docker detenido y reiniciado entre el 7 y el 8 de diciembre, API reconstruida | Mensajes e imágenes conservados | Conversación completa con ambas imágenes · Pasa |
| Admin cancela el recorrido | Chat de solo lectura en el panel | «Recorrido cerrado: conversación de solo lectura.» sin cuadro de texto · Pasa |
| Chofer finaliza el recorrido | Chat de solo lectura en el APK | Mismo aviso, mensajes visibles, sin cuadro de texto · Pasa |

Notas sobre la prueba:

- El modo avión del emulador **no** corta la conexión con `adb reverse` (va por
  el canal de adb), por eso la falta de servidor se simuló deteniendo la API.
  La pérdida de red real queda para el teléfono físico.
- 413/415: la app reduce la imagen al elegirla (máx. 1800 px, calidad 85) y la
  galería solo ofrece imágenes, así que desde la interfaz no se puede provocar
  un archivo de más de 5 MB ni un tipo no permitido. Esos rechazos están
  cubiertos por las pruebas automatizadas de la API (VALIDACION_INTEGRACION.md);
  no se comprobaron manualmente aquí.

### Hallazgos

1. **Tarea 5 (este módulo):** el error de envío muestra la excepción técnica
   (`ClientException: Connection closed before full header was received,
   uri=http://localhost:8090/api/v1/services/<id>/messages`), con dirección e id
   internos. Origen: `ConnectedChat` (`'No se envió. ${e.toString()}'`), en
   ambas copias. Se corregirá en un PR propio con prueba.
2. **Tareas 3 y 1:** un recorrido que queda `active` de un día anterior no
   aparece en el APK («Sin recorrido asignado hoy»), así que el chofer no puede
   finalizarlo; solo el admin puede cancelarlo desde Programación con la jornada
   anterior. Mientras tanto camión y chofer siguen ocupados.
3. **Tarea 3:** en la pantalla del chofer el estado de los puntos aparece como
   `pending` (sin traducir).

### Pendiente de C2

- Repetir en teléfono físico con el servidor común (A3): foto real tomada para
  la prueba (sin datos personales), pérdida de red real y respuesta desde la web.

## Hallazgo 1 de C2 · texto de error del chat sin respuesta del servidor · 2026-12-09

- Rama: `fix/6-chat-texto-error`. Base: `origin/main` **2406384**.
- Origen: prueba local de C2. Con la API detenida, el chat mostraba
  `No se envió. ClientException: Connection closed before full header was
  received, uri=http://localhost:8090/api/v1/services/<id>/messages`.
- Cambio, idéntico en `apps/mobile` y `apps/admin`
  (`features/chat/connected_chat.dart`): nueva función `chatErrorText`. Si el
  servidor respondió (`ApiError`), se muestra su mensaje (por ejemplo, 413
  «La imagen debe pesar como máximo 5 MB.»); si no hubo respuesta, se muestra
  «Sin conexión con el servidor. Revisa la red y vuelve a intentarlo.». Se aplica
  al cargar mensajes y al enviar; al elegir imagen, un fallo de la galería
  muestra «No se pudo cargar la imagen elegida.». Se conserva el borrador y nada
  se marca como enviado sin 201. Sin cambios de API, contrato ni dependencias.
- Tipo de evidencia: pruebas de widget con **HTTP simulado** (`MockClient` que
  lanza `ClientException`) y análisis estático; builds de ambas apps.

| App | Paso | Resultado observado |
|---|---|---|
| admin | `flutter test test/integration/connected_chat_test.dart` antes de corregir | `+5 -2: Some tests failed` (no aparecía el texto claro) |
| admin | La misma prueba después de corregir | `+8: All tests passed!` |
| mobile | La misma prueba después de corregir | `+8: All tests passed!` |
| admin | `dart format --output=none --set-exit-if-changed lib test` | 68 archivos, 0 cambios |
| mobile | `dart format --output=none --set-exit-if-changed lib test` | 56 archivos, 0 cambios |
| admin | `flutter analyze` | No issues found! |
| mobile | `flutter analyze` | No issues found! |
| admin | `flutter test` | `+102: All tests passed!` |
| mobile | `flutter test` | `+164: All tests passed!` |
| mobile | `flutter build apk --debug` | Built app-debug.apk (no versionado) |
| admin | `flutter build web` | Built build/web (no versionado) |

La reproducción previa en mobile no quedó registrada; el código del chat es
idéntico al de admin.

## U5 · Presentación de avisos, contacto y chat (mobile) · 2026-12-10

- Rama `ui/5-comunicacion`, desde `main` en `a5a186b`. Solo cambia la
  presentación; no cambian API, contrato, datos, dependencias ni lockfiles.
- Archivos: `apps/mobile/lib/features/notices/notices_screen.dart`,
  `apps/mobile/lib/features/contact/contact_screen.dart` y
  `apps/mobile/lib/features/chat/chat_screen.dart`.
- Cambios:
  - Avisos: cada aviso va en una tarjeta con icono de megáfono en color
    primario y la fecha local debajo; el estado vacío muestra icono y
    «Sin avisos por ahora.».
  - Contacto: teléfono, correo y WhatsApp, cada uno en su tarjeta; el estado sin
    configurar muestra icono y texto centrado. El texto «Contacto aún no
    configurado» se conserva **sin punto final** porque lo comprueban pruebas de
    las tareas 4 (`citizen_map_screen_test.dart`) y 5
    (`contact_screen_test.dart`).
  - Chat demo (`ChatScreen`): nombre del remitente en negritas, con color
    distinto para mensajes propios y ajenos; el botón de adjuntar indica
    «Adjuntar imagen (próximamente)».

| Paso | Tipo | Resultado observado |
|---|---|---|
| `dart format lib test` (mobile) | estático | 56 archivos, 0 cambios tras formatear |
| `flutter analyze` (mobile) | estático | No issues found! |
| `flutter test` (mobile) | widget, HTTP simulado | `+164: All tests passed!` |
| `flutter build apk --debug` | build | Built app-debug.apk (no versionado) |
| Avisos en emulador (API local, `adb reverse`) | emulador | 5 avisos de prueba, cada uno en tarjeta, megáfono verde y fecha debajo |
| Contacto en emulador | emulador | «Municipio de prueba» con teléfono, correo y WhatsApp en tarjetas separadas; botón copiar visible |

- Las capturas del emulador se revisaron en la sesión y no se versionan.
  Muestran solo datos de prueba (`+52 55 0000 0000`, `contacto@example.com`).
- El primer intento de captura mostró la app instalada antes del cambio. Se
  volvió a ejecutar `flutter run` desde la rama y entonces se vieron las
  tarjetas.
- Las fechas se ven en UTC porque el emulador está configurado en UTC.

### Pendiente de U5

- El cambio del chat no se puede ver en el APK: `ChatScreen` es la pantalla demo
  y el APK usa `ConnectedChat`. En el PR #63 se preguntó a JB-GM si el ajuste
  debe aplicarse a `ConnectedChat`; sigue sin respuesta y no se modificó.
- Falta revisar estas pantallas en un teléfono físico con el servidor común.
