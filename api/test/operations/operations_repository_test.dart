import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/migrations.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_models.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_repository.dart';
import 'package:truck_on_route_api/src/modules/operations/service_rules.dart';

// Integración opcional con PostgreSQL real: solo corre con TEST_DB_HOST.
// Aplica las migraciones reales en un esquema temporal que se elimina al
// terminar. Los datos son ficticios y se crean solo para la prueba.
void main() {
  final env = Platform.environment;
  final host = env['TEST_DB_HOST'];

  test('SQL de recorridos contra las migraciones 010–050', () async {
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
    final schema = 'operations_it_${DateTime.now().microsecondsSinceEpoch}';
    try {
      await connection.execute('CREATE SCHEMA $schema');
      await connection.execute('SET search_path TO $schema');
      await applyMigrations(
        connection,
        discoverMigrations(Directory('migrations')),
      );

      Future<String> insert(String sql) async =>
          (await connection.execute(sql)).single[0]! as String;

      final driverId = await insert(
        "INSERT INTO drivers (keycloak_id, name, phone) "
        "VALUES ('sub-prueba', 'Chofer de prueba', '0000000000') "
        'RETURNING id::text',
      );
      final truckId = await insert(
        "INSERT INTO trucks (label, plate) VALUES ('Camión de prueba', 'PRUEBA-1') "
        'RETURNING id::text',
      );
      const path = '[[-99.1, 19.4], [-99.1, 19.409]]';
      final routeId = await insert(
        "INSERT INTO routes (name, path) VALUES ('Ruta de prueba', '$path') "
        'RETURNING id::text',
      );
      final serviceId = await insert(
        'INSERT INTO services (route_id, truck_id, driver_id, service_date, path) '
        "VALUES ('$routeId', '$truckId', '$driverId', "
        "(now() AT TIME ZONE 'America/Mexico_City')::date, '$path') "
        'RETURNING id::text',
      );
      final pointA = await insert(
        'INSERT INTO service_points (service_id, name, latitude, longitude, sequence) '
        "VALUES ('$serviceId', 'Punto de prueba A', 19.402, -99.1, 1) "
        'RETURNING id::text',
      );
      final pointB = await insert(
        'INSERT INTO service_points (service_id, name, latitude, longitude, sequence) '
        "VALUES ('$serviceId', 'Punto de prueba B', 19.407, -99.1, 2) "
        'RETURNING id::text',
      );

      Future<T> withSession<T>(Future<T> Function(Session) action) =>
          action(connection);
      final repository = OperationsRepository(withSession);

      // Asignación del día: solo la del chofer, con trazado y puntos.
      final assignment = (await repository.findAssignment(driverId))!;
      expect(assignment.id, serviceId);
      expect(assignment.status, ServiceStatus.scheduled);
      expect(assignment.path, [
        [-99.1, 19.4],
        [-99.1, 19.409],
      ]);
      expect(assignment.points.map((p) => p.id), [pointA, pointB]);
      expect(assignment.position, isNull);
      expect(
        await repository.findAssignment('00000000-0000-4000-8000-000000000000'),
        isNull,
      );

      // Transición con aviso; repetirla no duplica el aviso.
      Future<int> notices() async =>
          (await connection.execute('SELECT count(*)::int FROM notices'))
                  .single[0]!
              as int;
      var changed = await repository.transition(
        serviceId: serviceId,
        from: ServiceStatus.scheduled,
        to: ServiceStatus.active,
        notice: 'El recorrido está en curso',
      );
      expect(changed, isTrue);
      changed = await repository.transition(
        serviceId: serviceId,
        from: ServiceStatus.scheduled,
        to: ServiceStatus.active,
        notice: 'El recorrido está en curso',
      );
      expect(changed, isFalse);
      expect(await notices(), 1);

      // Última posición: se sobrescribe solo con una más reciente.
      final t0 = DateTime.utc(2026, 12, 3, 12);
      PositionRecord at(DateTime time, double progress) => PositionRecord(
        latitude: 19.404,
        longitude: -99.1,
        recordedAt: time,
        progress: progress,
      );
      expect(await repository.savePosition(serviceId, at(t0, 0.4)), isTrue);
      expect(await repository.savePosition(serviceId, at(t0, 0.5)), isFalse);
      expect(
        await repository.savePosition(
          serviceId,
          at(t0.subtract(const Duration(minutes: 1)), 0.5),
        ),
        isFalse,
      );
      final later = t0.add(const Duration(minutes: 1));
      expect(await repository.savePosition(serviceId, at(later, 0.45)), isTrue);
      final saved = (await repository.findService(serviceId))!.position!;
      expect(saved.recordedAt, later);
      expect(saved.progress, 0.45);
      final rows = await connection.execute(
        'SELECT count(*)::int FROM current_positions',
      );
      expect(rows.single[0], 1);

      // En pausa no se guardan posiciones.
      await repository.transition(
        serviceId: serviceId,
        from: ServiceStatus.active,
        to: ServiceStatus.paused,
        notice: 'El recorrido está en pausa',
      );
      expect(
        await repository.savePosition(
          serviceId,
          at(later.add(const Duration(minutes: 1)), 0.5),
        ),
        isFalse,
      );

      // Puntos: atendido sin motivo, omitido con motivo, inexistente null.
      final attended = (await repository.updatePoint(
        serviceId: serviceId,
        pointId: pointA,
        status: PointStatus.attended,
      ))!;
      expect(attended.status, PointStatus.attended);
      final skipped = (await repository.updatePoint(
        serviceId: serviceId,
        pointId: pointB,
        status: PointStatus.skipped,
        reason: 'Calle cerrada',
      ))!;
      expect(skipped.reason, 'Calle cerrada');
      expect(
        await repository.updatePoint(
          serviceId: serviceId,
          pointId: '00000000-0000-4000-8000-000000000000',
          status: PointStatus.attended,
        ),
        isNull,
      );
      final reloaded = (await repository.findService(serviceId))!;
      expect(reloaded.status, ServiceStatus.paused);
      expect(reloaded.points.map((p) => p.status), [
        PointStatus.attended,
        PointStatus.skipped,
      ]);
    } finally {
      await connection.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
      await connection.close();
    }
  }, skip: host == null ? 'Sin TEST_DB_HOST: integración omitida' : false);
}
