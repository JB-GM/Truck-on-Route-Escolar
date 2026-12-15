# Base de Datos

## Motor

PostgreSQL 17.12 en Docker. Dos bases de datos en la misma instancia:

| Base | Usuario | Propósito |
|------|---------|-----------|
| `truck` | `truck` | Negocio (rutas, camiones, servicios, mensajes) |
| `keycloak` | `keycloak` | Autenticación (gestionada por Keycloak) |

## Migraciones

Las migraciones se aplican de forma numerada en orden. Nunca se editan después de aplicarse; para cambios se agrega una nueva migración.

| Archivo | Contenido |
|---------|-----------|
| `010_drivers.sql` | Tabla de choferes |
| `011_drivers_username.sql` | Username en choferes |
| `020_catalog.sql` | Rutas, camiones, puntos |
| `021_services_points.sql` | Puntos en servicios |
| `030_current_positions.sql` | Posiciones GPS actuales |
| `050_messages_notices_contact.sql` | Mensajes, avisos, contacto |

## Tablas principales (negocio)

### drivers
Registros de choferes vinculados a Keycloak. No almacena contraseñas.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador único |
| keycloak_id | UUID | ID del usuario en Keycloak |
| name | TEXT | Nombre completo |
| username | TEXT | Nombre de usuario |
| enabled | BOOL | Activo/inactivo |

### routes
Rutas de recolección con trazado geográfico.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| name | TEXT | Nombre de la ruta |
| path | JSONB | Coordenadas del trazado |
| points | JSONB | Puntos de parada |

### trucks
Vehículos del parque municipal.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| plate | TEXT | Placa |
| model | TEXT | Modelo del vehículo |

### services
Servicios programados (asignación chofer + camión + ruta + fecha).

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| route_id | UUID | FK → routes |
| truck_id | UUID | FK → trucks |
| driver_id | UUID | FK → drivers |
| scheduled_at | TIMESTAMPTZ | Fecha y hora programada |
| status | TEXT | scheduled/active/paused/completed/cancelled |

### current_positions
Posición GPS actual de cada chofer (una fila por chofer, se sobreescribe).

### messages
Chat privado admin ↔ chofer.

### notices
Avisos publicados por el municipio.

### contact
Información de contacto municipal (una fila única).

## Conexión desde pgAdmin

1. Abrir `http://localhost:5090`
2. Usuario: `admin@example.com` / Contraseña: `PGADMIN_PASSWORD` del `.env`
3. Registrar servidor:
   - Host: `postgres`
   - Puerto: `5432`
   - Base: `truck`
   - Usuario: `truck`
   - Contraseña: `POSTGRES_PASSWORD` del `.env`
