import 'package:postgres/postgres.dart';

import '../identity/drivers_repository.dart' show WithSession;
import 'operations_models.dart';
import 'service_rules.dart';

/// Lectura y escritura de recorridos del chofer (tarea 3, spec 30).
///
/// Usa `services` y `service_points` (021, tarea 1), `current_positions`
/// (030, tarea 3) y `notices` (050, tarea 5). **Nombres de columnas de 021 a
/// confirmar** cuando se fusione esa migración. Mientras no existan las
/// tablas, las consultas fallan y el controlador responde 503.
class OperationsRepository {
  OperationsRepository(
    this._withSession, {
    this.timeZone = 'America/Mexico_City',
  });

  final WithSession _withSession;

  /// Zona del municipio para calcular el día del servicio (ESTANDARES.md).
  final String timeZone;

  static const _select = '''
SELECT
  s.id::text AS id,
  r.name AS route_name,
  t.label AS truck_label,
  s.route_id::text AS route_id,
  s.truck_id::text AS truck_id,
  s.driver_id::text AS driver_id,
  s.service_date::text AS service_date,
  s.status::text AS status,
  s.revision AS revision,
  s.path AS path,
  cp.latitude::float8 AS position_latitude,
  cp.longitude::float8 AS position_longitude,
  cp.recorded_at AS position_recorded_at,
  cp.progress::float8 AS position_progress,
  COALESCE(
    (
      SELECT jsonb_agg(
        jsonb_build_object(
          'id', sp.id::text,
          'name', sp.name,
          'latitude', sp.latitude::float8,
          'longitude', sp.longitude::float8,
          'sequence', sp.sequence,
          'status', sp.status::text,
          'reason', sp.reason
        )
        ORDER BY sp.sequence
      )
      FROM service_points sp
      WHERE sp.service_id = s.id
    ),
    '[]'::jsonb
  ) AS points
FROM services s
JOIN routes r ON r.id=s.route_id
JOIN trucks t ON t.id=s.truck_id
LEFT JOIN current_positions cp ON cp.service_id = s.id
''';

  /// Servicio no cancelado del chofer para el día local, o null.
  Future<ServiceRecord?> findAssignment(String driverId) =>
      _withSession((session) async {
        final rows = await session.execute(
          Sql.named(
            '$_select WHERE s.driver_id = @driver_id::uuid '
            'AND s.service_date = (now() AT TIME ZONE @tz)::date '
            "AND s.status::text <> 'cancelled' LIMIT 1",
          ),
          parameters: {'driver_id': driverId, 'tz': timeZone},
        );
        return rows.isEmpty ? null : serviceFromRow(rows.first.toColumnMap());
      });

  Future<ServiceRecord?> findService(String serviceId) =>
      _withSession((session) async {
        final rows = await session.execute(
          Sql.named('$_select WHERE s.id = @id::uuid'),
          parameters: {'id': serviceId},
        );
        return rows.isEmpty ? null : serviceFromRow(rows.first.toColumnMap());
      });

  /// Cambia el estado solo si sigue en [from] y publica el aviso en la misma
  /// sentencia (atómica). Devuelve false si otro proceso ya lo cambió, así un
  /// reintento no duplica el aviso.
  Future<bool> transition({
    required String serviceId,
    required ServiceStatus from,
    required ServiceStatus to,
    required String notice,
  }) => _withSession((session) async {
    final rows = await session.execute(
      Sql.named('''
WITH updated AS (
  UPDATE services SET status = @to
  WHERE id = @id::uuid AND status::text = @from
  RETURNING route_id
), published AS (
  INSERT INTO notices (route_id, message)
  SELECT route_id, @notice FROM updated
  RETURNING id
)
SELECT count(*)::int FROM updated
'''),
      parameters: {
        'id': serviceId,
        'from': from.name,
        'to': to.name,
        'notice': notice,
      },
    );
    return (rows.first[0]! as int) > 0;
  });

  /// Sobrescribe la última posición. Devuelve false si ya había una igual o
  /// más reciente, o si el servicio dejó de estar activo.
  Future<bool> savePosition(String serviceId, PositionRecord position) =>
      _withSession((session) async {
        final result = await session.execute(
          Sql.named('''
INSERT INTO current_positions
  (service_id, latitude, longitude, recorded_at, progress, updated_at)
SELECT s.id, @latitude, @longitude, @recorded_at, @progress, now()
FROM services s
WHERE s.id = @id::uuid AND s.status::text = 'active'
ON CONFLICT (service_id) DO UPDATE SET
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude,
  recorded_at = EXCLUDED.recorded_at,
  progress = EXCLUDED.progress,
  updated_at = now()
WHERE current_positions.recorded_at < EXCLUDED.recorded_at
'''),
          parameters: {
            'id': serviceId,
            'latitude': position.latitude,
            'longitude': position.longitude,
            'recorded_at': position.recordedAt.toUtc(),
            'progress': position.progress,
          },
        );
        return result.affectedRows > 0;
      });

  /// Actualiza la atención de un punto del servicio; null si no existe.
  Future<ServicePointRecord?> updatePoint({
    required String serviceId,
    required String pointId,
    required PointStatus status,
    String? reason,
  }) => _withSession((session) async {
    final rows = await session.execute(
      Sql.named('''
UPDATE service_points SET status = @status, reason = @reason
WHERE id = @point_id::uuid AND service_id = @service_id::uuid
RETURNING id::text, name, latitude::float8, longitude::float8, sequence,
  status::text, reason
'''),
      parameters: {
        'status': status.name,
        'reason': reason,
        'point_id': pointId,
        'service_id': serviceId,
      },
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ServicePointRecord(
      id: row[0]! as String,
      name: row[1]! as String,
      latitude: (row[2]! as num).toDouble(),
      longitude: (row[3]! as num).toDouble(),
      sequence: row[4]! as int,
      status: PointStatus.values.byName(row[5]! as String),
      reason: row[6] as String?,
    );
  });
}

/// Convierte una fila de la consulta en [ServiceRecord].
///
/// Expuesta para probar el mapeo sin base de datos.
ServiceRecord serviceFromRow(Map<String, dynamic> row) {
  final recordedAt = row['position_recorded_at'];
  return ServiceRecord(
    id: row['id'] as String,
    routeId: row['route_id'] as String,
    routeName: row['route_name'] as String?,
    truckLabel: row['truck_label'] as String?,
    truckId: row['truck_id'] as String,
    driverId: row['driver_id'] as String,
    serviceDate: row['service_date'] as String,
    status: ServiceStatus.parse(row['status'] as String),
    revision: row['revision'] as int,
    path: [
      for (final vertex in row['path'] as List)
        [
          ((vertex as List)[0] as num).toDouble(),
          (vertex[1] as num).toDouble(),
        ],
    ],
    points: [
      for (final point in row['points'] as List)
        ServicePointRecord(
          id: (point as Map)['id'] as String,
          name: point['name'] as String,
          latitude: (point['latitude'] as num).toDouble(),
          longitude: (point['longitude'] as num).toDouble(),
          sequence: point['sequence'] as int,
          status: PointStatus.values.byName(point['status'] as String),
          reason: point['reason'] as String?,
        ),
    ],
    position: recordedAt == null
        ? null
        : PositionRecord(
            latitude: (row['position_latitude'] as num).toDouble(),
            longitude: (row['position_longitude'] as num).toDouble(),
            recordedAt: (recordedAt as DateTime).toUtc(),
            progress: (row['position_progress'] as num).toDouble(),
          ),
  );
}
