# Evidencia · Tarea 2 · chofer A, acceso y perfiles · issue #3

Responsable: AnahiTrejoG. Aprobación y fusión: solo JB-GM.
Este informe registra únicamente lo ejecutado; I2 e I3 siguen pendientes.

## I1 · Validar el primer acceso real del chofer · 2026-12-05

- Rama: `fix/3-aceptacion-acceso`. Base: `origin/main` **b43e4bf**.
- Entorno: computadora Windows de la integrante con Docker Desktop
  (`tools/start_local.ps1`, host `localhost`), panel con `tools/run_admin.ps1`
  en Chrome y APK debug en **emulador Android** (AVD Medium Phone API 36.1).
- Red del emulador: `adb reverse tcp:8091 tcp:8091` y `adb reverse tcp:8090
  tcp:8090`; la app se ejecutó con
  `KEYCLOAK_ISSUER=http://localhost:8091/realms/truck`,
  `API_BASE_URL=http://localhost:8090` y `ALLOW_INSECURE_DEV_AUTH=true`, de modo
  que el `iss` del token coincide con el que valida la API.
- Tipo de evidencia: **prueba manual real** con Keycloak 26.8.2, API y
  PostgreSQL locales (no HTTP simulado), más pruebas de widget con SDK y HTTP
  simulados para la corrección. **No** se probó en teléfono físico: depende
  del host común de A3 (#50, aún en borrador).
- Cuentas: chofer ficticio `chofer.i1` creado para esta prueba y la cuenta
  administradora local. No se registran contraseñas, tokens ni capturas con
  credenciales.

### Casos y resultados

| Caso | Pasos | Esperado | Observado |
|---|---|---|---|
| 1 | Panel → Choferes → Nuevo chofer `chofer.i1` | Alta con contraseña temporal mostrada una vez | Correcto; se entregó en privado |
| 2 | APK → Acceso para choferes → Entrar con Keycloak → usuario y contraseña temporal | Keycloak exige cambio y vuelve al APK con el perfil | Keycloak mostró «You need to change your password to activate your account»; tras el cambio la app mostró «chofer uno i · Perfil · Chofer» y «Sin recorrido asignado hoy» |
| 3 | Entrar con Keycloak y cancelar con Atrás | Mensaje de cancelación y reintento posible | **Antes:** «No se pudo iniciar sesión. Reintenta el acceso de Keycloak.» (genérico). **Después de la corrección:** «Cancelaste el inicio de sesión.» |
| 4 | Cerrar sesión desde el APK y volver a entrar | Keycloak pide credenciales otra vez | Correcto: tras salir, Keycloak volvió a pedir usuario y contraseña; nueva entrada correcta. El riesgo por inspección sobre `post.logout.redirect.uris` **no se reprodujo** |
| 5 | Entrar por error con la cuenta administradora y luego volver a pulsar Entrar | Acceso denegado y posibilidad de entrar con otra cuenta | **Antes (fallo reproducido):** «Esta entrada es solo para choferes.» y al volver a pulsar Entrar el SSO del navegador entraba de nuevo como administrador sin pedir credenciales; la usuaria quedaba atrapada. **Después:** «Esta entrada es solo para choferes. Entra con tu cuenta de chofer.» y el siguiente acceso pide usuario y contraseña; se entró como `chofer.i1` |
| 6 | Panel → Programación para hoy con `chofer.i1`, camión y ruta; APK → Actualizar | La asignación aparece en el APK | Correcto: «2026-12-05 · Programado», mapa con atribución OSM, ruta y camión, botón Iniciar y punto de recolección. No se inició el recorrido (pertenece a R2) |

### Corrección

`apps/mobile/lib/features/driver/live_driver_screen.dart`, solo en `_login`
(sección de acceso; sin cambios en GPS, recorrido ni chat):

- Con rol distinto de `chofer`, se llama `MobileAuthClient.signOut()` (cierre de
  sesión de Keycloak con `id_token_hint`) en lugar de solo
  `clearLocalSession()`. Si Keycloak no responde, se borra la sesión local.
- `FlutterAppAuthUserCancelledException` se informa como cancelación, según
  `docs/ISSUE_3_CONTINUIDAD.md`.

Regresiones nuevas en `apps/mobile/test/auth/live_driver_access_test.dart`:
cierre SSO con rol administrador, borrado local si el cierre falla y mensaje de
cancelación. Sin cambios en dependencias, lockfiles, contrato, OpenAPI, SQL,
Keycloak, scripts ni `main.dart`.

### Verificaciones del módulo (apps/mobile)

Ejecutadas en la computadora de la integrante sobre la rama con la corrección:

- `dart format --output=none --set-exit-if-changed lib test`: 53 archivos, 0 cambios.
- `flutter analyze`: «No issues found!».
- `flutter test`: «All tests passed!» (149 pruebas, incluidas las 3 nuevas).
- APK debug compilado e instalado con `flutter run` en el emulador para los
  casos manuales. No se generó build de release ni se subieron binarios.

### Observaciones fuera de la tarea 2 (solo se reportan)

- `apps/mobile/lib/main.dart` muestra «Consulta la recolecci?n de tu municipio»
  (acento dañado). Archivo compartido; no se modificó.
- En la pantalla del recorrido el estado del punto se muestra como «pending»
  sin traducir (tarea 3).
- En un emulador recién borrado, Chrome pide configurar una cuenta de Google la
  primera vez que AppAuth abre el navegador; se omite sin cuenta y luego aparece
  la página de Keycloak.

## U2 · Pantalla de entrada de la app móvil · 2026-12-10

- Rama: `ui/2-entrada-movil`. Base: `origin/main` **ca86083**.
- Archivo modificado: solo `apps/mobile/lib/main.dart`, según la sección
  «Mejoras de interfaz móvil · U2» de `specs/20-identidad.md`: tema con
  `ColorScheme.fromSeed(seedColor: Color(0xFF1B6E3C))`, `home` extraído a
  `_HomeScreen` con icono `local_shipping_rounded`, título, subtítulo
  «Sistema de recolección municipal» y dos `Card` redondeadas (16) con
  `InkWell` y `ListTile`. Destinos y argumentos de navegación sin cambios
  (`CitizenMapScreen(locate: currentCitizenLocation)` y `LiveDriverScreen()`).
  Sin imports nuevos ni cambios en `TruckMobileApp` fuera de `theme` y `home`.
- Verificaciones (computadora de la integrante, `apps/mobile`):
  `dart format` 56 archivos, 0 cambios; `flutter analyze` «No issues found!»;
  `flutter test` «All tests passed!» (164); `flutter build apk --debug` con los
  dart-define de la spec: «Built build/app/outputs/flutter-apk/app-debug.apk».
- Prueba visual: emulador Android API 36.1 (1080x2400) con `flutter run`.
  Se observan icono verde centrado, título en negritas, subtítulo, dos tarjetas
  redondeadas separadas, sin texto cortado ni desbordamiento. Captura adjunta
  en el PR (sin datos personales).

## I2 · Aceptar expiración y fallos del proveedor · 2026-12-10

- Rama: `fix/3-i2-expiracion`. Base: `origin/main` **4879acf**.
- Entorno: igual que I1 (Windows, Docker con `tools/start_local.ps1` host
  `localhost`, migración 011 aplicada, panel con `tools/run_admin.ps1`, APK debug
  en emulador Android API 36.1 con `adb reverse` 8091/8090).
- «Sin red» se simuló quitando los puentes del emulador
  (`adb reverse --remove-all`) y se restauró con `adb reverse tcp:8091 tcp:8091`
  y `tcp:8090 tcp:8090`. Vida del token de acceso: valor por defecto del realm
  (5 min); las esperas fueron de 6 min o más.
- Tipo de evidencia: **prueba manual real** con Keycloak, API y PostgreSQL
  locales; pruebas unitarias con SDK simulado para la corrección. No se probó
  en teléfono físico.

| Caso | Pasos | Esperado | Observado |
|---|---|---|---|
| A · sin red al entrar | Sin red → Entrar con Keycloak; después restaurar red y entrar | Error recuperable y reintento | «No se pudo iniciar sesión. Reintenta el acceso de Keycloak.»; con red, Keycloak pidió credenciales y se entró como `chofer.i1` |
| B · token vencido con red | Entrar (01:58), app abierta sin tocar, ↻ a las 02:06 | Renovación sin pedir datos | Siguió en «chofer uno i · Chofer · cuenta activa» sin error ni nuevo acceso |
| C · sesión invalidada | Consola de Keycloak → realm truck → `chofer.i1` → Sessions → cerrar sesión (02:08); ↻ | Pedir nuevo acceso | «Tu sesión terminó. Vuelve a entrar.» y pantalla de acceso; el siguiente acceso pidió credenciales |
| D · sin red al renovar | Entrar, quitar red, esperar a que venza el token, ↻; restaurar red, ↻ | Error recuperable; conservar la sesión vigente en Keycloak | **Antes (fallo reproducido, 02:17):** «Tu sesión terminó. Vuelve a entrar.»: la app descartó la sesión aunque Keycloak seguía vigente. **Después (02:22–02:29):** «No se pudo renovar el acceso. Revisa la conexión y reintenta.» conservando «chofer uno i»; al restaurar la red, ↻ funcionó sin volver a escribir la contraseña |

### Corrección

`apps/mobile/lib/features/auth/mobile_auth_client.dart`, solo en `refresh()`:
ante `FlutterAppAuthPlatformException` se descartan los tokens únicamente si el
proveedor devolvió un error OAuth (`platformErrorDetails.error`, p. ej.
`invalid_grant`). Un fallo de red no trae ese código y la sesión en memoria se
conserva para reintentar. Otros fallos siguen descartándola. No se persisten
tokens ni contraseñas; sin cambios en `live_driver_screen.dart`, contrato, API,
dependencias ni Keycloak.

Regresiones en `apps/mobile/test/auth/mobile_auth_refresh_test.dart`: red caída
conserva la sesión y luego renueva; `invalid_grant` la borra; otros errores la
borran.

### Verificaciones (apps/mobile)

Ejecutadas en la computadora de la integrante sobre la rama con la corrección:

- `dart format --output=none --set-exit-if-changed lib test`: 57 archivos, 0 cambios.
- `flutter analyze`: «No issues found!».
- `flutter test`: «All tests passed!» (167 pruebas, incluidas las 3 nuevas).
- APK debug compilado e instalado con `flutter run` en el emulador para los
  casos manuales.

### Observaciones (solo se reportan)

- Sin red y con token todavía válido, la pantalla del recorrido muestra el texto
  técnico «ClientException with SocketException: Connection refused…». Proviene
  de `live_driver_screen.dart` (tarea 3); no se modificó.
- Tras cerrar la sesión en Keycloak, el token ya emitido sigue aceptado por la
  API hasta su caducidad (validación JWT sin estado); el bloqueo inmediato de un
  chofer se cubre con la desactivación del perfil (I3).

## I3 · Aceptar perfiles y desactivación de extremo a extremo · 2026-12-10

- Rama: `fix/3-i3-desactivacion` (sobre `fix/3-i2-expiracion`, PR #76). Base
  `origin/main` **4879acf**, que incluye el detalle del chofer y «Cambiar
  contraseña» (commit a36c001) y la migración 011.
- Entorno: igual que I2 (Windows, Docker con `tools/start_local.ps1`, panel con
  `tools/run_admin.ps1` en Chrome, APK debug en emulador Android API 36.1 con
  `adb reverse`). Chofer de prueba `chofer.i1` (ficticio); no se registran
  contraseñas, tokens ni el teléfono capturado.
- Tipo de evidencia: **prueba manual real** con el panel web, la API, Keycloak y
  PostgreSQL locales. No hubo cambios de código en este punto.

| Caso | Pasos | Esperado | Observado |
|---|---|---|---|
| 1 · Editar | Panel → Choferes → editar teléfono de «chofer uno i» | Cambio guardado | La lista muestra el teléfono nuevo |
| 2 · Asignación | Panel → Programación 2026-12-10 (ruta «avenida juarez», camión «RINO 1», «chofer uno i»); APK → ↻ | El chofer ve su recorrido | «2026-12-10 · Programado», ruta, camión, punto «Pendiente» y botón Iniciar (no se inició) |
| 3 · Desactivar con sesión abierta | Con el recorrido visible en el APK, panel → Desactivar → confirmar; APK → ↻; después Entrar con Keycloak | Bloqueo aun con el token anterior y sin nuevo acceso | Panel: «Inactivo». APK: «Tu cuenta no tiene acceso operativo. Contacta al administrador.» y vuelta a la pantalla de acceso (`/driver/assignment` rechazado con el JWT vigente). Keycloak: «Account is disabled, contact your administrator.» |
| 4 · Reactivar | Panel → Reactivar; APK → Entrar con la misma contraseña | Acceso y asignación restaurados | Panel: «Activo». APK: «chofer uno i · Chofer · cuenta activa» y el recorrido 2026-12-10 con Iniciar |
| 5 · Cambiar contraseña (nuevo) | Panel → detalle de «chofer uno i» → Cambiar contraseña; APK → salir y entrar con la nueva | Según spec 20, la contraseña entregada por el administrador debe cambiarse al entrar | La contraseña generada (20 caracteres) permitió entrar **directamente, sin «Update password»** |

### Hallazgos en el módulo de identidad (reportados en #3; no se cambiaron)

1. `POST /api/v1/drivers/{id}/reset-password` fija la contraseña con
   `temporary: false` (`keycloak_admin_client.dart`), así que el chofer no está
   obligado a cambiarla y el administrador la sigue conociendo. Spec 20 pide
   cambio obligatorio en el primer acceso para la contraseña entregada por el
   administrador. Propuesta: `temporary: true`, previa decisión de JB-GM.
2. El detalle muestra «Usuario: —» para choferes creados antes de la migración
   011 (`username` por defecto `''`, sin relleno de los registros existentes).
3. `reset-password` y el campo `username` de la respuesta no aparecen en
   `api/openapi.yaml`, que debe reflejar los endpoints implementados.

### Pendiente con la tarea 3

- Confirmar con alelylira1-bit que, con un recorrido **activo** (GPS publicando),
  desactivar al chofer detiene la operación en el APK; aquí se probó con el
  recorrido programado sin iniciar.

## Pendiente de la tarea 2

- I1 e I2 en teléfono físico con el host común de A3 (#50 ya fusionado).
- I3 con recorrido activo, junto con alelylira1-bit.
- Decisión de JB-GM sobre los hallazgos de «Cambiar contraseña» y `username`.
