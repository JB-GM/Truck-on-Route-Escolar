import 'package:postgres/postgres.dart';

import 'driver_profile.dart';

/// Ejecuta una acción con una sesión de PostgreSQL abierta.
typedef WithSession = Future<T> Function<T>(Future<T> Function(Session) action);

/// Acceso a los perfiles de chofer que usa la gestión desde administración.
abstract interface class DriversStore {
  Future<List<DriverProfile>> list();

  Future<DriverProfile?> findById(String id);

  Future<DriverProfile> insert({
    required String keycloakId,
    required String username,
    required String name,
    required String phone,
  });

  /// Cambia solo los campos no nulos; null si el id no existe.
  Future<DriverProfile?> update(
    String id, {
    String? username,
    String? name,
    String? phone,
    bool? active,
  });
}

/// Tabla `drivers` (migración 010_drivers.sql), con SQL parametrizado.
class DriversRepository implements DriversStore {
  DriversRepository(this._withSession);

  final WithSession _withSession;

  static const _columns =
      'id::text, keycloak_id, username, name, phone, active';

  Future<DriverProfile?> findByKeycloakId(String keycloakId) =>
      _withSession((session) async {
        final rows = await session.execute(
          Sql.named(
            'SELECT $_columns FROM drivers WHERE keycloak_id = @keycloak_id',
          ),
          parameters: {'keycloak_id': keycloakId},
        );
        return rows.isEmpty ? null : _profile(rows.first);
      });

  @override
  Future<List<DriverProfile>> list() => _withSession((session) async {
    final rows = await session.execute(
      'SELECT $_columns FROM drivers ORDER BY name, id',
    );
    return [for (final row in rows) _profile(row)];
  });

  @override
  Future<DriverProfile?> findById(String id) => _withSession((session) async {
    final rows = await session.execute(
      Sql.named('SELECT $_columns FROM drivers WHERE id = @id::uuid'),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : _profile(rows.first);
  });

  @override
  Future<DriverProfile> insert({
    required String keycloakId,
    required String username,
    required String name,
    required String phone,
  }) => _withSession((session) async {
    final rows = await session.execute(
      Sql.named(
        'INSERT INTO drivers (keycloak_id, username, name, phone) '
        'VALUES (@keycloak_id, @username, @name, @phone) RETURNING $_columns',
      ),
      parameters: {
        'keycloak_id': keycloakId,
        'username': username,
        'name': name,
        'phone': phone,
      },
    );
    return _profile(rows.single);
  });

  @override
  Future<DriverProfile?> update(
    String id, {
    String? username,
    String? name,
    String? phone,
    bool? active,
  }) => _withSession((session) async {
    final rows = await session.execute(
      Sql.named(
        'UPDATE drivers SET '
        'username = COALESCE(@username::text, username), '
        'name = COALESCE(@name::text, name), '
        'phone = COALESCE(@phone::text, phone), '
        'active = COALESCE(@active::boolean, active) '
        'WHERE id = @id::uuid RETURNING $_columns',
      ),
      parameters: {
        'id': id,
        'username': username,
        'name': name,
        'phone': phone,
        'active': active,
      },
    );
    return rows.isEmpty ? null : _profile(rows.first);
  });

  static DriverProfile _profile(ResultRow row) => DriverProfile(
    id: row[0]! as String,
    keycloakId: row[1]! as String,
    username: row[2]! as String,
    name: row[3]! as String,
    phone: row[4]! as String,
    active: row[5]! as bool,
  );
}
