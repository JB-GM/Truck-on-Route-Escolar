import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_route_models.dart';

/// Detalle de ejemplo según specs/02-contrato.md (datos ficticios de prueba).
Map<String, Object?> detailJson({
  String status = 'active',
  Object? position = const {
    'latitude': 19.4305,
    'longitude': -99.1285,
    'recorded_at': '2026-12-02T18:00:00Z',
    'progress': 0.42,
  },
  bool stale = false,
  List<Object?> eta = const [
    {'point_id': 'p1', 'eta_minutes': null},
    {'point_id': 'p2', 'eta_minutes': 7},
  ],
}) => {
  'id': 'r1',
  'name': 'Ruta Centro',
  'path': [
    [-99.130, 19.430],
    [-99.127, 19.430],
    [-99.127, 19.431],
  ],
  'points': [
    {
      'id': 'p2',
      'name': 'Mercado',
      'latitude': 19.431,
      'longitude': -99.127,
      'sequence': 2,
      'status': 'pending',
    },
    {
      'id': 'p1',
      'name': 'Escuela',
      'latitude': 19.430,
      'longitude': -99.129,
      'sequence': 1,
      'status': 'attended',
    },
  ],
  'service': {
    'id': 's1',
    'status': status,
    'truck_label': 'Camión 3',
    'revision': 1,
    'position': position,
    'stale': stale,
    'eta_by_point': eta,
  },
};

void main() {
  group('lista pública', () {
    test('lee items con y sin distancia', () {
      final routes = parsePublicRouteList({
        'items': [
          {
            'id': 'r1',
            'name': 'Ruta Centro',
            'distance_m': 120.5,
            'service': {'id': 's1', 'status': 'active', 'truck_label': 'C-3'},
          },
          {
            'id': 'r2',
            'name': 'Ruta Norte',
            'distance_m': null,
            'service': {'id': 's2', 'status': 'paused', 'truck_label': 'C-7'},
          },
        ],
      });
      expect(routes, hasLength(2));
      expect(routes[0].distanceMeters, 120.5);
      expect(routes[0].service.status, ServiceStatus.active);
      expect(routes[1].distanceMeters, isNull);
      expect(routes[1].service.status, ServiceStatus.paused);
      expect(routes[1].service.truckLabel, 'C-7');
    });

    test('lista vacía es válida', () {
      expect(parsePublicRouteList({'items': []}), isEmpty);
    });

    test('sin "items" es error de formato', () {
      expect(() => parsePublicRouteList({}), throwsFormatException);
      expect(() => parsePublicRouteList([]), throwsFormatException);
    });
  });

  group('detalle público', () {
    test('lee trazado, puntos ordenados, posición y ETA', () {
      final detail = PublicRouteDetail.fromJson(detailJson());
      expect(detail.path, hasLength(3));
      expect(detail.path.first, [-99.130, 19.430]);
      expect(detail.points.map((p) => p.id), ['p1', 'p2']);
      expect(detail.points.first.status, PointStatus.attended);
      final service = detail.service;
      expect(service.status, ServiceStatus.active);
      expect(service.isPaused, isFalse);
      expect(service.progress, 0.42);
      expect(service.position!.recordedAt, DateTime.utc(2026, 12, 2, 18));
      expect(service.position!.recordedAt.isUtc, isTrue);
      expect(service.etaMinutesFor('p2'), 7);
      expect(service.etaMinutesFor('p1'), isNull);
      expect(service.etaMinutesFor('inexistente'), isNull);
    });

    test('position null: progreso 0 y sin coordenadas falsas', () {
      final service = PublicRouteDetail.fromJson(
        detailJson(position: null, stale: true),
      ).service;
      expect(service.position, isNull);
      expect(service.progress, 0);
      expect(service.stale, isTrue);
    });

    test('pausa con datos antiguos y ETA nula', () {
      final service = PublicRouteDetail.fromJson(
        detailJson(
          status: 'paused',
          stale: true,
          eta: const [
            {'point_id': 'p1', 'eta_minutes': null},
            {'point_id': 'p2', 'eta_minutes': null},
          ],
        ),
      ).service;
      expect(service.isPaused, isTrue);
      expect(service.stale, isTrue);
      expect(service.etaMinutesFor('p2'), isNull);
    });

    test('punto sin "status" se acepta como desconocido', () {
      final json = detailJson();
      final points = (json['points']! as List).cast<Map<String, Object?>>();
      json['points'] = [
        for (final p in points) {...p}..remove('status'),
      ];
      final detail = PublicRouteDetail.fromJson(json);
      expect(detail.points.every((p) => p.status == null), isTrue);
    });
  });

  group('rechaza JSON fuera del contrato', () {
    void expectInvalid(void Function(Map<String, Object?> json) change) {
      final json = detailJson();
      change(json);
      expect(() => PublicRouteDetail.fromJson(json), throwsFormatException);
    }

    Map<String, Object?> service(Map<String, Object?> json) =>
        json['service']! as Map<String, Object?>;

    test('estado desconocido', () {
      expectInvalid((json) => service(json)['status'] = 'flying');
    });

    test('path con un vértice o en orden [lat, lon] fuera de rango', () {
      expectInvalid(
        (json) => json['path'] = [
          [-99.13, 19.43],
        ],
      );
      expectInvalid(
        (json) => json['path'] = [
          [19.43, -99.13],
          [19.43, -99.127],
        ],
      );
    });

    test('progress fuera de 0..1', () {
      expectInvalid(
        (json) => service(json)['position'] = {
          'latitude': 19.43,
          'longitude': -99.13,
          'recorded_at': '2026-12-02T18:00:00Z',
          'progress': 1.5,
        },
      );
    });

    test('fecha inválida, revision o stale con tipo incorrecto', () {
      expectInvalid(
        (json) => service(json)['position'] = {
          'latitude': 19.43,
          'longitude': -99.13,
          'recorded_at': 'ayer',
          'progress': 0.1,
        },
      );
      expectInvalid((json) => service(json)['revision'] = 0);
      expectInvalid((json) => service(json)['stale'] = 'no');
    });

    test('sequence inválido', () {
      expectInvalid((json) {
        final points = (json['points']! as List).cast<Map<String, Object?>>();
        points.first['sequence'] = 0;
      });
    });
  });
}
