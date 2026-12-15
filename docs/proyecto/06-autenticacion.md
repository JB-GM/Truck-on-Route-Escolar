# Autenticación con Keycloak

## Configuración del Realm

| Campo | Valor |
|-------|-------|
| Realm | `truck` |
| Versión | Keycloak 26.8.2 |
| Archivo | `infra/keycloak/truck-realm.json` |

## Clientes OAuth2

### truck-admin-web
| Campo | Valor |
|-------|-------|
| Protocolo | PKCE (Authorization Code + PKCE) |
| Redirect URIs | `http://localhost:4200/*`, `https://adorable-yeot-487979.netlify.app/*` |
| Web Origins | `http://localhost:4200`, `https://adorable-yeot-487979.netlify.app` |
| Access Type | Public (sin secreto) |

### truck-mobile
| Campo | Valor |
|-------|-------|
| Protocolo | PKCE (Authorization Code + PKCE) |
| Redirect URI | `com.tuescuela.truckonroute:/oauthredirect` |
| Scheme Android | `com.tuescuela.truckonroute` |
| Access Type | Public (sin secreto) |

### truck-api-service
| Campo | Valor |
|-------|-------|
| Uso | La API crea/edita choferes en Keycloak |
| Protocolo | Client Credentials |
| Secreto | `KEYCLOAK_SERVICE_CLIENT_SECRET` en `.env` |
| Rol | `kc-admin-api` (administración limitada) |

## Roles del Realm

| Rol | Usuario | Permisos |
|-----|---------|----------|
| `administrador` | Administradores municipales | Panel web completo |
| `chofer` | Choferes | App móvil, operación de rutas |
| `default-roles-truck` | Todos | Roles base |

## Flujo de acceso (PKCE)

```
1. App abre Keycloak en Chrome Custom Tab (móvil) o ventana (web)
2. Usuario ingresa credenciales
3. Keycloak emite Authorization Code
4. App intercepta redirect con el código
5. App intercambia código por JWT (access_token + refresh_token)
6. JWT se incluye en cada request a la API como Bearer token
7. API verifica la firma del JWT con JWKS de Keycloak (sin secreto compartido)
```

## Gestión de cuentas

- El **administrador** crea cuentas de choferes desde el panel web.
- Keycloak genera una contraseña temporal que el chofer debe cambiar en el primer login.
- No existe registro público — no hay forma de crear cuenta sin que el administrador lo haga.
- Las contraseñas no se almacenan en la base de negocio (solo en Keycloak).

## Variables de entorno relevantes

```env
KEYCLOAK_ISSUER=http://localhost:8091/realms/truck
KEYCLOAK_ADMIN_PASSWORD=<contraseña admin>
KEYCLOAK_SERVICE_CLIENT_ID=truck-api-service
KEYCLOAK_SERVICE_CLIENT_SECRET=<secreto>
KEYCLOAK_DB_PASSWORD=<contraseña DB keycloak>
```

> ⚠️ Nunca exponer `KEYCLOAK_SERVICE_CLIENT_SECRET` en el código ni en la app Flutter.
