# Identidad y acceso · Tarea 2 (chofer A, issue #3)

Estado de lo implementado en la API. El login en las apps y la gestión de
choferes llegan en entregas posteriores.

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

## CORS (`api/lib/src/core/cors.dart`)

Solo para `WEB_ORIGIN`. Responde los preflight `OPTIONS` con 204; las
operaciones reales siguen verificando el JWT.

## Configuración (compose, sin secretos)

| Variable | Valor local | Uso |
|---|---|---|
| `KEYCLOAK_ISSUER` | `http://localhost:8091/realms/truck` | `iss` esperado; sin ella los endpoints privados no se registran |
| `KEYCLOAK_JWKS_URL` | `http://keycloak:8080/realms/truck/protocol/openid-connect/certs` | Claves públicas por la red interna |
| `WEB_ORIGIN` | `http://localhost:4200` | Origen permitido para CORS |

El issuer debe coincidir con la URL con la que el cliente obtiene el token.
Para un teléfono en la red local se fijará el hostname de Keycloak al
integrar el login (spec 20); hasta entonces el issuer local es `localhost`.

## Pruebas

`api/test/core/auth_test.dart`, `cors_test.dart` y `api/test/identity/`
firman tokens con claves RSA desechables (`test/support/test_keys.dart`) y
cubren: token ausente, manipulado, de otra clave, `alg: none`, expirado, sin
`exp`, audience e issuer incorrectos (401); rol sin permiso y rol en header
(403); `/me` de administrador y chofer, chofer desactivado o sin perfil (403)
y fallo de base (503).

Pendiente: prueba manual con un token real de Keycloak (requiere el login de
la entrega 3 o un usuario de prueba del realm).
