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
| keycloak_id | TEXT | ID del usuario en Keycloak |
| name | TEXT | Nombre completo |
| phone | TEXT | Teléfono |
| username | TEXT | Nombre de usuario (`011_drivers_username.sql`) |
| active | BOOLEAN | Activo/inactivo |

### trucks
Vehículos del parque municipal.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| label | TEXT | Nombre del camión (hasta 60 caracteres) |
| plate | TEXT | Matrícula (hasta 20 caracteres) |
| active | BOOLEAN | Disponible para programar |

### routes
Rutas de recolección con trazado geográfico.

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| name | TEXT | Nombre de la ruta |
| path | JSONB | Coordenadas del trazado `[longitud, latitud]` |
| active | BOOLEAN | Disponible/desactivada |

### collection_points
Puntos de recolección de cada ruta: `route_id`, `name`, `latitude`,
`longitude` y `sequence` (orden en el recorrido).

### services
Recorridos programados (asignación chofer + camión + ruta + fecha).

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id | UUID | Identificador |
| route_id | UUID | FK → routes |
| truck_id | UUID | FK → trucks |
| driver_id | UUID | FK → drivers |
| service_date | DATE | Jornada del recorrido |
| status | TEXT | scheduled/active/paused/completed/cancelled |
| path | JSONB | Copia del trazado; cambia con los desvíos |
| revision | INTEGER | Versión del trazado tras cada cambio de tramo |

### service_points
Copia de los puntos para cada recorrido, con `status` (pendiente, atendido u
omitido) y `reason` cuando se omite.

### current_positions
Última posición y avance de cada recorrido: una fila por servicio
(`service_id`) que se sobrescribe. No hay historial GPS y durante la pausa no
se guardan posiciones.

### messages
Chat privado administrador ↔ chofer por recorrido (`service_id`): texto de
hasta 2000 caracteres y/o imagen (`image_path`, guardada en el volumen
`chat_images`).

### notices
Avisos por ruta (`route_id`), mensaje de hasta 500 caracteres.

### municipality_contact
Información de contacto municipal en una fila única: `name`, `email`,
`phone` y `whatsapp`.

## Conexión desde pgAdmin

1. Abrir `http://localhost:5090`
2. Usuario: `admin@example.com` / Contraseña: `PGADMIN_PASSWORD` del `.env`
3. Registrar servidor:
   - Host: `postgres`
   - Puerto: `5432`
   - Base: `truck`
   - Usuario: `truck`
   - Contraseña: `POSTGRES_PASSWORD` del `.env`
