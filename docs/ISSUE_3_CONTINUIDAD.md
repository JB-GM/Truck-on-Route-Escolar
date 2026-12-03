# Continuidad del issue #3 · Chofer A

JB-GM publica SDK, plugins y clientes de autenticación para desbloquear la integración. Esta colaboración no cierra el issue ni cambia su responsable.
La API de negocio se consume desde Flutter; no crear otro backend ni copiar sus
credenciales. Antes de integrar perfil, leer el OpenAPI implementado del backend.

## Preparado en esta entrega

- Versiones exactas y lockfiles de Flutter móvil/web; ver docs/ESTANDARES.md.
- Android: Internet, ubicación aproximada/precisa declaradas, callback de AppAuth
  `com.tuescuela.truckonroute:/oauthredirect`, minSdk al menos 24 por los plugins,
  sin permisos de ubicación background.
- Se quita taskAffinity vacío para el retorno de AppAuth, según su documentación.
- HTTP local permitido únicamente en manifiesto debug; el cliente móvil exige
  HTTPS por defecto y solo admite HTTP con opción explícita durante debug.
- MobileAuthClient: acceso, renovación y cierre mediante SDK, sesión solo en memoria,
  señales hasSession/isBusy y borrado local. No hay botón de login conectado todavía.
- WebPkceClient: Authorization Code + S256, verificación de estado y firma/claims
  del ID token mediante SDK, intento transitorio de 10 minutos y sesión en memoria.
  No usar Authenticator de openid_client_browser: su flujo predeterminado es implícito.
- Solo state/verifier/configuración transitorios van a sessionStorage durante el
  retorno; nunca access/refresh/id tokens ni secretos. Se borran al procesar retorno
  o limpiar sesión. Un callback vencido no puede intercambiar el código.
- Los códigos/estados de retorno se retiran de la URL; no se muestran tokens.
- tool/auth_sdk_probe.dart: entrada web técnica para compilar el transporte JS;
  no es el panel de administración ni autoriza operaciones del backend.

No se modifican los inicios de las apps, el dashboard ni sus modos demo. Instalar
geolocator/image_picker no solicita ubicación/cámara ni implementa esas funciones.
Los clientes SDK no deciden permisos de negocio: la API valida rol y pertenencia.

## Para tu compañera: trabajo que puede hacer sin SDK local

1. Leer spec 20 y esta guía. Añadir `docs/manual-acceso.md` con pasos de entrada,
   cambio de contraseña temporal en Keycloak, cancelación, sesión vencida y salida.
2. Redactar `docs/casos-acceso.md`: entradas y resultado esperado para credenciales
   incorrectas, rol equivocado, falta de conexión, 401/403 y perfil desactivado.
   Usar nombres ficticios; no pegar contraseñas, tokens ni capturas de cuentas reales.
3. Revisar textos y estados del prototipo: acceso pendiente, cargando, cancelado,
   error y sin asignación. Proponerlos en su PR sin cambiar contratos.
4. Revisar los resultados del PR en GitHub Actions y descargar el APK de debug en
   Artifacts para comprobar instalación/apertura. Eso no requiere Flutter en su PC.
   El APK actual no tiene aún el login enlazado: no dar esas pruebas por realizadas.

Puede editar documentación y fuentes desde GitHub o su editor, en su propia rama.
El workflow existente instala Flutter/Dart/JDK, analiza, prueba y genera APK/web
en GitHub Actions. Eso permite verificar PR sin SDK local, pero no ofrece hot reload
ni reemplaza la prueba visual en dispositivo. Para ejecutar localmente sí necesita
Flutter, Android SDK/JDK y dependencias descargadas.

## Siguientes cambios sencillos con los paquetes ya preparados

- Conectar botón móvil a MobileAuthClient.signIn; tratar
  FlutterAppAuthUserCancelledException como cancelación, no como contraseña incorrecta.
- Web: procesar completeRedirect al arrancar la vista autenticada; conectar botón
  a signIn y salida a signOut. No crear formulario propio de contraseñas.
- Deshabilitar acciones mientras isBusy y conservar el cliente a nivel de app.
  No destruir el cliente mientras atiende una operación; al cerrar sesión quitar
  datos privados de la UI, incluso si el proveedor no pudo cerrar su cookie.
- Consultar perfil y rol mediante contrato implementado de API, con Bearer, manejar
  401/403 y perfil desactivado. Un hasSession del SDK no autoriza administración.
- Maquetar perfil del chofer con sus datos y estado sin asignación; sin lógica GPS.
- Completar formularios de administración de perfiles usando la API existente,
  sin guardar contraseñas ni crear endpoints propios de registro.

Estos cambios no necesitan instalar bibliotecas nuevas, pero su compilación y
pruebas requieren SDK local o el CI de GitHub. Hacer un PR por cambio pequeño y
esperar aprobación explícita de JB-GM. No fusionar ni activar auto-merge.

## Configuración pública para la integración

KEYCLOAK_ISSUER se pasa con dart-define, sin barra final. No pasar secretos de
servicio, admin, API o contraseñas por dart-define; quedan solo en el .env del servidor.
Mantener exactamente cliente móvil truck-mobile y cliente web truck-admin-web.
No cambiar redirectUri móvil sin coordinar Gradle y Keycloak juntos.

Antes de probar, el coordinador debe fijar un issuer accesible desde web, teléfono
y API, y el servidor debe emitir ese mismo issuer. El localhost de un teléfono no
es la computadora. No mezclar issuers diferentes entre cliente y validación JWT.
Para desarrollo HTTP local, pasar ALLOW_INSECURE_DEV_AUTH=true explícitamente;
no usar esa opción en despliegues de producción. El cliente móvil la rechaza en release.

Web retorna a ORIGEN_DEL_PANEL/auth/callback. Configurar ese origen en el cliente
Keycloak (redirects y web origins) y en CORS de API. El servidor de Flutter soporta
recarga; el hosting final debe resolver /auth/callback hacia index.html. Configurar
también los retornos de logout: raíz del origen web y URI móvil registrada.
Modificar el JSON de un realm no actualiza automáticamente un realm ya importado:
revisar la instancia existente sin borrar cuentas/volúmenes para aplicar cambios.

Ejemplo móvil desde apps/mobile (sustituir IP_SERVIDOR por el host acordado):
```powershell
flutter run --dart-define=KEYCLOAK_ISSUER=http://IP_SERVIDOR:8091/realms/truck --dart-define=ALLOW_INSECURE_DEV_AUTH=true
```

La entrada técnica web se puede ejecutar contra un Keycloak preparado:
```powershell
flutter run -d chrome --web-port 4200 -t tool/auth_sdk_probe.dart --dart-define=KEYCLOAK_ISSUER=http://IP_SERVIDOR:8091/realms/truck --dart-define=ALLOW_INSECURE_DEV_AUTH=true
```
No ejecutarla con cuentas reales ni afirmar login completo por solo compilar.
El dominio auth.example.com usado en pruebas es ficticio; no se contacta desde tests.

## Verificación

Registrar en el PR resultados reales de formato, análisis, tests y builds. Los
tests SDK usan dobles; no prueban cuentas reales, permisos GPS, selección de fotos,
retorno de navegador Android ni login completo contra Keycloak. Quedan pendientes
prueba real en teléfono y verificación de la integración de pantallas/contrato API.

Referencias: [Flutter AppAuth](https://pub.dev/packages/flutter_appauth),
[openid_client](https://pub.dev/packages/openid_client),
[geolocator](https://pub.dev/packages/geolocator),
[image_picker](https://pub.dev/packages/image_picker).
