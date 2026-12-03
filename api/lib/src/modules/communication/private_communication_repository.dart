import 'package:postgres/postgres.dart';

class PrivateCommunicationRepository {
  Future<Map<String, dynamic>?> access(Session db, String id) async {
    final rows = await db.execute(
      Sql.named(
        'SELECT driver_id::text,status,route_id::text FROM services WHERE id=@id::uuid',
      ),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : rows.single.toColumnMap();
  }

  Future<bool> owns(Session db, String serviceId, String subject) async {
    final rows = await db.execute(
      Sql.named(
        'SELECT 1 FROM services s JOIN drivers d ON d.id=s.driver_id WHERE s.id=@id::uuid AND d.keycloak_id=@sub AND d.active',
      ),
      parameters: {'id': serviceId, 'sub': subject},
    );
    return rows.isNotEmpty;
  }

  static const selectMessage =
      "SELECT id::text, service_id::text, sender_id, text, CASE WHEN image_path IS NULL THEN NULL ELSE id::text END AS image_id, created_at FROM messages";
  Map<String, Object?> message(ResultRow row) {
    final m = row.toColumnMap();
    m['created_at'] = (m['created_at'] as DateTime).toUtc().toIso8601String();
    return m;
  }

  Future<List<Map<String, Object?>>> messages(
    Session db,
    String service,
  ) async {
    final rows = await db.execute(
      Sql.named(
        '$selectMessage WHERE service_id=@id::uuid ORDER BY created_at DESC,id DESC LIMIT 100',
      ),
      parameters: {'id': service},
    );
    return rows.reversed.map(message).toList();
  }

  Future<Map<String, dynamic>?> image(Session db, String id) async {
    final rows = await db.execute(
      Sql.named(
        'SELECT service_id::text,image_path FROM messages WHERE id=@id::uuid AND image_path IS NOT NULL',
      ),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : rows.single.toColumnMap();
  }

  Future<String> nextId(Session db) async =>
      (await db.execute('SELECT gen_random_uuid()::text')).single[0] as String;
  Future<Map<String, Object?>> insert(
    Session db, {
    required String id,
    required String service,
    required String sender,
    String? text,
    String? path,
  }) async {
    await db.execute(
      Sql.named(
        'INSERT INTO messages (id,service_id,sender_id,text,image_path) VALUES (@id::uuid,@service::uuid,@sender,@text,@path)',
      ),
      parameters: {
        'id': id,
        'service': service,
        'sender': sender,
        'text': text,
        'path': path,
      },
    );
    return message(
      (await db.execute(
        Sql.named('$selectMessage WHERE id=@id::uuid'),
        parameters: {'id': id},
      )).single,
    );
  }

  Future<Map<String, dynamic>> updateContact(
    Session db,
    Map<String, dynamic> data,
  ) async {
    await db.execute(
      'INSERT INTO municipality_contact (id) VALUES (true) ON CONFLICT DO NOTHING',
    );
    // Columnas validadas contra lista fija; los valores siempre parametrizados.
    await db.execute(
      Sql.named(
        'UPDATE municipality_contact SET ${data.keys.map((k) => '$k=@$k').join(',')}, updated_at=now() WHERE id',
      ),
      parameters: data,
    );
    return (await db.execute(
      'SELECT name,email,phone,whatsapp FROM municipality_contact WHERE id',
    )).single.toColumnMap();
  }

  Future<bool> routeExists(Session db, String id) async => (await db.execute(
    Sql.named('SELECT 1 FROM routes WHERE id=@id::uuid'),
    parameters: {'id': id},
  )).isNotEmpty;
  Future<Map<String, dynamic>> insertNotice(
    Session db,
    String id,
    String message,
  ) async {
    final row = (await db.execute(
      Sql.named(
        'INSERT INTO notices(route_id,message) VALUES (@id::uuid,@message) RETURNING id::text,route_id::text,message,created_at',
      ),
      parameters: {'id': id, 'message': message},
    )).single.toColumnMap();
    row['created_at'] = (row['created_at'] as DateTime)
        .toUtc()
        .toIso8601String();
    return row;
  }
}
