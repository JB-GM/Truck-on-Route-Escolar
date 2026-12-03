import 'package:postgres/postgres.dart';

import 'driver_profile.dart';

/// Ejecuta una acción con una sesión de PostgreSQL abierta.
typedef WithSession = Future<T> Function<T>(Future<T> Function(Session) action);

/// Lectura de la tabla `drivers` (migración 010_drivers.sql).
class DriversRepository {
  DriversRepository(this._withSession);

  final WithSession _withSession;

  Future<DriverProfile?> findByKeycloakId(String keycloakId) =>
      _withSession((session) async {
        final rows = await session.execute(
          Sql.named(
            'SELECT id::text, keycloak_id, name, phone, active '
            'FROM drivers WHERE keycloak_id = @keycloak_id',
          ),
          parameters: {'keycloak_id': keycloakId},
        );
        if (rows.isEmpty) return null;
        final row = rows.first;
        return DriverProfile(
          id: row[0]! as String,
          keycloakId: row[1]! as String,
          name: row[2]! as String,
          phone: row[3]! as String,
          active: row[4]! as bool,
        );
      });
}
