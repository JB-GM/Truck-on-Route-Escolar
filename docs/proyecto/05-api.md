# API REST

## Información general

| Campo | Valor |
|-------|-------|
| URL local | `http://localhost:8090` |
| Lenguaje | Dart 3.13.2 con Shelf |
| Contrato | `api/openapi.yaml` (servido en `/openapi.json`) |
| Autenticación | Bearer JWT (Keycloak) — salvo endpoints públicos |

## Endpoints por módulo

Lista tomada de `api/openapi.yaml`: 28 rutas y 34 operaciones. No hay endpoints
`DELETE`: camiones, rutas y choferes se desactivan (`active: false`) y los
recorridos se cancelan con `status: cancelled`.

### Sin autenticación (público)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/health` | Estado del proceso |
| GET | `/ready` | Conexión a PostgreSQL |
| GET | `/openapi.json` | Contrato OpenAPI |
| GET | `/api/v1/public/routes` | Rutas con recorrido activo o en pausa |
| GET | `/api/v1/public/routes/{id}` | Detalle público del recorrido de una ruta (puntos, posición, ETA) |
| GET | `/api/v1/public/notices` | Últimos 100 avisos |
| GET | `/api/v1/public/contact` | Contacto del municipio |

### Identidad (administrador, salvo `/me`)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/v1/me` | Perfil del usuario autenticado (administrador o chofer activo) |
| GET | `/api/v1/drivers` | Lista de choferes |
| POST | `/api/v1/drivers` | Crear chofer en Keycloak y PostgreSQL |
| PATCH | `/api/v1/drivers/{id}` | Editar o desactivar chofer |
| POST | `/api/v1/drivers/{id}/reset-password` | Generar contraseña temporal |

### Catálogo (administrador)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET/POST | `/api/v1/trucks` | Listar y registrar camiones |
| PATCH | `/api/v1/trucks/{id}` | Editar o desactivar camión |
| GET/POST | `/api/v1/routes` | Listar y crear rutas |
| GET/PATCH | `/api/v1/routes/{id}` | Consultar y editar ruta |

### Programación (administrador)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET/POST | `/api/v1/services` | Listar (por fecha) y programar recorridos |
| PATCH | `/api/v1/services/{id}` | Editar, cancelar o cambiar el tramo pendiente |

### Operación (chofer asignado; pausa y reanudación también administrador)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/v1/driver/assignment` | Asignación del día |
| POST | `/api/v1/services/{id}/start` | Iniciar recorrido |
| POST | `/api/v1/services/{id}/pause` | Pausar con motivo |
| POST | `/api/v1/services/{id}/resume` | Reanudar |
| POST | `/api/v1/services/{id}/complete` | Finalizar |
| PUT | `/api/v1/services/{id}/position` | Guardar la última posición GPS (sin historial) |
| PATCH | `/api/v1/services/{id}/points/{point_id}` | Marcar punto atendido u omitido |

### Comunicación
| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/api/v1/notices` | Publicar aviso por ruta (administrador) |
| PATCH | `/api/v1/contact` | Configurar contacto (administrador) |
| GET/POST | `/api/v1/services/{id}/messages` | Chat del recorrido: administrador ↔ chofer asignado |
| GET | `/api/v1/images/{id}` | Imagen privada del chat |

## Estructura del código

```
api/
├── bin/server.dart       # Punto de entrada, variables de entorno
├── lib/
│   ├── app.dart          # Pipeline de middleware y rutas
│   ├── server.dart       # Arranque del servidor
│   └── src/
│       ├── core/
│       │   ├── auth.dart          # Verificación JWT (Keycloak JWKS)
│       │   ├── cors.dart          # Middleware CORS multi-origen
│       │   ├── database.dart      # Conexión PostgreSQL y Database.write
│       │   ├── json_response.dart # Respuestas JSON y errores
│       │   └── migrations.dart    # Aplicación de migraciones
│       └── modules/
│           ├── catalog/       # Rutas, camiones
│           ├── communication/ # Avisos, chat, contacto
│           ├── eta/           # Cálculo de tiempo estimado
│           ├── identity/      # Choferes + Keycloak admin
│           ├── operations/    # Servicios activos, GPS, desvíos
│           └── public_routes/ # Endpoints públicos
├── migrations/           # SQL numerado (010_, 020_, etc.)
├── tool/                 # export_openapi.dart, migrate.dart, create_env.dart
└── test/                 # Pruebas unitarias e integración
```

## Seguridad

- JWT verificado en cada request contra JWKS de Keycloak (clave pública, sin secreto compartido).
- Módulos de negocio protegidos por middleware; los endpoints públicos están excluidos explícitamente.
- Escrituras transaccionales via `Database.write` para evitar condiciones de carrera.
- No se almacenan contraseñas de usuarios en la base de negocio.
- CORS restringido a orígenes autorizados (`WEB_ORIGIN`).
