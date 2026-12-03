# Truck on Route · proyecto escolar

Aplicación Flutter Android para ciudadanos y choferes, panel Flutter web para
administración, API Dart modular, PostgreSQL y Keycloak. Alcance: un municipio,
aproximadamente diez camiones. Sin registro ciudadano ni historial GPS.

La integración funcional está implementada; revisar la evidencia y los pendientes
reales en [Validación](docs/VALIDACION_INTEGRACION.md). Las demos visuales siguen
separadas por flags explícitos. No usarlas para presentar funciones conectadas.

## Antes de modificar

**Cada integrante comienza por [su plan de cierre y responsable](docs/PLAN_CIERRE_EQUIPO.md).**
La integración #47 ya está fusionada; trabajar sobre main actualizado.

Leer [Continuidad del equipo](docs/TEAM_HANDOFF.md), [Inicio para agentes](docs/INICIO_AGENTES.md),
[alcance](specs/01-alcance.md), [contrato](specs/02-contrato.md),
[estándares](docs/ESTANDARES.md) y [colaboración](CONTRIBUTING.md).
Solo JB-GM aprueba y fusiona PR. No trabajar directamente en main.

## Herramientas comunes

Flutter **3.47.2**, Dart **3.13.2**, Android SDK/JDK 17, Git, Docker Desktop con
contenedores Linux y Chrome. VS Code: extensiones Dart y Flutter. Mantener los
lockfiles; no ejecutar upgrades generales. PostgreSQL 17.12 y Keycloak 26.8.2
están fijados en Compose; pgAdmin se incluye para inspeccionar la base.

## Arranque local en Windows

Desde la raíz, con Docker Desktop iniciado:

```powershell
git clone https://github.com/JB-GM/Truck-on-Route-Escolar.git
cd Truck-on-Route-Escolar
.\tools\start_local.ps1
```

El comando crea `.env` si falta, arranca los servicios, aplica SQL numerado sin
borrar datos, configura el cliente de servicio Keycloak y crea la primera cuenta
administradora si no existe. Credenciales locales: `.local/ACCESS.txt` (ignorado).
No compartir `.env`, tokens, ACCESS.txt, volúmenes ni capturas de credenciales.

En otra terminal:

```powershell
.\tools\run_admin.ps1
```

Panel: http://localhost:4200. API: http://localhost:8090. Keycloak:
http://localhost:8091. pgAdmin: http://localhost:5090; correo `admin@example.com`,
contraseña `PGADMIN_PASSWORD` de `.env`. En pgAdmin registrar host `postgres`,
puerto 5432, base/usuario `truck`, contraseña `POSTGRES_PASSWORD` de `.env`.
Las cuentas de chofer se crean desde el panel; la contraseña temporal se muestra
una vez y debe cambiarse al iniciar sesión en Keycloak.

## Demostración con teléfonos y equipo

Todos deben utilizar **la misma IPv4 LAN del servidor** y la misma red. Por ejemplo,
sustituir `192.168.1.50` por la dirección real de la computadora con Docker:

```powershell
.\tools\start_local.ps1 -PublicHost 192.168.1.50
.\tools\run_admin.ps1 -PublicHost 192.168.1.50
# Otra terminal:
.\tools\build_mobile.ps1 -PublicHost 192.168.1.50
```

Una vez ejecutado `start_local.ps1 -PublicHost ...` en el servidor, `run_admin.ps1`
y `build_mobile.ps1` reutilizan ese host si omites el parámetro. Si indicas otro host
que contradice `.env`, se detienen antes de abrir/compilar. Para cambiar de red,
vuelve a ejecutar primero `start_local.ps1 -PublicHost NUEVA_IP`.
En otra computadora que solo compile el APK, indica `-PublicHost` del servidor;
no necesitas copiar `.env`. El panel se abre en la URL del servidor, puerto 4200.

Comprobar configuración y servicios sin mostrar secretos:

```powershell
.\tools\check_environment.ps1
# Desde otra clonación sin .env:
.\tools\check_environment.ps1 -PublicHost 192.168.14.51
```

Host y base acordados: [entorno de demostración](docs/ENTORNO_DEMO.md).
Prueba aislada de los scripts: `powershell -File tools/test_environment.ps1`.

La misma dirección debe aparecer en API_BASE_URL, KEYCLOAK_ISSUER y WEB_ORIGIN;
el issuer del token debe coincidir exactamente con la API. No usar localhost en
un teléfono: apunta al propio teléfono. Permitir acceso local a 8090, 8091 y 4200
en el firewall si la red lo bloquea. Mantener HTTP solo en el entorno escolar de
desarrollo; el APK generado es debug. No exponer estos contenedores a Internet.

APK: `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`.
Web: desde apps/admin ejecutar `flutter build web` con los mismos dart-define
que tools/run_admin.ps1; `dart run tool/serve.dart` sirve build/web y el callback
PKCE en el puerto 4200. Un hosting web debe redirigir /auth/callback a index.html.

Cada integrante puede usar Docker local para desarrollo independiente; para una
demostración conjunta móvil/web deben apuntar al mismo servidor y base de datos.
Clonar el repositorio no copia datos ni contenedores de otra computadora.

## Primer flujo

1. Admin entra; configura contacto municipal, crea chofer y camión.
2. Dibuja ruta y puntos, guarda y programa para el día actual.
3. Chofer entra desde el APK, cambia su contraseña temporal y ve la asignación.
4. Inicia; acepta GPS y mantiene la app en primer plano. Ciudadano abre Consulta
   ciudadana sin sesión, usa ubicación o búsqueda manual y selecciona un punto.
5. Probar pausa/reanudación, puntos atendidos/omitidos, mensajes e imagen.
6. Admin publica aviso o pausa por incidente y ajusta tramo pendiente.
7. Chofer finaliza; desaparece de rutas activas. Reiniciar Docker conserva DB e imágenes.

## Pruebas

```powershell
cd api
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
# Desde cada apps/admin y apps/mobile:
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Las integraciones PostgreSQL requieren TEST_DB_HOST/PORT/NAME/USER/PASSWORD;
usan esquemas aislados y los eliminan al terminar. GitHub Actions inicia una base
efímera y ejecuta también esas pruebas; sin TEST_DB_HOST se informan como omitidas.
Contrato HTTP implementado: [api/openapi.yaml](api/openapi.yaml), servido en
http://localhost:8090/openapi.json. Las migraciones no se editan después de aplicarse.

Para detener: `docker compose stop`. Para reiniciar: `docker compose start`.
No usar `docker compose down -v`: elimina los volúmenes y los datos locales.

Los artefactos de GitHub Actions usan la variable de repositorio `TRUCK_PUBLIC_HOST`;
si falta se compilan para la IP de ejemplo `192.168.1.50`. Para instalar en otra red,
compilar con tools/build_mobile.ps1 indicando la dirección real del servidor.
