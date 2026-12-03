import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:truck_on_route_api/src/core/migrations.dart';

/// Aplica las migraciones pendientes de `api/migrations/`.
///
/// Ejecutar desde `api/`: `dart run tool/migrate.dart [carpeta]`.
/// Usa DB_HOST, DB_PORT, DB_NAME y DB_USER (por defecto localhost, 5432,
/// truck y truck) y DB_PASSWORD o, si falta, POSTGRES_PASSWORD del .env.
/// Nunca imprime la contraseña.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final password = env['DB_PASSWORD'] ?? env['POSTGRES_PASSWORD'];
  if (password == null || password.isEmpty) {
    stderr.writeln('Falta DB_PASSWORD o POSTGRES_PASSWORD.');
    exitCode = 64;
    return;
  }
  final port = int.tryParse(env['DB_PORT'] ?? '5432');
  if (port == null) {
    stderr.writeln('DB_PORT debe ser un número.');
    exitCode = 64;
    return;
  }

  final List<MigrationFile> migrations;
  try {
    migrations = discoverMigrations(
      Directory(args.isNotEmpty ? args.first : 'migrations'),
    );
  } on MigrationException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
    return;
  }

  Connection? connection;
  try {
    connection = await Connection.open(
      Endpoint(
        host: env['DB_HOST'] ?? 'localhost',
        port: port,
        database: env['DB_NAME'] ?? 'truck',
        username: env['DB_USER'] ?? 'truck',
        password: password,
      ),
      settings: const ConnectionSettings(
        sslMode: SslMode.disable,
        connectTimeout: Duration(seconds: 5),
      ),
    );
    final applied = await applyMigrations(
      connection,
      migrations,
      log: stdout.writeln,
    );
    stdout.writeln(
      applied.isEmpty
          ? 'Sin migraciones pendientes.'
          : 'Migraciones aplicadas: ${applied.length}.',
    );
  } on MigrationException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on Exception catch (error) {
    stderr.writeln(
      'No se pudo conectar a PostgreSQL (${error.runtimeType}). '
      'Comprueba que Docker esté activo.',
    );
    exitCode = 1;
  } finally {
    await connection?.close();
  }
}
