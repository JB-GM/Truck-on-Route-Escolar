import 'dart:io';

import 'package:postgres/postgres.dart';

/// Script SQL numerado de `api/migrations/`, por ejemplo `010_drivers.sql`.
class MigrationFile {
  const MigrationFile({
    required this.number,
    required this.version,
    required this.path,
  });

  /// Número de orden de tres dígitos.
  final int number;

  /// Nombre del archivo; es el valor registrado en `schema_migrations`.
  final String version;

  final String path;
}

class MigrationException implements Exception {
  const MigrationException(this.message);

  final String message;

  @override
  String toString() => message;
}

final _namePattern = RegExp(r'^(\d{3})_[a-z0-9_]+\.sql$');

/// Lista los scripts `.sql` en orden numérico.
///
/// Falla con nombres inválidos o números repetidos para no aplicar
/// migraciones en un orden ambiguo. Ignora archivos que no son `.sql`.
List<MigrationFile> discoverMigrations(Directory directory) {
  if (!directory.existsSync()) {
    throw MigrationException('No existe la carpeta ${directory.path}');
  }
  final files = <MigrationFile>[];
  for (final entity in directory.listSync()) {
    if (entity is! File) continue;
    final name = entity.uri.pathSegments.last;
    if (!name.endsWith('.sql')) continue;
    final match = _namePattern.firstMatch(name);
    if (match == null) {
      throw MigrationException(
        'Nombre de migración inválido: $name (usar 010_descripcion.sql)',
      );
    }
    files.add(
      MigrationFile(
        number: int.parse(match.group(1)!),
        version: name,
        path: entity.path,
      ),
    );
  }
  files.sort((a, b) => a.number.compareTo(b.number));
  for (var i = 1; i < files.length; i++) {
    if (files[i].number == files[i - 1].number) {
      throw MigrationException(
        'Número de migración repetido: '
        '${files[i - 1].version} y ${files[i].version}',
      );
    }
  }
  return files;
}

/// Migraciones todavía no registradas, en el mismo orden recibido.
List<MigrationFile> pendingMigrations(
  List<MigrationFile> all,
  Set<String> applied,
) => [
  for (final migration in all)
    if (!applied.contains(migration.version)) migration,
];

/// Clave del bloqueo que evita dos aplicadores simultáneos.
const _lockKey = 7301003;

const _createRegistry = '''
CREATE TABLE IF NOT EXISTS schema_migrations (
  version text PRIMARY KEY,
  applied_at timestamptz NOT NULL DEFAULT now()
)''';

/// Aplica en orden las migraciones pendientes y devuelve sus nombres.
///
/// Cada script y su registro en `schema_migrations` se ejecutan en una
/// misma transacción: si el SQL falla, no queda nada aplicado ni
/// registrado y se detiene el proceso. Los scripts no deben incluir
/// `BEGIN` ni `COMMIT`.
Future<List<String>> applyMigrations(
  Connection connection,
  List<MigrationFile> migrations, {
  void Function(String message)? log,
}) async {
  await connection.execute('SELECT pg_advisory_lock($_lockKey)');
  try {
    await connection.execute(_createRegistry);
    final rows = await connection.execute(
      'SELECT version FROM schema_migrations',
    );
    final applied = {for (final row in rows) row[0]! as String};
    final appliedNow = <String>[];
    for (final migration in pendingMigrations(migrations, applied)) {
      final sql = await File(migration.path).readAsString();
      try {
        await connection.runTx((tx) async {
          await tx.execute(sql, queryMode: QueryMode.simple);
          await tx.execute(
            Sql.named(
              'INSERT INTO schema_migrations (version) VALUES (@version)',
            ),
            parameters: {'version': migration.version},
          );
        });
      } on PgException catch (error) {
        throw MigrationException(
          'Falló ${migration.version}: ${error.message}',
        );
      }
      log?.call('Aplicada ${migration.version}');
      appliedNow.add(migration.version);
    }
    return appliedNow;
  } finally {
    await connection.execute('SELECT pg_advisory_unlock($_lockKey)');
  }
}
