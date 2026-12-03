# Manual de acceso · Tarea 2 (chofer A, issue #3)

Cómo entran y salen el administrador y el chofer. El inicio de sesión siempre
es la pantalla de Keycloak (Authorization Code + PKCE): las apps no tienen
campos de usuario ni contraseña, no guardan contraseñas y conservan los
tokens solo en memoria. Al cerrar o recargar la app hay que iniciar sesión de
nuevo. No existe registro público: las cuentas de chofer las crea el
administrador (`POST /api/v1/drivers`).

## Panel administrador (web)

### Ejecutar en desarrollo local

Con `docker compose up -d` en marcha, desde `apps/admin`:

```powershell
flutter run -d chrome --web-port 4200 `
  --dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck `
  --dart-define=ALLOW_INSECURE_DEV_AUTH=true `
  --dart-define=API_BASE_URL=http://localhost:8090 `
  --dart-define=DEMO_ADMIN=true
```

- `KEYCLOAK_ISSUER` activa el login; sin él, el panel se abre en los modos de
  demostración de siempre.
- `ALLOW_INSECURE_DEV_AUTH=true` solo para HTTP local; nunca en un despliegue.
- El puerto 4200 coincide con `WEB_ORIGIN`: el cliente `truck-admin-web`
  acepta `http://localhost:4200/*` como retorno y la API permite ese origen
  en CORS.
- Ningún valor de `--dart-define` es secreto.

### Entrar

1. Abrir el panel y pulsar **Iniciar sesión**.
2. Keycloak muestra su formulario; escribir usuario y contraseña ahí.
3. Keycloak regresa a `/auth/callback`; el panel valida el retorno y consulta
   `GET /api/v1/me` con el token.
4. Con rol `administrador` aparece el panel con una barra superior que muestra
   el nombre y **Cerrar sesión**.

### Situaciones

| Situación | Qué ve el usuario |
|---|---|
| Cuenta con rol `chofer` u otro | **Acceso denegado** y botón para cerrar sesión |
| La API responde 403 (perfil desactivado) | **Acceso denegado** |
| Token vencido o inválido (401) | "Tu sesión venció. Inicia sesión de nuevo." |
| La API no responde | Mensaje de error con **Reintentar** (la sesión se conserva) |
| Retorno de Keycloak vencido, cancelado o alterado | "No se pudo completar el acceso…" y se limpia la sesión local |
| Falta configuración (`KEYCLOAK_ISSUER`) | Aviso de configuración, sin abrir el panel |

### Salir

**Cerrar sesión** borra la sesión local y abre el cierre de sesión de
Keycloak, que regresa a la raíz del panel. En Keycloak, el cliente
`truck-admin-web` necesita `http://localhost:4200/` (o `+`) en *Valid post
logout redirect URIs*; si falta, Keycloak muestra un aviso, pero la sesión
local ya quedó cerrada.

## App móvil (chofer)

Pendiente de la siguiente entrega: inicio con `MobileAuthClient`, cambio de
contraseña temporal en el primer ingreso, pantalla Cuenta y cierre de sesión.
