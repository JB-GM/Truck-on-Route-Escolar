import 'dart:convert';

import 'package:postgres/postgres.dart';

import 'catalog_validation.dart';

/// SQL del catálogo. Las escrituras reciben la Session de Database.write.
class CatalogRepository {
  Future<List<Map<String, dynamic>>> _many(
    Session db,
    String sql, [
    Map<String, Object?> parameters = const {},
  ]) async {
    final rows = await db.execute(Sql.named(sql), parameters: parameters);
    return [for (final row in rows) Map<String, dynamic>.from(row[0] as Map)];
  }

  Future<Map<String, dynamic>> _one(
    Session db,
    String sql, [
    Map<String, Object?> p = const {},
  ]) async {
    final rows = await _many(db, sql, p);
    if (rows.isEmpty) missing();
    return rows.single;
  }

  static const _trucks =
      "SELECT jsonb_build_object('id',id,'label',label,'plate',plate,'active',active) FROM trucks";
  static const _routes = '''SELECT jsonb_build_object('id',r.id,'name',r.name,'path',r.path,'active',r.active,
    'points',COALESCE((SELECT jsonb_agg(jsonb_build_object('id',p.id,'name',p.name,'latitude',p.latitude,
      'longitude',p.longitude,'sequence',p.sequence) ORDER BY p.sequence) FROM collection_points p WHERE p.route_id=r.id),'[]'::jsonb)) FROM routes r''';
  static const _services = '''SELECT jsonb_build_object('id',s.id,'route_id',s.route_id,'truck_id',s.truck_id,
    'route_name',(SELECT name FROM routes WHERE id=s.route_id),'truck_label',(SELECT label FROM trucks WHERE id=s.truck_id),'driver_id',s.driver_id,'service_date',to_char(s.service_date,'YYYY-MM-DD'),'status',s.status,'path',s.path,'revision',s.revision,
    'points',COALESCE((SELECT jsonb_agg(jsonb_build_object('id',p.id,'name',p.name,'latitude',p.latitude,'longitude',p.longitude,
      'sequence',p.sequence,'status',p.status,'reason',p.reason) ORDER BY p.sequence) FROM service_points p WHERE p.service_id=s.id),'[]'::jsonb),
    'position',(SELECT jsonb_build_object('latitude',c.latitude,'longitude',c.longitude,'recorded_at',
      to_char(c.recorded_at AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),'progress',c.progress)
      FROM current_positions c WHERE c.service_id=s.id)) FROM services s''';

  Future<List<Map<String, dynamic>>> trucks(Session db) =>
      _many(db, '$_trucks ORDER BY label,id');
  Future<Map<String, dynamic>> truck(Session db, String id) =>
      _one(db, '$_trucks WHERE id=@id::uuid', {'id': id});
  Future<Map<String, dynamic>> saveTruck(
    Session db,
    Map<String, dynamic> data, {
    String? id,
  }) async {
    if (id == null) {
      final rows = await db.execute(
        Sql.named(
          'INSERT INTO trucks (label,plate) VALUES (@label,@plate) RETURNING id::text',
        ),
        parameters: data,
      );
      id = rows.single[0] as String;
    } else {
      final merged = {...await truck(db, id), ...data};
      await db.execute(
        Sql.named(
          'UPDATE trucks SET label=@label,plate=@plate,active=@active WHERE id=@id::uuid',
        ),
        parameters: merged,
      );
    }
    return truck(db, id);
  }

  Future<List<Map<String, dynamic>>> routes(Session db) =>
      _many(db, '$_routes ORDER BY r.name,r.id');
  Future<Map<String, dynamic>> route(Session db, String id) =>
      _one(db, '$_routes WHERE r.id=@id::uuid', {'id': id});
  Future<Map<String, dynamic>> saveRoute(
    Session db,
    Map<String, dynamic> data, {
    String? id,
  }) async {
    final values = {
      'id': id,
      'name': data['name'],
      'path': jsonEncode(data['path']),
      'active': data['active'] ?? true,
    };
    if (id == null) {
      final rows = await db.execute(
        Sql.named(
          'INSERT INTO routes (name,path) VALUES (@name,@path::jsonb) RETURNING id::text',
        ),
        parameters: {'name': values['name'], 'path': values['path']},
      );
      id = rows.single[0] as String;
    } else {
      await db.execute(
        Sql.named(
          'UPDATE routes SET name=@name,path=@path::jsonb,active=@active WHERE id=@id::uuid',
        ),
        parameters: values,
      );
    }
    // Reemplazo atómico permite reordenar UNIQUE(route_id,sequence), preservando IDs.
    await db.execute(
      Sql.named('DELETE FROM collection_points WHERE route_id=@id::uuid'),
      parameters: {'id': id},
    );
    for (final point in data['points'] as List) {
      await db.execute(
        Sql.named(
          '''INSERT INTO collection_points (id,route_id,name,latitude,longitude,sequence)
        VALUES (COALESCE(@id::uuid,gen_random_uuid()),@route::uuid,@name,@latitude,@longitude,@sequence)''',
        ),
        parameters: {
          'id': point['id'],
          'route': id,
          'name': point['name'],
          'latitude': (point['latitude'] as num).toDouble(),
          'longitude': (point['longitude'] as num).toDouble(),
          'sequence': point['sequence'],
        },
      );
    }
    return route(db, id);
  }

  Future<List<Map<String, dynamic>>> services(Session db, String? day) => _many(
    db,
    "$_services WHERE s.service_date=COALESCE(@date::date,(now() AT TIME ZONE 'America/Mexico_City')::date) ORDER BY s.id",
    {'date': day},
  );
  Future<Map<String, dynamic>> service(Session db, String id) =>
      _one(db, '$_services WHERE s.id=@id::uuid', {'id': id});
  Future<bool> active(Session db, String table, String id) async {
    if (!{'routes', 'trucks', 'drivers'}.contains(table)) {
      throw ArgumentError('Tabla inválida');
    }
    final rows = await db.execute(
      Sql.named('SELECT active FROM $table WHERE id=@id::uuid'),
      parameters: {'id': id},
    );
    return rows.isNotEmpty && rows.single[0] == true;
  }

  Future<bool> reserved(
    Session db,
    Map<String, dynamic> data, {
    String? excluding,
  }) async {
    final rows = await db.execute(
      Sql.named('''SELECT id FROM services WHERE status<>'cancelled'
      AND (service_date=@service_date::date OR status IN ('active','paused'))
      AND (route_id=@route_id::uuid OR truck_id=@truck_id::uuid OR driver_id=@driver_id::uuid)
      AND (@excluding::uuid IS NULL OR id<>@excluding::uuid) LIMIT 1'''),
      parameters: {
        'route_id': data['route_id'],
        'truck_id': data['truck_id'],
        'driver_id': data['driver_id'],
        'service_date': data['service_date'],
        'excluding': excluding,
      },
    );
    return rows.isNotEmpty;
  }

  Future<Map<String, dynamic>> createService(
    Session db,
    Map<String, dynamic> data,
  ) async {
    final rows = await db.execute(
      Sql.named(
        '''INSERT INTO services (route_id,truck_id,driver_id,service_date,path)
      SELECT id,@truck_id::uuid,@driver_id::uuid,@service_date::date,path FROM routes WHERE id=@route_id::uuid RETURNING id::text''',
      ),
      parameters: data,
    );
    final id = rows.single[0] as String;
    await db.execute(
      Sql.named(
        '''INSERT INTO service_points (service_id,name,latitude,longitude,sequence)
      SELECT @id::uuid,name,latitude,longitude,sequence FROM collection_points WHERE route_id=@route::uuid ORDER BY sequence''',
      ),
      parameters: {'id': id, 'route': data['route_id']},
    );
    return service(db, id);
  }

  Future<Map<String, dynamic>> updateService(
    Session db,
    String id,
    Map<String, dynamic> data,
  ) async {
    await db.execute(
      Sql.named(
        'UPDATE services SET truck_id=@truck_id::uuid,driver_id=@driver_id::uuid,service_date=@service_date::date WHERE id=@id::uuid',
      ),
      parameters: {
        'truck_id': data['truck_id'],
        'driver_id': data['driver_id'],
        'service_date': data['service_date'],
        'id': id,
      },
    );
    return service(db, id);
  }

  Future<Map<String, dynamic>> cancel(Session db, String id) async {
    await db.execute(
      Sql.named("UPDATE services SET status='cancelled' WHERE id=@id::uuid"),
      parameters: {'id': id},
    );
    await db.execute(
      Sql.named(
        '''INSERT INTO notices (route_id,message,event_key)
      SELECT s.route_id,'Se canceló el recorrido de la ruta '||r.name||'.','service:'||s.id::text||':cancelled'
      FROM services s JOIN routes r ON r.id=s.route_id WHERE s.id=@id::uuid ON CONFLICT (event_key) DO NOTHING''',
      ),
      parameters: {'id': id},
    );
    return service(db, id);
  }

  Future<Map<String, dynamic>> detour(
    Session db,
    String id,
    List<List<double>> path,
    double progress,
    int revision,
  ) async {
    await db.execute(
      Sql.named(
        'UPDATE services SET path=@path::jsonb,revision=@revision WHERE id=@id::uuid',
      ),
      parameters: {'path': jsonEncode(path), 'revision': revision, 'id': id},
    );
    await db.execute(
      Sql.named(
        'UPDATE current_positions SET progress=@progress WHERE service_id=@id::uuid',
      ),
      parameters: {'progress': progress, 'id': id},
    );
    await db.execute(
      Sql.named(
        "INSERT INTO notices(route_id,message,event_key) SELECT route_id,'Se actualizó el tramo pendiente del recorrido.','service:'||id::text||':detour:'||revision::text FROM services WHERE id=@id::uuid ON CONFLICT(event_key) DO NOTHING",
      ),
      parameters: {'id': id},
    );
    return service(db, id);
  }
}
