import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/migrations.dart';

String uuid(int kind, int n) =>
    '${kind.toString().padLeft(8, '0')}-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  final env = Platform.environment;
  final host = env['TEST_DB_HOST'];
  final schema = 'admin_catalog_it_${DateTime.now().microsecondsSinceEpoch}';
  late Connection db;
  Future<Connection> connect() async {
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
    await connection.execute('SET search_path TO $schema');
    return connection;
  }

  Future<String> service({
    Session? session,
    int route = 1,
    int truck = 1,
    int driver = 1,
    String date = '2026-12-03',
    String status = 'scheduled',
  }) async {
    final result = await (session ?? db).execute(
      Sql.named('''
      INSERT INTO services (route_id, truck_id, driver_id, service_date, status, path)
      SELECT id, @truck::uuid, @driver::uuid, @date::date, @status, path
      FROM routes WHERE id = @route::uuid RETURNING id::text
    '''),
      parameters: {
        'route': uuid(1, route),
        'truck': uuid(2, truck),
        'driver': uuid(3, driver),
        'date': date,
        'status': status,
      },
    );
    return result.single[0]! as String;
  }

  group('catálogo y recorridos en PostgreSQL real', () {
    setUpAll(() async {
      db = await connect();
      await db.execute('CREATE SCHEMA $schema');
      await db.execute('SET search_path TO $schema');
      await applyMigrations(db, discoverMigrations(Directory('migrations')));
    });
    tearDownAll(() async {
      await db.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
      await db.close();
    });
    setUp(() async {
      await db.execute(
        'TRUNCATE drivers, trucks, routes, collection_points, services, service_points CASCADE',
      );
      for (var i = 1; i <= 2; i++) {
        await db.execute(
          Sql.named(
            'INSERT INTO drivers (id,keycloak_id,name,phone) VALUES (@id::uuid,@sub,@name,@phone)',
          ),
          parameters: {
            'id': uuid(3, i),
            'sub': 'demo-sub-$i',
            'name': 'Chofer ficticio $i',
            'phone': '0000000000',
          },
        );
        await db.execute(
          Sql.named(
            'INSERT INTO trucks (id,label,plate) VALUES (@id::uuid,@label,@plate)',
          ),
          parameters: {
            'id': uuid(2, i),
            'label': 'Camión ficticio $i',
            'plate': 'DEMO-00$i',
          },
        );
        await db.execute(
          Sql.named(
            "INSERT INTO routes (id,name,path) VALUES (@id::uuid,@name,'[[-99,19],[-99.001,19.001]]')",
          ),
          parameters: {'id': uuid(1, i), 'name': 'Ruta ficticia $i'},
        );
        await db.execute(
          Sql.named(
            'INSERT INTO collection_points (id,route_id,name,latitude,longitude,sequence) VALUES (@id::uuid,@route::uuid,@name,19,-99,1)',
          ),
          parameters: {
            'id': uuid(4, i),
            'route': uuid(1, i),
            'name': 'Punto ficticio $i',
          },
        );
      }
    });

    test(
      'aplicador registra todos los scripts y repetir no altera tablas',
      () async {
        final files = discoverMigrations(Directory('migrations'));
        expect(await applyMigrations(db, files), isEmpty);
        final registered = await db.execute(
          'SELECT version FROM schema_migrations ORDER BY version',
        );
        expect(
          registered.map((row) => row[0]),
          files.map((file) => file.version),
        );
        expect((await db.execute('SELECT count(*) FROM trucks')).single[0], 2);
      },
    );

    test('matrícula única ignora mayúsculas y espacios; nombres vacíos se rechazan', () async {
      await expectLater(
        db.execute(
          "INSERT INTO trucks (label,plate) VALUES ('Ejemplo',' demo-001 ')",
        ),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute("INSERT INTO trucks (label,plate) VALUES ('   ','NUEVA')"),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute(
          "INSERT INTO routes (name,path) VALUES ('','[[-99,19],[-99.1,19.1]]')",
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test(
      'path valida forma, límites y vértices distintos sin impedir vueltas',
      () async {
        for (final path in [
          'null',
          '{}',
          '[]',
          '[[0,0]]',
          '[[0,0],[0,0]]',
          '[[181,0],[0,0]]',
          '[[0,91],[0,0]]',
          '[[0,0],["a",0]]',
          '[[0,0],null]',
          '[[0,0],[1,1,1]]',
        ]) {
          final result = await db.execute(
            Sql.named('SELECT is_valid_route_path(@path::jsonb)'),
            parameters: {'path': path},
          );
          expect(result.single[0], false, reason: path);
          await expectLater(
            db.execute(
              Sql.named('UPDATE routes SET path=@path::jsonb'),
              parameters: {'path': path},
            ),
            throwsA(isA<ServerException>()),
          );
        }
        expect(
          (await db.execute(
            "SELECT is_valid_route_path('[[0,0],[1,1],[0,0]]')",
          )).single[0],
          true,
        );
        final oversized = '[${List.filled(2001, '[0,0]').join(',')}]';
        expect(
          (await db.execute(
            Sql.named('SELECT is_valid_route_path(@p::jsonb)'),
            parameters: {'p': oversized},
          )).single[0],
          false,
        );
      },
    );

    test('FK, coordenadas y secuencias inválidas se rechazan', () async {
      final id = await service();
      await expectLater(
        db.execute(
          Sql.named('UPDATE services SET driver_id=@id::uuid'),
          parameters: {'id': uuid(3, 99)},
        ),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute('UPDATE collection_points SET latitude=91'),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute('UPDATE collection_points SET sequence=0'),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute(
          Sql.named('DELETE FROM trucks WHERE id=@id::uuid'),
          parameters: {'id': uuid(2, 1)},
        ),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        db.execute(
          Sql.named(
            'INSERT INTO service_points (service_id,name,latitude,longitude,sequence) VALUES (@id::uuid,\'X\',0,181,1)',
          ),
          parameters: {'id': id},
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test('reservas por cada recurso; completed sigue reservando y cancelled libera', () async {
      final id = await service(status: 'completed');
      await expectLater(
        service(truck: 2, driver: 2),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        service(route: 2, driver: 2),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        service(route: 2, truck: 2),
        throwsA(isA<ServerException>()),
      );
      await db.execute(
        Sql.named("UPDATE services SET status='cancelled' WHERE id=@id::uuid"),
        parameters: {'id': id},
      );
      await service();
      expect((await db.execute('SELECT count(*) FROM services')).single[0], 2);
    });

    test(
      'active y paused no comparten recursos aunque tengan días diferentes',
      () async {
        await service(status: 'active');
        await expectLater(
          service(date: '2026-12-04', truck: 2, driver: 2, status: 'paused'),
          throwsA(isA<ServerException>()),
        );
        await expectLater(
          service(date: '2026-12-04', route: 2, driver: 2, status: 'active'),
          throwsA(isA<ServerException>()),
        );
        await expectLater(
          service(date: '2026-12-04', route: 2, truck: 2, status: 'paused'),
          throwsA(isA<ServerException>()),
        );
        await db.execute("UPDATE services SET status='completed'");
        await service(date: '2026-12-04', status: 'active');
      },
    );

    test(
      'dos conexiones concurrentes no reservan dos veces el mismo recurso/día',
      () async {
        final other = await connect();
        try {
          Future<bool> attempt(Session session) async {
            try {
              await service(session: session);
              return true;
            } on ServerException {
              return false;
            }
          }

          final outcomes = await Future.wait([attempt(db), attempt(other)]);
          expect(outcomes.where((success) => success).length, 1);
          expect(
            (await db.execute('SELECT count(*) FROM services')).single[0],
            1,
          );
        } finally {
          await other.close();
        }
      },
    );

    test(
      'copiar puntos genera IDs propios y cambiar catálogo no altera copia',
      () async {
        final id = await service();
        await db.execute(
          Sql.named('''
        INSERT INTO service_points (service_id,name,latitude,longitude,sequence)
        SELECT @id::uuid,name,latitude,longitude,sequence FROM collection_points WHERE route_id=@route::uuid
      '''),
          parameters: {'id': id, 'route': uuid(1, 1)},
        );
        final point = (await db.execute(
          'SELECT id::text, name FROM service_points',
        )).single;
        expect(point[0], isNot(uuid(4, 1)));
        await db.execute(
          "UPDATE routes SET path='[[-98,20],[-98.001,20.001]]', name='Modificada'",
        );
        await db.execute("UPDATE collection_points SET name='Modificado'");
        expect(
          (await db.execute("SELECT path->0->>0 FROM services")).single[0],
          '-99',
        );
        expect(
          (await db.execute('SELECT name FROM service_points')).single[0],
          'Punto ficticio 1',
        );
        await expectLater(
          db.execute("UPDATE service_points SET status='skipped'"),
          throwsA(isA<ServerException>()),
        );
        await db.execute(
          "UPDATE service_points SET status='skipped', reason='Incidente ficticio'",
        );
        await expectLater(
          db.execute("UPDATE service_points SET status='attended'"),
          throwsA(isA<ServerException>()),
        );
        await db.execute(
          "UPDATE service_points SET status='attended', reason=NULL",
        );
        await expectLater(
          db.execute('UPDATE services SET revision=0'),
          throwsA(isA<ServerException>()),
        );
      },
    );
  }, skip: host == null ? 'Sin TEST_DB_HOST: integración omitida' : false);
}
