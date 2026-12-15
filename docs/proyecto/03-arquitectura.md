# Arquitectura del Sistema

## Diagrama general

```
┌─────────────────────────────────────────────────┐
│                   CLIENTES                       │
│                                                  │
│  ┌──────────────┐    ┌──────────────────────┐   │
│  │  Flutter Web │    │   Flutter Android     │   │
│  │  (PWA Admin) │    │  (Chofer / Ciudadano) │   │
│  │  Netlify /   │    │   APK Release         │   │
│  │  localhost   │    │   adb reverse         │   │
│  └──────┬───────┘    └──────────┬────────────┘   │
└─────────│────────────────────────│────────────────┘
          │ HTTP + Bearer JWT       │ HTTP + Bearer JWT
          ▼                         ▼
┌─────────────────────────────────────────────────┐
│              DOCKER COMPOSE (local)              │
│                                                  │
│  ┌────────────────────────────────────────────┐ │
│  │    API Dart (Shelf) · Puerto 8090          │ │
│  │    Monolito modular: controladores HTTP,   │ │
│  │    servicios de negocio, repositorios      │ │
│  │    Verifica JWT contra Keycloak JWKS       │ │
│  └──────────────────┬─────────────────────────┘ │
│                     │                            │
│  ┌──────────────────▼─────────────────────────┐ │
│  │    PostgreSQL 17.12 · Puerto 5432          │ │
│  │    Base: truck (negocio)                   │ │
│  │    Base: keycloak (auth)                   │ │
│  └────────────────────────────────────────────┘ │
│                                                  │
│  ┌────────────────────────────────────────────┐ │
│  │    Keycloak 26.8.2 · Puerto 8091           │ │
│  │    Realm: truck                            │ │
│  │    Clientes: truck-admin-web, truck-mobile │ │
│  │    start-dev mode (local)                  │ │
│  └────────────────────────────────────────────┘ │
│                                                  │
│  ┌────────────────────────────────────────────┐ │
│  │    pgAdmin 4 · Puerto 5090                 │ │
│  │    Inspección visual de la base de datos   │ │
│  └────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────┘
```

## Patrón de arquitectura

**Monolito modular** — un único proceso Dart que agrupa los módulos por dominio:

```
api/lib/src/
├── core/           # Middleware: CORS, auth JWT, errores
├── modules/
│   ├── catalog/    # Rutas, camiones, puntos
│   ├── communication/  # Avisos, chat, contacto
│   ├── eta/        # ETA para ciudadano
│   ├── identity/   # Choferes (Keycloak admin)
│   ├── operations/ # Servicios activos, GPS
│   └── public_routes/  # Endpoints sin autenticación
└── persistence/    # Conexión PostgreSQL, migraciones
```

## Flujo de autenticación (PKCE)

```
Cliente Flutter ──► Keycloak (login form)
                         │
                         ▼ Authorization Code + PKCE
Cliente Flutter ◄── Código de autorización
         │
         ▼
Cliente Flutter ──► Keycloak (intercambio)
                         │
                         ▼ JWT (access_token)
Cliente Flutter ──► API Dart (Bearer JWT)
                         │
                         ▼ Verifica firma con JWKS
                    API responde datos
```

## Comunicación interna

- La API lee las claves públicas de Keycloak por la red interna de Docker:
  `http://keycloak:8080/realms/truck/protocol/openid-connect/certs`
- Los clientes Flutter acceden a Keycloak desde el exterior:
  `http://localhost:8091` (local) o URL pública (producción).

## Escrituras transaccionales

Todas las escrituras pasan por `Database.write` con bloqueo transaccional para evitar reservas simultáneas incompatibles (ej: dos servicios para el mismo camión en el mismo horario).
