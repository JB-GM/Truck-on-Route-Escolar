# Base de datos de administración · entrega 2a

Esta entrega añade `020_catalog.sql` y `021_services_points.sql` al aplicador
existente (`api/tool/migrate.dart`). No incorpora endpoints ni conecta la web:
`DEMO_ADMIN` conserva sus datos locales hasta integrar API y login web.

## Orden y compatibilidad

010 drivers → 020 trucks/routes/collection_points → 021 services/service_points
→ 030 current_positions (chofer B) → 050 comunicación. No renumerar ni modificar
migraciones aplicadas. La 030 pertenece a la tarea #4, no se duplica en este PR.

Campos y coordenadas corresponden a specs/02-contrato.md y a la consulta SQL
`public_routes_repository.dart`. Path es JSONB con pares `[longitud, latitud]`.
El servicio guarda su propio path; service_points tiene IDs propios, sin FK a los
puntos del catálogo. Una edición del catálogo no modifica estas copias.

## Garantías y trabajo posterior

SQL valida UUID/FK, tamaños, coordenadas, estados, revision, matrícula única sin
distinguir mayúsculas ni espacios extremos y secuencias positivas únicas por ruta/
servicio. Rechaza paths incompletos, fuera de rango o con vértices consecutivos
idénticos; permite una vuelta que regrese a un vértice anterior.

Los índices impiden reservas no canceladas del mismo recurso/día (también si está
completed) y dos servicios active/paused con el mismo recurso entre días.
Cancelar libera la reserva. Son restricciones concurrentes, no solo UI.

**No sustituyen las reglas de escritura de la API.** El siguiente paso de
administración es implementar controladores, servicios y repositorios protegidos
por `withUser` con rol `administrador`; probar 401/403 y mantener OpenAPI al día.
POST/PATCH de servicios debe bloquear y validar los recursos en una transacción,
rechazar inactivos y una nueva reserva scheduled si hay otro active/paused aunque
sea otro día. Debe copiar path/puntos atómicamente, validar distancia al trazado,
secuencias sin huecos y transiciones; traducir conflictos esperados a HTTP 409.
Los índices de ejecución no bloquean por sí solos un INSERT scheduled de otro día.
No usar estas tablas como autorización ni guardar contraseñas.

## Aplicación y pruebas

Seguir `api/migrations/README.md` para aplicar en el entorno de cada integrante.
El aplicador ordena los scripts y registra cada uno junto con su SQL en una
transacción. Reejecutarlo no aplica dos veces; no borrar tablas para actualizar.

Las pruebas `api/test/catalog/admin_database_test.dart` crean un esquema temporal
y lo eliminan. Ejecutar desde `api/` con TEST_DB_HOST, TEST_DB_PORT, TEST_DB_NAME,
TEST_DB_USER y TEST_DB_PASSWORD apuntando a una base **de pruebas**; sin
TEST_DB_HOST se omiten explícitamente. No publicar credenciales.

```powershell
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

Verificado el 2026-12-03 en un contenedor aislado PostgreSQL 17.12: formato y
análisis correctos; 144 pruebas aprobadas sin omisiones, incluidas las de los
otros módulos que normalmente se omiten sin PostgreSQL. Se comprobó además el
SQL real de 030 propuesto en #36 junto con 010/020/021/050, idempotencia y lectura
por los repositorios reales de rutas, posiciones, contacto y avisos. Esta prueba
adicional usó datos ficticios y se eliminó su esquema; no se alteró la base del
equipo. No implica que haya habido login web ni guardado HTTP desde Flutter.
