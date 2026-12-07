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
