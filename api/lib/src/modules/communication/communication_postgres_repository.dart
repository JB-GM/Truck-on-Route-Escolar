import 'package:postgres/postgres.dart';

import 'communication_models.dart';
import 'communication_repository.dart';

/// Ejecuta una acción con una sesión de PostgreSQL abierta.
typedef CommunicationSession = Future<T> Function<T>(
  Future<T> Function(Session) action,
);

/// Lectura de contacto y avisos sobre las tablas de
/// `migrations/050_messages_notices_contact.sql`. Mientras la migración no se
/// aplique, la consulta falla y el controlador responde 503.
class PostgresCommunicationRepository implements CommunicationRepository {
  PostgresCommunicationRepository(this._withSession);

  final CommunicationSession _withSession;

  @override
  Future<MunicipalityContact?> findContact() => _withSession((session) async {
    final result = await session.execute(
      'SELECT name, email, phone, whatsapp FROM municipality_contact '
      'WHERE id LIMIT 1',
    );
    if (result.isEmpty) return null;
    final row = result.first.toColumnMap();
    return MunicipalityContact(
      name: row['name'] as String?,
      email: row['email'] as String?,
      phone: row['phone'] as String?,
      whatsapp: row['whatsapp'] as String?,
    );
  });

  @override
  Future<List<Notice>> listNotices({String? routeId, required int limit}) =>
      _withSession((session) async {
        const columns =
            'SELECT id::text AS id, route_id::text AS route_id, message, '
            'created_at FROM notices';
        const order = ' ORDER BY created_at DESC, id DESC LIMIT @limit';
        final result = routeId == null
            ? await session.execute(
                Sql.named('$columns$order'),
                parameters: {'limit': limit},
              )
            : await session.execute(
                Sql.named('$columns WHERE route_id = @route_id::uuid$order'),
                parameters: {'route_id': routeId, 'limit': limit},
              );
        return [for (final row in result) noticeFromRow(row.toColumnMap())];
      });
}

/// Convierte una fila de `notices`. Expuesta para probar sin base de datos.
Notice noticeFromRow(Map<String, dynamic> row) => Notice(
  id: row['id'] as String,
  routeId: row['route_id'] as String,
  message: row['message'] as String,
  createdAt: (row['created_at'] as DateTime).toUtc(),
);
