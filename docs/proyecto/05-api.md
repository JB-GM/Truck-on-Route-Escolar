# API REST

## Información general

| Campo | Valor |
|-------|-------|
| URL local | `http://localhost:8090` |
| Lenguaje | Dart 3.13.2 con Shelf |
| Contrato | `api/openapi.yaml` (servido en `/openapi.json`) |
| Autenticación | Bearer JWT (Keycloak) — salvo endpoints públicos |

## Endpoints por módulo

### Sin autenticación (público)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/health` | Estado del proceso |
| GET | `/ready` | Conexión a PostgreSQL |
| GET | `/openapi.json` | Contrato OpenAPI |
| GET | `/api/v1/public/routes` | Rutas activas (mapa ciudadano) |

### Identidad (admin)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/v1/me` | Perfil del usuario autenticado |
| GET | `/api/v1/drivers` | Lista de choferes |
| POST | `/api/v1/drivers` | Crear chofer (crea en Keycloak) |
| PATCH | `/api/v1/drivers/:id` | Editar chofer |
| DELETE | `/api/v1/drivers/:id` | Eliminar chofer |

### Catálogo (admin)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET/POST | `/api/v1/routes` | Rutas definidas |
| GET/PATCH/DELETE | `/api/v1/routes/:id` | Ruta específica |
| GET/POST | `/api/v1/trucks` | Camiones |
| GET/PATCH/DELETE | `/api/v1/trucks/:id` | Camión específico |

### Programación (admin)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET/POST | `/api/v1/services` | Servicios programados |
| GET/PATCH/DELETE | `/api/v1/services/:id` | Servicio específico |

### Operación (chofer)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/v1/driver/assignment` | Asignación del día |
| POST | `/api/v1/driver/services/:id/start` | Iniciar recorrido |
| POST | `/api/v1/driver/services/:id/pause` | Pausar recorrido |
| POST | `/api/v1/driver/services/:id/resume` | Reanudar recorrido |
| POST | `/api/v1/driver/services/:id/finish` | Finalizar recorrido |
| POST | `/api/v1/driver/position` | Reportar posición GPS |
| PATCH | `/api/v1/driver/services/:id/points/:pid` | Marcar punto |

### Mapa / ETA (ciudadano)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/v1/public/routes` | Rutas con servicio activo/pausa |

### Comunicación
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET/POST | `/api/v1/notices` | Avisos municipales |
| GET/POST | `/api/v1/chat/:driverId` | Mensajes admin↔chofer |
| GET/PATCH | `/api/v1/contact` | Información de contacto |

## Estructura del código

```
api/
├── bin/server.dart       # Punto de entrada, variables de entorno
├── lib/src/
│   ├── app.dart          # Pipeline de middleware y rutas
│   ├── config.dart       # Configuración centralizada
│   ├── core/
│   │   ├── cors.dart     # Middleware CORS multi-origen
│   │   ├── auth.dart     # Verificación JWT (Keycloak JWKS)
│   │   └── errors.dart   # Manejo de errores HTTP
│   └── modules/
│       ├── catalog/      # Rutas, camiones
│       ├── communication/ # Avisos, chat, contacto
│       ├── eta/          # Cálculo de tiempo estimado
│       ├── identity/     # Choferes + Keycloak admin
│       ├── operations/   # Servicios activos, GPS
│       └── public_routes/ # Endpoints públicos
├── migrations/           # SQL numerado (010_, 020_, etc.)
└── test/                 # Pruebas unitarias e integración
```

## Seguridad

- JWT verificado en cada request contra JWKS de Keycloak (clave pública, sin secreto compartido).
- Módulos de negocio protegidos por middleware; los endpoints públicos están excluidos explícitamente.
- Escrituras transaccionales via `Database.write` para evitar condiciones de carrera.
- No se almacenan contraseñas de usuarios en la base de negocio.
- CORS restringido a orígenes autorizados (`WEB_ORIGIN`).
