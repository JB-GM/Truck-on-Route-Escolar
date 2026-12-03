import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/migrations.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('migrations_test'));
  tearDown(() => temp.deleteSync(recursive: true));

  void write(String name, [String sql = 'SELECT 1;']) =>
      File('${temp.path}/$name').writeAsStringSync(sql);

  group('discoverMigrations', () {
    test('ordena por número e ignora archivos que no son .sql', () {
      write('050_messages.sql');
      write('010_drivers.sql');
      write('020_catalog.sql');
      write('README.md', '# notas');
      final versions = discoverMigrations(temp).map((m) => m.version);
      expect(versions, [
        '010_drivers.sql',
        '020_catalog.sql',
        '050_messages.sql',
      ]);
    });

    test('rechaza nombres que no siguen 000_descripcion.sql', () {
      write('10_drivers.sql');
      expect(
        () => discoverMigrations(temp),
        throwsA(isA<MigrationException>()),
      );
    });

    test('rechaza números repetidos', () {
      write('010_drivers.sql');
      write('010_otra.sql');
      expect(
        () => discoverMigrations(temp),
        throwsA(
          isA<MigrationException>().having(
            (e) => e.message,
            'message',
            contains('repetido'),
          ),
        ),
      );
    });

    test('falla si la carpeta no existe', () {
      expect(
        () => discoverMigrations(Directory('${temp.path}/no-existe')),
        throwsA(isA<MigrationException>()),
      );
    });
  });

  test('pendingMigrations omite las ya registradas y conserva el orden', () {
    write('010_drivers.sql');
    write('020_catalog.sql');
    write('030_positions.sql');
    final pending = pendingMigrations(discoverMigrations(temp), {
      '020_catalog.sql',
    });
    expect(pending.map((m) => m.version), [
      '010_drivers.sql',
      '030_positions.sql',
    ]);
  });

  test('010_drivers define el perfil sin contraseñas', () {
    final sql = File('migrations/010_drivers.sql').readAsStringSync();
    expect(sql, contains('CREATE TABLE drivers'));
    expect(sql, contains('keycloak_id text NOT NULL UNIQUE'));
    expect(sql.toLowerCase(), isNot(contains('password')));
  });

  // Integración opcional con PostgreSQL real: solo corre con TEST_DB_HOST.
  // Trabaja en un esquema temporal que se elimina al terminar.
  final env = Platform.environment;
  final host = env['TEST_DB_HOST'];
  test('aplica en orden, registra, revierte un fallo y no repite', () async {
    final connection = await Connection.open(
      Endpoint(
        host: host!,
        port: int.parse(env['TEST_DB_PORT'] ?? '5432'),
        database: env['TEST_DB_NAME'] ?? 'truck',
        username: env['TEST_DB_USER'] ?? 'truck',
        password: env['TEST_DB_PASSWORD'] ?? env['POSTGRES_PASSWORD'],
      ),
      settings: const ConnectionSettings(sslMode: SslMode.disable),
    );
    final schema = 'migrations_it_${DateTime.now().microsecondsSinceEpoch}';
    try {
      await connection.execute('CREATE SCHEMA $schema');
      await connection.execute('SET search_path TO $schema');
      write(
        '010_drivers.sql',
        File('migrations/010_drivers.sql').readAsStringSync(),
      );
      write('020_fails.sql', 'CREATE TABLE half_done (id int); SELECT 1 / 0;');

      await expectLater(
        applyMigrations(connection, discoverMigrations(temp)),
        throwsA(isA<MigrationException>()),
      );
      final registered = await connection.execute(
        'SELECT version FROM schema_migrations ORDER BY version',
      );
      expect(registered.map((r) => r[0]), ['010_drivers.sql']);
      final halfDone = await connection.execute(
        "SELECT to_regclass('$schema.half_done')",
      );
      expect(halfDone.single[0], isNull);

      await expectLater(
        connection.execute(
          "INSERT INTO drivers (keycloak_id, name, phone) VALUES ('', 'A', '1')",
        ),
        throwsA(isA<ServerException>()),
      );

      write('020_fails.sql', 'CREATE TABLE half_done (id int);');
      expect(await applyMigrations(connection, discoverMigrations(temp)), [
        '020_fails.sql',
      ]);
      expect(
        await applyMigrations(connection, discoverMigrations(temp)),
        isEmpty,
      );
    } finally {
      await connection.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
      await connection.close();
    }
  }, skip: host == null ? 'Sin TEST_DB_HOST: integración omitida' : false);
}
