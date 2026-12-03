import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/map_view_data.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_route_models.dart';

final t0 = DateTime.utc(2026, 12, 3, 18);

// Segmentos desiguales 1:3 sobre el ecuador.
PublicRouteDetail detail({
  String status = 'active',
  Object? position = const {
    'latitude': 0.0,
    'longitude': 0.002,
    'recorded_at': '2026-12-03T18:00:00Z',
    'progress': 0.5,
  },
  bool stale = false,
}) => PublicRouteDetail.fromJson({
  'id': 'r1',
  'name': 'Ruta',
  'path': const [
    [0.0, 0.0],
    [0.001, 0.0],
    [0.004, 0.0],
  ],
  'points': const [
    {
      'id': 'p2',
      'name': 'B',
      'latitude': 0.0,
      'longitude': 0.003,
      'sequence': 2,
      'status': 'pending',
    },
    {
      'id': 'p1',
      'name': 'A',
      'latitude': 0.0,
      'longitude': 0.0005,
      'sequence': 1,
      'status': 'attended',
    },
  ],
  'service': {
    'id': 's1',
    'status': status,
    'truck_label': 'Camión 1',
    'revision': 1,
    'position': position,
    'stale': stale,
    'eta_by_point': const [
      {'point_id': 'p1', 'eta_minutes': null},
      {'point_id': 'p2', 'eta_minutes': 3},
    ],
  },
});

void main() {
  test('gris/verde según progress y marcador del camión', () {
    final data = CitizenMapViewData.fromDetail(
      detail(),
      display: TruckDisplay.live,
      etaMinutesFor: (id) => id == 'p2' ? 3 : null,
    );
    expect(data.travelled.last[0], closeTo(0.002, 1e-9));
    expect(data.pending.first[0], closeTo(0.002, 1e-9));
    expect(data.truck!.display, TruckDisplay.live);
    expect(data.truck!.label, 'Camión 1');
    expect(data.points.map((p) => p.id), ['p1', 'p2']);
    expect(data.points.last.etaMinutes, 3);
    expect(data.points.first.status, PointStatus.attended);
  });

  test('sin posición: todo verde y sin camión', () {
    final data = CitizenMapViewData.fromDetail(
      detail(position: null, stale: true),
      display: TruckDisplay.noPosition,
      etaMinutesFor: (_) => null,
    );
    expect(data.truck, isNull);
    expect(data.travelled, isEmpty);
    expect(data.pending, hasLength(3));
  });

  test('desde el controlador usa su estado y su ETA filtrada', () async {
    final controller = CitizenMapController(
      loadRoutes: ({search, latitude, longitude}) async => [],
      loadDetail: (_) async => detail(status: 'paused'),
      clock: () => t0.add(const Duration(seconds: 10)),
    );
    addTearDown(controller.dispose);
    await controller.selectRoute('r1');
    final data = CitizenMapViewData.fromController(controller);
    expect(data.truck!.display, TruckDisplay.paused);
    // En pausa la ETA no se muestra aunque la API enviara un número.
    expect(data.points.every((p) => p.etaMinutes == null), isTrue);
  });

  test('sin detalle cargado es un error de uso', () {
    final controller = CitizenMapController(
      loadRoutes: ({search, latitude, longitude}) async => [],
      loadDetail: (_) async => detail(),
    );
    addTearDown(controller.dispose);
    expect(
      () => CitizenMapViewData.fromController(controller),
      throwsStateError,
    );
  });

  group('boundsFor', () {
    test('contiene todo con margen', () {
      final bounds = boundsFor(const [
        [-99.13, 19.43],
        [-99.12, 19.44],
      ]);
      expect(bounds.south, lessThan(19.43));
      expect(bounds.north, greaterThan(19.44));
      expect(bounds.west, lessThan(-99.13));
      expect(bounds.east, greaterThan(-99.12));
      expect(bounds.centerLatitude, closeTo(19.435, 1e-9));
      expect(bounds.centerLongitude, closeTo(-99.125, 1e-9));
    });

    test('un solo punto tiene tamaño mínimo visible', () {
      final bounds = boundsFor(const [
        [-99.13, 19.43],
      ]);
      expect(bounds.north - bounds.south, closeTo(0.002, 1e-9));
      expect(bounds.east - bounds.west, closeTo(0.002, 1e-9));
    });

    test('sin coordenadas es error', () {
      expect(() => boundsFor(const []), throwsArgumentError);
    });
  });

  test('atribución de OpenStreetMap definida', () {
    expect(osmAttribution, contains('OpenStreetMap'));
    expect(osmCopyrightUrl, startsWith('https://www.openstreetmap.org/'));
  });
}
