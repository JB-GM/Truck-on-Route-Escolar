import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_postgres_repository.dart';

const routeA = '11111111-1111-4111-8111-111111111111';
const routeB = '22222222-2222-4222-8222-222222222222';

void main() {
  test('noticeFromRow lee la fila y deja la fecha en UTC', () {
    final notice = noticeFromRow({
      'id': 'n1',
      'route_id': routeA,
      'message': 'Inició el recorrido.',
      'created_at': DateTime.utc(2026, 12, 3, 14),
    });
    expect(notice.routeId, routeA);
    expect(notice.createdAt.isUtc, isTrue);
  });

  // Integración opcional contra PostgreSQL real. Se omite si no hay
  // TEST_DB_HOST (como en CI). Crea un esquema temporal con `routes` y
  // `services` mínimas, aplica la migración 050 real y lo borra al terminar.
  final env = Platform.environment;
  final host = env['TEST_DB_HOST'];
  group('PostgresCommunicationRepository con PostgreSQL', () {
    late Connection connection;
    late PostgresCommunicationRepository repository;
    final schema = 'communication_it_${DateTime.now().microsecondsSinceEpoch}';

    setUpAll(() async {
      connection = await Connection.open(
        Endpoint(
          host: host!,
          port: int.parse(env['TEST_DB_PORT'] ?? '5432'),
          database: env['TEST_DB_NAME'] ?? 'truck',
          username: env['TEST_DB_USER'] ?? 'truck',
          password: env['TEST_DB_PASSWORD'],
        ),
        settings: const ConnectionSettings(sslMode: SslMode.disable),
      );
      await connection.execute('CREATE SCHEMA $schema');
      await connection.execute('SET search_path TO $schema');
      await connection.execute('CREATE TABLE routes (id uuid PRIMARY KEY)');
      await connection.execute('CREATE TABLE services (id uuid PRIMARY KEY)');
      final migration = File('migrations/050_messages_notices_contact.sql')
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('--'));
      for (final statement in migration.join('\n').split(';')) {
        if (statement.trim().isNotEmpty) await connection.execute(statement);
      }
      await connection.execute(
        "INSERT INTO routes VALUES ('$routeA'), ('$routeB')",
      );
      repository = PostgresCommunicationRepository(
        <T>(action) => action(connection),
      );
    });

    tearDownAll(() async {
      await connection.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
      await connection.close();
    });

    test('sin registro de contacto devuelve null', () async {
      expect(await repository.findContact(), isNull);
    });

    test('lee el contacto y rechaza un segundo registro', () async {
      await connection.execute(
        "INSERT INTO municipality_contact (email, whatsapp) "
        "VALUES ('contacto@example.com', '+525500000000')",
      );
      final contact = await repository.findContact();
      expect(contact!.email, 'contacto@example.com');
      expect(contact.name, isNull);
      expect(
        () => connection.execute(
          "INSERT INTO municipality_contact (name) VALUES ('Otro')",
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test(
      'lista avisos recientes, filtra por ruta y respeta el límite',
      () async {
        await connection.execute(
          "INSERT INTO notices (route_id, message, created_at) VALUES "
          "('$routeA', 'Antiguo', '2026-12-03T10:00:00Z'), "
          "('$routeA', 'Reciente', '2026-12-03T12:00:00Z'), "
          "('$routeB', 'Otra ruta', '2026-12-03T11:00:00Z')",
        );
        final all = await repository.listNotices(limit: 100);
        expect(all.map((n) => n.message), ['Reciente', 'Otra ruta', 'Antiguo']);
        final routeOnly = await repository.listNotices(
          routeId: routeA,
          limit: 1,
        );
        expect(routeOnly.single.message, 'Reciente');
      },
    );

    test('la migración rechaza mensajes vacíos y rutas absolutas', () async {
      const service = '33333333-3333-4333-8333-333333333333';
      await connection.execute("INSERT INTO services VALUES ('$service')");
      expect(
        () => connection.execute(
          "INSERT INTO messages (service_id, sender_id) "
          "VALUES ('$service', 'sub')",
        ),
        throwsA(isA<ServerException>()),
      );
      expect(
        () => connection.execute(
          "INSERT INTO messages (service_id, sender_id, image_path) "
          "VALUES ('$service', 'sub', '/etc/passwd')",
        ),
        throwsA(isA<ServerException>()),
      );
    });
  }, skip: host == null ? 'Sin TEST_DB_HOST: integración omitida' : false);
}
