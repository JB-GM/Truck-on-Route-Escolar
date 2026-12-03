import 'package:postgres/postgres.dart';

import 'public_route_presenter.dart';

/// Ejecuta una acción con una sesión de PostgreSQL abierta.
typedef WithSession = Future<T> Function<T>(Future<T> Function(Session) action);

/// Lectura de recorridos active/paused para la consulta pública (spec 40).
///
/// Solo lee: no crea tablas (spec 40) ni selecciona columnas del chofer.
/// Usa las tablas de specs/03-datos.md, que crean otras tareas:
/// `routes`, `trucks`, `services`, `service_points` (020/021, tarea 1) y
/// `current_positions` (030, tarea 3). **Nombres de columnas a confirmar**
/// contra esas migraciones cuando se fusionen. Mientras no existan, la
/// consulta falla y el controlador responde 503 dependency_unavailable.
class PublicRoutesRepository {
  PublicRoutesRepository(this._withSession);

  final WithSession _withSession;

  static const _select = '''
SELECT
  r.id::text AS route_id,
  r.name AS route_name,
  s.id::text AS service_id,
  s.status::text AS status,
  t.label AS truck_label,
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
          'status', sp.status::text
        )
        ORDER BY sp.sequence
      )
      FROM service_points sp
      WHERE sp.service_id = s.id
    ),
    '[]'::jsonb
  ) AS points
FROM services s
JOIN routes r ON r.id = s.route_id
JOIN trucks t ON t.id = s.truck_id
LEFT JOIN current_positions cp ON cp.service_id = s.id
WHERE s.status IN ('active', 'paused')
''';

  /// Servicios active/paused con su ruta, puntos y última posición.
  Future<List<PublicServiceRecord>> loadActiveServices() => _withSession((
    session,
  ) async {
    final result = await session.execute(Sql.named('$_select ORDER BY r.name'));
    return [for (final row in result) recordFromRow(row.toColumnMap())];
  });

  /// Servicio active/paused más reciente de una ruta, o null.
  Future<PublicServiceRecord?> loadActiveServiceByRoute(String routeId) =>
      _withSession((session) async {
        final result = await session.execute(
          Sql.named(
            '$_select AND s.route_id = @route_id::uuid '
            'ORDER BY s.service_date DESC LIMIT 1',
          ),
          parameters: {'route_id': routeId},
        );
        return result.isEmpty
            ? null
            : recordFromRow(result.first.toColumnMap());
      });
}

/// Convierte una fila de la consulta en [PublicServiceRecord].
///
/// Expuesta para probar el mapeo sin base de datos.
PublicServiceRecord recordFromRow(Map<String, dynamic> row) {
  final recordedAt = row['position_recorded_at'];
  final position = recordedAt == null
      ? null
      : ServicePositionRecord(
          latitude: (row['position_latitude'] as num).toDouble(),
          longitude: (row['position_longitude'] as num).toDouble(),
          recordedAt: (recordedAt as DateTime).toUtc(),
          progress: (row['position_progress'] as num).toDouble(),
        );
  return PublicServiceRecord(
    routeId: row['route_id'] as String,
    routeName: row['route_name'] as String,
    serviceId: row['service_id'] as String,
    status: row['status'] as String,
    truckLabel: row['truck_label'] as String,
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
          status: point['status'] as String,
        ),
    ],
    position: position,
  );
}
