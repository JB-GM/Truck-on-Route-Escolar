import '../../core/database.dart';
import '../operations/detour.dart';
import '../operations/service_rules.dart';
import 'catalog_repository.dart';
import 'catalog_validation.dart';

class CatalogService {
  CatalogService(this.database, {CatalogRepository? repository})
    : repository = repository ?? CatalogRepository();
  final Database database;
  final CatalogRepository repository;

  Future<Object> execute(
    String resource,
    String method,
    String? id,
    Map<String, dynamic> data, {
    String? day,
  }) async {
    if (id != null) id = uuid(id);
    if (method == 'GET') {
      return database.read((db) async {
        if (resource == 'routes' && id != null) {
          return repository.route(db, id);
        }
        if (id != null) missing();
        final items = switch (resource) {
          'trucks' => await repository.trucks(db),
          'routes' => await repository.routes(db),
          'services' => await repository.services(
            db,
            day == null ? null : date(day),
          ),
          _ => throw StateError('Recurso inválido'),
        };
        return {'items': items};
      });
    }
    final patch = method == 'PATCH';
    if (method != 'POST' && !patch ||
        patch && id == null ||
        !patch && id != null) {
      missing();
    }
    if (resource == 'trucks') {
      final values = truckData(data, patch: patch);
      return database.write((db) => repository.saveTruck(db, values, id: id));
    }
    if (resource == 'routes') {
      final values = routeData(data, patch: patch);
      return database.write((db) async {
        Map<String, dynamic> merged = values;
        if (patch) {
          final original = await repository.route(db, id!);
          final ids = {for (final p in original['points'] as List) p['id']};
          for (final p in (values['points'] ?? []) as List) {
            if (p['id'] != null && !ids.contains(p['id'])) {
              invalid('El punto no pertenece a esta ruta.');
            }
          }
          merged = {...original, ...values};
        }
        pointsOnPath(merged);
        return repository.saveRoute(db, merged, id: id);
      });
    }
    if (resource == 'services' && patch && data.containsKey('remaining_path')) {
      fields(data, {'remaining_path'}, required: {'remaining_path'});
      final path =
          routeData({'path': data['remaining_path']}, patch: true)['path']
              as List<List<double>>;
      return database.write((db) async {
        final original = await repository.service(db, id!);
        List<List<double>> pairs(Object raw) => [
          for (final v in raw as List)
            [for (final n in v as List) (n as num).toDouble()],
        ];
        final position = original['position'] as Map?;
        final result = applyDetour(
          status: ServiceStatus.parse(original['status']),
          path: pairs(original['path']),
          progress: (position?['progress'] as num?)?.toDouble() ?? 0,
          revision: original['revision'],
          remainingPath: path,
          pendingPoints: [
            for (final p in original['points'] as List)
              if (p['status'] == 'pending')
                [
                  (p['longitude'] as num).toDouble(),
                  (p['latitude'] as num).toDouble(),
                ],
          ],
          lastPosition: position == null
              ? null
              : [
                  (position['longitude'] as num).toDouble(),
                  (position['latitude'] as num).toDouble(),
                ],
        );
        return repository.detour(
          db,
          id!,
          result.path,
          result.progress,
          result.revision,
        );
      });
    }
    fields(
      data,
      patch
          ? {'truck_id', 'driver_id', 'service_date', 'status'}
          : {'route_id', 'truck_id', 'driver_id', 'service_date'},
      required: patch
          ? {}
          : {'route_id', 'truck_id', 'driver_id', 'service_date'},
    );
    if (data.containsKey('status') &&
        (data['status'] != 'cancelled' || data.length != 1)) {
      invalid('La cancelación usa solo status=cancelled.');
    }
    for (final key in ['route_id', 'truck_id', 'driver_id']) {
      if (data.containsKey(key)) data[key] = uuid(data[key]);
    }
    if (data.containsKey('service_date')) {
      data['service_date'] = date(data['service_date']);
    }
    return database.write((db) async {
      Map<String, dynamic>? original;
      if (patch) {
        original = await repository.service(db, id!);
        if ({'completed', 'cancelled'}.contains(original['status'])) {
          conflict('El recorrido ya terminó o fue cancelado.');
        }
        if (data['status'] == 'cancelled') return repository.cancel(db, id!);
        if (original['status'] != 'scheduled') {
          conflict('Solo puedes reasignar recorridos programados.');
        }
      }
      final merged = {...?original, ...data};
      for (final entry in {
        'routes': 'route_id',
        'trucks': 'truck_id',
        'drivers': 'driver_id',
      }.entries) {
        if (!await repository.active(
          db,
          entry.key,
          merged[entry.value] as String,
        )) {
          conflict('Selecciona ruta, camión y chofer existentes y activos.');
        }
      }
      if (await repository.reserved(db, merged, excluding: id)) {
        conflict(
          'La ruta, el camión o el chofer ya tienen una asignación incompatible.',
        );
      }
      return patch
          ? repository.updateService(db, id!, merged)
          : repository.createService(db, merged);
    });
  }
}
