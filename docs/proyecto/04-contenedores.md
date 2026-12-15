# Contenedores Docker

## Servicios definidos en `compose.yaml`

### postgres
| Campo | Valor |
|-------|-------|
| Imagen | `postgres:17.12` |
| Puerto | `5432` (interno) |
| Base negocio | `truck` |
| Base auth | `keycloak` (creada por `infra/postgres/01-keycloak.sh`) |
| Volumen | `postgres_data` (persistente) |
| Health check | `pg_isready -U truck -d truck` cada 5 s |

### api
| Campo | Valor |
|-------|-------|
| Imagen | Construida desde `./api/Dockerfile` (también disponible en GHCR) |
| Puerto | `8090:8080` |
| Volumen | `chat_images:/data/images` |
| Depende de | `postgres` (healthy) |

Variables de entorno principales:
```
DB_HOST=postgres
DB_NAME=truck
KEYCLOAK_ISSUER=http://localhost:8091/realms/truck
KEYCLOAK_JWKS_URL=http://keycloak:8080/realms/truck/protocol/openid-connect/certs
WEB_ORIGIN=http://localhost:4200,...
KEYCLOAK_SERVICE_CLIENT_ID=truck-api-service
KEYCLOAK_SERVICE_CLIENT_SECRET=<secreto>
```

### keycloak
| Campo | Valor |
|-------|-------|
| Imagen | `quay.io/keycloak/keycloak:26.8.2` |
| Puerto | `8091:8080` |
| Modo local | `start-dev` (Quarkus augmentation en runtime) |
| Modo producción | `start` con `kc.sh build --db=postgres` pre-compilado |
| Realm importado | `infra/keycloak/truck-realm.json` |

### pgadmin
| Campo | Valor |
|-------|-------|
| Imagen | `dpage/pgadmin4:9.19` |
| Puerto | `5090:80` |
| Usuario | `admin@example.com` |
| Contraseña | `PGADMIN_PASSWORD` del `.env` |

## Volúmenes persistentes

| Volumen | Contenido |
|---------|-----------|
| `postgres_data` | Datos de PostgreSQL (negocio + auth) |
| `pgadmin_data` | Configuración de pgAdmin |
| `chat_images` | Imágenes enviadas en el chat |

> ⚠️ Nunca ejecutar `docker compose down -v` — elimina todos los datos locales.

## Comandos útiles

```powershell
# Arrancar todo
docker compose up -d

# Parar sin eliminar datos
docker compose stop

# Reanudar
docker compose start

# Ver logs de la API
docker compose logs -f api

# Ver estado
docker compose ps
```

## Red interna

Docker Compose crea una red `truck-on-route-escolar_default` donde los servicios se comunican por nombre de host:
- `postgres` → base de datos
- `keycloak` → autenticación interna
- `api` → servicio REST

Los clientes externos (Flutter web, Flutter Android) usan `localhost` con los puertos mapeados.
