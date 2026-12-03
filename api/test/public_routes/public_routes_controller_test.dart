import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_route_presenter.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_controller.dart';

const routeId = '11111111-1111-4111-8111-111111111111';
const otherId = '22222222-2222-4222-8222-222222222222';
final now = DateTime.utc(2026, 12, 3, 18);

PublicServiceRecord record({String id = routeId, String status = 'active'}) =>
    PublicServiceRecord(
      routeId: id,
      routeName: 'Ruta Centro',
      serviceId: '33333333-3333-4333-8333-333333333333',
      status: status,
      truckLabel: 'Camión 1',
      revision: 1,
      path: const [
        [0.0, 0.0],
        [0.01, 0.0],
      ],
      points: const [
        ServicePointRecord(
          id: '44444444-4444-4444-8444-444444444444',
          name: 'Mercado',
          latitude: 0,
          longitude: 0.008,
          sequence: 1,
          status: 'pending',
        ),
      ],
      position: ServicePositionRecord(
        latitude: 0,
        longitude: 0.004,
        recordedAt: now.subtract(const Duration(seconds: 20)),
        progress: 0.4,
      ),
      driverId: 'driver-secreto',
    );

void main() {
  late List<PublicServiceRecord> services;
  late Object? failWith;
  late PublicRoutesController controller;

  setUp(() {
    services = [record()];
    failWith = null;
    controller = PublicRoutesController(
      loadServices: () async {
        if (failWith != null) throw failWith!;
        return services;
      },
      loadServiceByRoute: (id) async {
        if (failWith != null) throw failWith!;
        for (final s in services) {
          if (s.routeId == id) return s;
        }
        return null;
      },
      clock: () => now,
    );
  });

  Future<Response?> get(String path, {String method = 'GET'}) =>
      controller.handle(Request(method, Uri.parse('http://localhost/$path')));

  Future<Map<String, Object?>> body(Response response) async =>
      jsonDecode(await response.readAsString()) as Map<String, Object?>;

  group('GET /api/v1/public/routes', () {
    test('200 con items, JSON y sin caché', () async {
      final response = (await get('api/v1/public/routes'))!;
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], contains('application/json'));
      expect(response.headers['cache-control'], 'no-store');
      final items = (await body(response))['items']! as List;
      expect(items.single, containsPair('id', routeId));
    });

    test('con coordenadas envía distance_m', () async {
      final response = (await get(
        'api/v1/public/routes?latitude=0.001&longitude=0.005',
      ))!;
      final items = (await body(response))['items']! as List;
      expect((items.single as Map)['distance_m'], greaterThan(100));
    });

    test('400 validation_error si las coordenadas no vienen juntas', () async {
      final response = (await get('api/v1/public/routes?latitude=19.4'))!;
      expect(response.statusCode, 400);
      expect((await body(response))['error'], {
        'code': 'validation_error',
        'message': 'latitude y longitude deben enviarse juntas',
      });
    });

    test('lista vacía es 200', () async {
      services = [];
      final response = (await get('api/v1/public/routes'))!;
      expect(response.statusCode, 200);
      expect(await body(response), {'items': []});
    });
  });

  group('GET /api/v1/public/routes/{id}', () {
    test('200 con detalle público sin datos del chofer', () async {
      final response = (await get('api/v1/public/routes/$routeId'))!;
      expect(response.statusCode, 200);
      final text = await response.readAsString();
      expect(jsonDecode(text), containsPair('id', routeId));
      expect(text, isNot(contains('driver')));
    });

    test('404 si la ruta no tiene recorrido o está finalizado', () async {
      expect((await get('api/v1/public/routes/$otherId'))!.statusCode, 404);
      services = [record(status: 'completed')];
      final response = (await get('api/v1/public/routes/$routeId'))!;
      expect(response.statusCode, 404);
      expect(((await body(response))['error']! as Map)['code'], 'not_found');
    });

    test('404 si el id no es UUID (no llega a la base)', () async {
      var called = false;
      controller = PublicRoutesController(
        loadServices: () async => services,
        loadServiceByRoute: (_) async {
          called = true;
          return null;
        },
      );
      expect((await get("api/v1/public/routes/1' OR 1=1"))!.statusCode, 404);
      expect(called, isFalse);
    });
  });

  test('503 dependency_unavailable sin exponer detalles internos', () async {
    failWith = Exception('password=secreto SELECT * FROM services');
    for (final path in [
      'api/v1/public/routes',
      'api/v1/public/routes/$routeId',
    ]) {
      final response = (await get(path))!;
      expect(response.statusCode, 503);
      final text = await response.readAsString();
      expect(text, contains('dependency_unavailable'));
      expect(text, isNot(contains('secreto')));
      expect(text, isNot(contains('SELECT')));
    }
  });

  test('no atiende otras rutas ni métodos', () async {
    expect(await get('health'), isNull);
    expect(await get('api/v1/routes'), isNull);
    expect(await get('api/v1/public/notices'), isNull);
    expect(await get('api/v1/public/routes/$routeId/extra'), isNull);
    expect(await get('api/v1/public/routes', method: 'POST'), isNull);
  });
}
