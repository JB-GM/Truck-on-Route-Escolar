# Migraciones SQL

Scripts numerados que crean el esquema de negocio de la base `truck`
(specs/03-datos.md). Los aplica `api/tool/migrate.dart` en orden y registra
cada uno en la tabla técnica `schema_migrations`.

## Reglas

- Nombre: tres dígitos, guion bajo y descripción en minúsculas, por ejemplo
  `010_drivers.sql`. Un número repetido detiene el aplicador.
- Orden y responsables según spec 03: 010 chofer A, 020/021 administración,
  030 chofer B, 050 ciudadano B. Para cambios posteriores, usar el siguiente
  número libre y anunciarlo en el issue.
- No modificar una migración ya aplicada: añadir otra.
- Sin `BEGIN`/`COMMIT`: cada script se ejecuta dentro de una transacción
  junto con su registro. Si falla, no se aplica ni se registra.
- Sin contraseñas, cuentas de Keycloak ni datos reales.

## Aplicar (PowerShell, desde la raíz del repositorio)

Con `docker compose up -d` en marcha. Usa la imagen de Dart de la API, la red
de compose y el `.env` local; no publica el puerto de PostgreSQL:

```powershell
docker run --rm --network truck-on-route-escolar_default --env-file .env `
  -e DB_HOST=postgres -v "${PWD}\api:/app" -v /app/.dart_tool -w /app `
  dart:3.13.2-sdk sh -c "dart pub get --enforce-lockfile && dart run tool/migrate.dart"
```

Volver a ejecutarlo es seguro: muestra `Sin migraciones pendientes.`

Comprobar lo registrado:

```powershell
docker compose exec postgres psql -U truck -d truck -c "SELECT * FROM schema_migrations"
```

## Prueba de integración

`test/migrations/migrations_test.dart` incluye una prueba contra PostgreSQL
real que se omite sin `TEST_DB_HOST`. Usa un esquema temporal y lo elimina:

```powershell
docker run --rm --network truck-on-route-escolar_default --env-file .env `
  -e TEST_DB_HOST=postgres -v "${PWD}\api:/app" -v /app/.dart_tool -w /app `
  dart:3.13.2-sdk sh -c "dart pub get --enforce-lockfile && dart test test/migrations"
```
