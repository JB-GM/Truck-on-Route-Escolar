import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/demo_public_routes.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_route_models.dart';

final t0 = DateTime.utc(2026, 12, 2, 18);

PublicRouteSummary summary(String id, {String status = 'active'}) =>
    PublicRouteSummary.fromJson({
      'id': id,
      'name': 'Ruta $id',
      'distance_m': null,
      'service': {'id': 's-$id', 'status': status, 'truck_label': 'C-$id'},
    });

PublicRouteDetail detail(
  String id, {
  String status = 'active',
  bool withPosition = true,
  bool stale = false,
  DateTime? recordedAt,
  int? eta = 5,
}) => PublicRouteDetail.fromJson({
  'id': id,
  'name': 'Ruta $id',
  'path': const [
    [-99.13, 19.43],
    [-99.12, 19.43],
  ],
  'points': const [
    {
      'id': 'p1',
      'name': 'Punto',
      'latitude': 19.43,
      'longitude': -99.125,
      'sequence': 1,
    },
  ],
  'service': {
    'id': 's-$id',
    'status': status,
    'truck_label': 'C-$id',
    'revision': 1,
    'position': withPosition
        ? {
            'latitude': 19.43,
            'longitude': -99.128,
            'recorded_at': (recordedAt ?? t0).toIso8601String(),
            'progress': 0.2,
          }
        : null,
    'stale': stale,
    'eta_by_point': [
      {'point_id': 'p1', 'eta_minutes': eta},
    ],
  },
});

/// API ficticia controlable para las pruebas.
class FakeApi {
  List<PublicRouteSummary> routes = [summary('a'), summary('b')];
  Map<String, PublicRouteDetail> details = {'a': detail('a'), 'b': detail('b')};
  bool failList = false;
  bool failDetail = false;
  int listCalls = 0;
  int detailCalls = 0;
  ({String? search, double? latitude, double? longitude})? lastQuery;

  Future<List<PublicRouteSummary>> loadRoutes({
    String? search,
    double? latitude,
    double? longitude,
  }) async {
    listCalls++;
    lastQuery = (search: search, latitude: latitude, longitude: longitude);
    if (failList) throw Exception('sin red');
    return routes;
  }

  Future<PublicRouteDetail> loadDetail(String id) async {
    detailCalls++;
    if (failDetail) throw Exception('sin red');
    final found = details[id];
    if (found == null) throw const PublicRouteNotFound();
    return found;
  }
}

void main() {
  late FakeApi api;
  late DateTime now;
  late CitizenMapController controller;

  setUp(() {
    api = FakeApi();
    now = t0.add(const Duration(seconds: 30));
    controller = CitizenMapController(
      loadRoutes: api.loadRoutes,
      loadDetail: api.loadDetail,
      clock: () => now,
    );
  });

  tearDown(() => controller.dispose());

  group('listado', () {
    test('sin GPS lista rutas y no elige ninguna', () async {
      await controller.loadRoutes();
      expect(controller.listStatus, RouteListStatus.ready);
      expect(controller.routes.map((r) => r.id), ['a', 'b']);
      expect(controller.selectedRouteId, isNull);
      expect(api.lastQuery!.latitude, isNull);
    });

    test('búsqueda manual envía el texto sin espacios extremos', () async {
      await controller.setSearch('  centro ');
      expect(api.lastQuery!.search, 'centro');
    });

    test('con GPS elige la más cercana y permite elegir otra', () async {
      await controller.setLocation(19.43, -99.13);
      expect(api.lastQuery!.latitude, 19.43);
      expect(controller.selectedRouteId, 'a');
      expect(controller.detail!.id, 'a');

      await controller.selectRoute('b');
      expect(controller.selectedRouteId, 'b');
      expect(controller.detail!.id, 'b');

      // Recargar el listado no cambia la elección del ciudadano.
      await controller.loadRoutes();
      expect(controller.selectedRouteId, 'b');
    });

    test('ubicación incompleta se rechaza', () {
      expect(() => controller.setLocation(19.43, null), throwsArgumentError);
    });

    test('lista vacía', () async {
      api.routes = [];
      await controller.loadRoutes();
      expect(controller.listStatus, RouteListStatus.empty);
    });

    test('error HTTP en listado', () async {
      api.failList = true;
      await controller.loadRoutes();
      expect(controller.listStatus, RouteListStatus.error);
      expect(controller.connectionLost, isTrue);
    });
  });

  group('estado del camión', () {
    Future<void> show(PublicRouteDetail d) async {
      api.details['a'] = d;
      await controller.selectRoute('a');
    }

    test('posición reciente: en vivo con ETA del servidor', () async {
      await show(detail('a'));
      expect(controller.truckDisplay, TruckDisplay.live);
      expect(controller.etaMinutesFor('p1'), 5);
    });

    test('sin posición: no se inventa ubicación', () async {
      await show(detail('a', withPosition: false, stale: true, eta: null));
      expect(controller.truckDisplay, TruckDisplay.noPosition);
      expect(controller.detail!.service.position, isNull);
      expect(controller.etaMinutesFor('p1'), isNull);
    });

    test('pausa: ETA no disponible', () async {
      await show(detail('a', status: 'paused', eta: null));
      expect(controller.truckDisplay, TruckDisplay.paused);
      expect(controller.etaMinutesFor('p1'), isNull);
    });

    test('stale indicado por la API', () async {
      await show(detail('a', stale: true));
      expect(controller.truckDisplay, TruckDisplay.stale);
      expect(controller.etaMinutesFor('p1'), isNull);
    });

    test('dato guardado envejece sin red: pasa a sin actualización', () async {
      await show(detail('a'));
      expect(controller.truckDisplay, TruckDisplay.live);
      now = t0.add(const Duration(minutes: 3));
      expect(controller.truckDisplay, TruckDisplay.stale);
      expect(controller.etaMinutesFor('p1'), isNull);
    });
  });

  group('fallos y desaparición', () {
    test('error HTTP conserva el último detalle', () async {
      await controller.selectRoute('a');
      api.failDetail = true;
      await controller.refreshDetail();
      expect(controller.detail!.id, 'a');
      expect(controller.connectionLost, isTrue);

      api.failDetail = false;
      await controller.refreshDetail();
      expect(controller.connectionLost, isFalse);
    });

    test('404 vuelve al listado sin elegir otra ruta', () async {
      await controller.setLocation(19.43, -99.13);
      expect(controller.selectedRouteId, 'a');

      api.details.remove('a');
      api.routes = [summary('b')];
      await controller.refreshDetail();

      expect(controller.selectedRouteId, isNull);
      expect(controller.detail, isNull);
      expect(controller.notice, contains('ya no está activo'));
      expect(controller.routes.map((r) => r.id), ['b']);
    });
  });

  group('consulta cada 60 s', () {
    testWidgets('solo entre start y stop', (tester) async {
      await controller.selectRoute('a');
      expect(api.detailCalls, 1);

      controller.startPolling();
      await tester.pump(const Duration(seconds: 59));
      expect(api.detailCalls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(api.detailCalls, 2);

      controller.stopPolling();
      expect(controller.isPolling, isFalse);
      await tester.pump(const Duration(minutes: 5));
      expect(api.detailCalls, 2);
    });

    testWidgets('sin ruta elegida actualiza el listado', (tester) async {
      controller.startPolling();
      await tester.pump(const Duration(seconds: 60));
      expect(api.listCalls, 1);
      controller.stopPolling();
    });

    testWidgets('dispose libera el timer', (tester) async {
      final local = CitizenMapController(
        loadRoutes: api.loadRoutes,
        loadDetail: api.loadDetail,
      )..startPolling();
      expect(local.isPolling, isTrue);
      local.dispose();
      expect(local.isPolling, isFalse);
      await tester.pump(const Duration(minutes: 2));
      expect(api.listCalls, 0);
    });
  });

  group('datos de demostración', () {
    final demo = DemoPublicRoutes(clock: () => t0);

    test('están identificados como DEMO', () async {
      final routes = await demo.loadRoutes();
      expect(routes, isNotEmpty);
      expect(routes.every((r) => r.name.startsWith('DEMO')), isTrue);
      expect(demoDataNotice, contains('demostración'));
    });

    test('sin GPS por nombre; con GPS por distancia', () async {
      final byName = await demo.loadRoutes();
      expect(byName.every((r) => r.distanceMeters == null), isTrue);
      final byDistance = await demo.loadRoutes(
        latitude: 19.43,
        longitude: -99.13,
      );
      final distances = byDistance.map((r) => r.distanceMeters!).toList();
      expect(distances, orderedEquals([...distances]..sort()));
    });

    test('búsqueda y ruta inexistente', () async {
      final found = await demo.loadRoutes(search: 'norte');
      expect(found.single.service.status, ServiceStatus.paused);
      expect(
        () => demo.loadDetail('no-existe'),
        throwsA(isA<PublicRouteNotFound>()),
      );
    });

    test('incluye un caso en vivo y uno en pausa antiguo', () async {
      final centro = await demo.loadDetail('demo-route-centro');
      final norte = await demo.loadDetail('demo-route-norte');
      expect(centro.service.status, ServiceStatus.active);
      expect(norte.service.isPaused, isTrue);
      expect(norte.service.stale, isTrue);
    });
  });
}
