# Identidad y acceso · Tarea 2 (chofer A, issue #3)

Estado de lo implementado en la API. El login en las apps y la pantalla de
choferes en la web administradora llegan en entregas posteriores.

## Middleware JWT (`api/lib/src/core/auth.dart`)

`withUser(request, verifier, handler, anyOf: {...})` es el único punto de
verificación para endpoints privados; los módulos lo reutilizan.

- Firma RS256 con las claves públicas del JWKS de Keycloak (otro algoritmo
  o `alg: none` se rechaza).
- `iss` igual a `KEYCLOAK_ISSUER`, `aud` contiene `truck-api`, `exp` vigente
  (30 s de tolerancia) y `sub` presente.
- Roles solo de `realm_access.roles` del token firmado; nunca de headers,
  parámetros ni cuerpo.
- Sin token o token inválido: 401 `unauthorized`. Rol sin permiso: 403
  `forbidden`. Formato `{"error":{"code","message"}}`.

## `GET /api/v1/me`

Respuesta según specs/02-contrato.md: `{id, name, role, driver_id}`.

- `administrador`: `name` del token, `driver_id: null`.
- `chofer`: perfil de `drivers` (migración 010) buscado por `keycloak_id = sub`.
  Sin perfil o con `active = false` responde 403 aunque el token siga vigente.
- Fallo de base de datos: 503 `dependency_unavailable`, sin detalles internos.

## Operaciones del chofer (`identity/active_driver.dart`)

`withActiveDriver(request, verifier, loadDriver, handler)` exige rol
`chofer` y perfil activo en `drivers`. Los módulos de operación (recorridos,
posición, mensajes) lo usan para que un chofer desactivado reciba 403 aunque
su token siga vigente.

## Gestión de choferes (`/api/v1/drivers`, solo administrador)

- `GET /api/v1/drivers`: `{"items": [Driver]}`.
- `POST /api/v1/drivers` con `{username, name, phone}`:
  1. Valida campos (username 3–50 `[a-zA-Z0-9._-]`, name 1–100, phone 1–30;
     cualquier otro campo, incluida una contraseña, es 400).
  2. Genera una contraseña temporal de 20 caracteres con `Random.secure()`.
  3. Crea la cuenta en Keycloak con rol `chofer`, contraseña temporal y la
     acción obligatoria `UPDATE_PASSWORD` (cambio al primer login).
  4. Guarda el perfil en `drivers`.
  5. Responde 201 `{driver, temporary_password}` con `Cache-Control:
     no-store`. La web la muestra una sola vez; no se guarda ni se registra.
  - Username existente: 409 `conflict`.
  - Si falla el perfil, se elimina la cuenta recién creada en Keycloak.
- `PATCH /api/v1/drivers/{id}` con `name`, `phone` y/o `active`:
  `name` y `active` también se aplican a la cuenta de Keycloak (`active:
  false` la deshabilita). Si falla la base, se revierte el cambio en Keycloak.
- No existe DELETE: los choferes se desactivan.

### Reparación manual

Si la API registra `cuenta Keycloak <id> sin revertir` o `actualizada sin
perfil`, en la consola de Keycloak (realm `truck` > Users) buscar ese id y
eliminar la cuenta o devolverle el estado del perfil en `drivers`. El mensaje
nunca incluye contraseñas.

## CORS (`api/lib/src/core/cors.dart`)

Solo para `WEB_ORIGIN`. Responde los preflight `OPTIONS` con 204; las
operaciones reales siguen verificando el JWT.

## Configuración (compose, sin secretos)

| Variable | Valor local | Uso |
|---|---|---|
| `KEYCLOAK_ISSUER` | `http://localhost:8091/realms/truck` | `iss` esperado; sin ella los endpoints privados no se registran |
| `KEYCLOAK_JWKS_URL` | `http://keycloak:8080/realms/truck/protocol/openid-connect/certs` | Claves públicas por la red interna |
| `WEB_ORIGIN` | `http://localhost:4200` | Origen permitido para CORS |

| `KEYCLOAK_ADMIN_URL` | `http://keycloak:8080` | API de administración por la red interna |
| `KEYCLOAK_SERVICE_CLIENT_ID` | `truck-api-service` | Cliente confidencial de servicio |
| `KEYCLOAK_SERVICE_CLIENT_SECRET` | solo en `.env` | Sin él, `/api/v1/drivers` no se registra |

El issuer debe coincidir con la URL con la que el cliente obtiene el token.
Para un teléfono en la red local se fijará el hostname de Keycloak al
integrar el login (spec 20); hasta entonces el issuer local es `localhost`.

## Configurar Keycloak local (una vez por integrante)

Consola: `http://localhost:8091`, usuario `admin` y `KEYCLOAK_ADMIN_PASSWORD`
de tu `.env`. Esa cuenta del realm `master` es solo para configurar Keycloak.

1. **Primera cuenta administradora** (realm `truck` > Users > Create user):
   username propio, Email verified activado. En Credentials asigna una
   contraseña; en Role mapping > Assign role > Filter by realm roles, asigna
   `administrador`.
2. **Cliente de servicio** (realm `truck` > Clients > Create client):
   - Client ID `truck-api-service`, Client authentication **On**, solo
     **Service accounts roles** marcado (sin Standard flow ni Direct access).
   - Pestaña Service accounts roles > Assign role > Filter by clients:
     `realm-management` `manage-users`, `view-users` y `query-users`.
   - Pestaña Client scopes > Add client scope: `kc-admin-api` como **Default**
     (además de `basic` y `roles`). Sin él, Keycloak 26.8.2 responde 401 al
     crear usuarios por la API de administración.
   - Pestaña Credentials: copia el Client secret y agrégalo a tu `.env` como
     `KEYCLOAK_SERVICE_CLIENT_SECRET=...`. Nunca lo subas ni lo compartas.
3. `docker compose up -d --build` para que la API lea el secreto.

### Primer ingreso del chofer (verificado con Keycloak 26.8.2)

El perfil de usuario del realm exige email y apellido. Como `Driver` solo
tiene `name` y `phone`, en su primer ingreso el chofer completa esos datos y
cambia la contraseña temporal. Decisión pendiente del coordinador: mantenerlo
así, relajar el perfil de usuario del realm o ampliar el contrato.

### Prueba local sin login en las apps

Mientras no exista el login de la entrega 3, se puede obtener un token con un
cliente local temporal `truck-dev-cli` (público, solo Direct access grants y
mapper Audience `truck-api`). Es solo para desarrollo: no se versiona y se
elimina al terminar.

No se exportan usuarios ni secretos al repositorio; `infra/keycloak/
truck-realm.json` no cambia.

## Pruebas

`api/test/core/auth_test.dart`, `cors_test.dart` y `api/test/identity/`
firman tokens con claves RSA desechables (`test/support/test_keys.dart`) y
cubren: token ausente, manipulado, de otra clave, `alg: none`, expirado, sin
`exp`, audience e issuer incorrectos (401); rol sin permiso y rol en header
(403); `/me` de administrador y chofer, chofer desactivado o sin perfil (403)
y fallo de base (503).

`drivers_service_test.dart`, `drivers_controller_test.dart`,
`keycloak_admin_client_test.dart` (contra un Keycloak HTTP falso local) y
`active_driver_test.dart` cubren creación, validaciones, 409, reversión ante
fallos, desactivación, 401/403 y que la contraseña no aparece en listados ni
logs.

Verificado contra Keycloak 26.8.2 local: `/me` de administrador y chofer con
tokens reales, `POST /drivers` (201, `no-store`, contraseña de 20 caracteres),
primer ingreso del chofer y 403 en `/me` con su token vigente después de
desactivarlo. Pendiente: login desde las apps (entrega 3).
