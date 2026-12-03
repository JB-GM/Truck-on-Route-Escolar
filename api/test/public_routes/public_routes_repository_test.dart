import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_route_presenter.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_repository.dart';

const routeA = '11111111-1111-4111-8111-111111111111';
const routeB = '22222222-2222-4222-8222-222222222222';
const routeC = '33333333-3333-4333-8333-333333333333';

void main() {
  group('recordFromRow', () {
    Map<String, dynamic> row({bool withPosition = true}) => {
      'route_id': routeA,
      'route_name': 'Ruta Centro',
      'service_id': 'svc',
      'status': 'active',
      'truck_label': 'Camión 1',
      'revision': 3,
      'path': [
        [-99.13, 19.43],
        [-99, 19],
      ],
      'position_latitude': withPosition ? 19.43 : null,
      'position_longitude': withPosition ? -99.128 : null,
      'position_recorded_at': withPosition
          ? DateTime.utc(2026, 12, 3, 18)
          : null,
      'position_progress': withPosition ? 0.25 : null,
      'points': [
        {
          'id': 'p1',
          'name': 'Mercado',
          'latitude': 19.43,
          'longitude': -99.12,
          'sequence': 1,
          'status': 'pending',
        },
      ],
    };

    test('convierte enteros JSON a double y lee la posición', () {
      final record = recordFromRow(row());
      expect(record.path.last, [-99.0, 19.0]);
      expect(record.revision, 3);
      expect(record.position!.progress, 0.25);
      expect(record.position!.recordedAt.isUtc, isTrue);
      expect(record.points.single.sequence, 1);
      expect(record.driverId, isNull);
    });

    test('sin posición', () {
      expect(recordFromRow(row(withPosition: false)).position, isNull);
    });
  });

  // Integración opcional contra PostgreSQL real. Se omite si no hay
  // TEST_DB_HOST (como en CI). Crea un esquema temporal con tablas mínimas
  // equivalentes a specs/03-datos.md, solo para esta prueba, y lo borra.
  final env = Platform.environment;
  final host = env['TEST_DB_HOST'];
  group('PublicRoutesRepository con PostgreSQL', () {
    late Connection connection;
    late PublicRoutesRepository repository;
    final schema = 'public_routes_it_${DateTime.now().microsecondsSinceEpoch}';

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
      for (final ddl in _testTables) {
        await connection.execute(ddl);
      }
      for (final dml in _testData) {
        await connection.execute(dml);
      }
      repository = PublicRoutesRepository(<T>(action) => action(connection));
    });

    tearDownAll(() async {
      await connection.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
      await connection.close();
    });

    test('lista solo active/paused con puntos ordenados', () async {
      final services = await repository.loadActiveServices();
      expect(services.map((s) => s.routeId), [routeA, routeB]);
      final a = services.first;
      expect(a.status, 'active');
      expect(a.truckLabel, 'Camión 1');
      expect(a.path, hasLength(3));
      expect(a.points.map((p) => p.sequence), [1, 2]);
      expect(a.position!.progress, closeTo(0.4, 1e-9));
      expect(services.last.status, 'paused');
      expect(services.last.position, isNull);
    });

    test('detalle por ruta y null si no hay recorrido', () async {
      final a = await repository.loadActiveServiceByRoute(routeA);
      expect(a!.serviceId, isNotEmpty);
      expect(await repository.loadActiveServiceByRoute(routeC), isNull);
    });

    test('el detalle público construido no contiene al chofer', () async {
      final a = await repository.loadActiveServiceByRoute(routeA);
      final body = buildPublicRouteDetail(a!, DateTime.utc(2026, 12, 3, 18));
      expect(body.toString(), isNot(contains('chofer-secreto')));
      expect(a.driverId, isNull);
    });
  }, skip: host == null ? 'Sin TEST_DB_HOST: integración omitida' : false);
}

const _testTables = [
  '''CREATE TABLE routes (
    id uuid PRIMARY KEY, name text NOT NULL, path jsonb NOT NULL,
    active boolean NOT NULL DEFAULT true)''',
  '''CREATE TABLE trucks (
    id uuid PRIMARY KEY, label text NOT NULL, plate text NOT NULL UNIQUE,
    active boolean NOT NULL DEFAULT true)''',
  '''CREATE TABLE services (
    id uuid PRIMARY KEY, route_id uuid NOT NULL REFERENCES routes(id),
    truck_id uuid NOT NULL REFERENCES trucks(id), driver_id text NOT NULL,
    service_date date NOT NULL, status text NOT NULL, path jsonb NOT NULL,
    revision integer NOT NULL DEFAULT 1)''',
  '''CREATE TABLE service_points (
    id uuid PRIMARY KEY, service_id uuid NOT NULL REFERENCES services(id),
    name text NOT NULL, latitude double precision NOT NULL,
    longitude double precision NOT NULL, sequence integer NOT NULL,
    status text NOT NULL, reason text)''',
  '''CREATE TABLE current_positions (
    service_id uuid PRIMARY KEY REFERENCES services(id),
    latitude double precision NOT NULL, longitude double precision NOT NULL,
    recorded_at timestamptz NOT NULL, progress double precision NOT NULL)''',
];

const _path = "'[[-99.13,19.43],[-99.127,19.43],[-99.127,19.431]]'::jsonb";

const _testData = [
  "INSERT INTO routes VALUES ('$routeA', 'Ruta Centro', $_path, true), "
      "('$routeB', 'Ruta Norte', $_path, true), "
      "('$routeC', 'Ruta Sur', $_path, true)",
  "INSERT INTO trucks VALUES "
      "('aaaaaaaa-0000-4000-8000-000000000001', 'Camión 1', 'ABC-1', true)",
  "INSERT INTO services VALUES "
      "('bbbbbbbb-0000-4000-8000-000000000001', '$routeA', "
      "'aaaaaaaa-0000-4000-8000-000000000001', 'chofer-secreto', "
      "'2026-12-03', 'active', $_path, 1), "
      "('bbbbbbbb-0000-4000-8000-000000000002', '$routeB', "
      "'aaaaaaaa-0000-4000-8000-000000000001', 'chofer-secreto', "
      "'2026-12-03', 'paused', $_path, 1), "
      "('bbbbbbbb-0000-4000-8000-000000000003', '$routeC', "
      "'aaaaaaaa-0000-4000-8000-000000000001', 'chofer-secreto', "
      "'2026-12-02', 'completed', $_path, 1)",
  "INSERT INTO service_points VALUES "
      "('cccccccc-0000-4000-8000-000000000002', "
      "'bbbbbbbb-0000-4000-8000-000000000001', 'Mercado', 19.431, -99.127, "
      "2, 'pending', null), "
      "('cccccccc-0000-4000-8000-000000000001', "
      "'bbbbbbbb-0000-4000-8000-000000000001', 'Escuela', 19.43, -99.129, "
      "1, 'skipped', 'motivo privado')",
  "INSERT INTO current_positions VALUES "
      "('bbbbbbbb-0000-4000-8000-000000000001', 19.43, -99.128, "
      "'2026-12-03T17:59:30Z', 0.4)",
];
