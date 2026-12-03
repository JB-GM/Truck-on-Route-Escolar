import 'dart:convert';

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_route_presenter.dart';

final now = DateTime.utc(2026, 12, 3, 18);

// Sobre el ecuador: 0,01° de longitud son unos 1 112 m.
PublicServiceRecord service({
  String routeId = 'r1',
  String name = 'Ruta Centro',
  String status = 'active',
  List<List<double>> path = const [
    [0.0, 0.0],
    [0.01, 0.0],
  ],
  ServicePositionRecord? position,
  bool withPosition = true,
  List<ServicePointRecord>? points,
}) => PublicServiceRecord(
  routeId: routeId,
  routeName: name,
  serviceId: 's-$routeId',
  status: status,
  truckLabel: 'Camión 1',
  revision: 2,
  path: path,
  points:
      points ??
      const [
        ServicePointRecord(
          id: 'p2',
          name: 'Mercado',
          latitude: 0,
          longitude: 0.008,
          sequence: 2,
          status: 'pending',
        ),
        ServicePointRecord(
          id: 'p1',
          name: 'Escuela',
          latitude: 0,
          longitude: 0.002,
          sequence: 1,
          status: 'skipped',
          reason: 'Calle cerrada por obra',
        ),
      ],
  position: withPosition
      ? position ??
            ServicePositionRecord(
              latitude: 0,
              longitude: 0.004,
              recordedAt: now.subtract(const Duration(seconds: 30)),
              progress: 0.4,
            )
      : null,
  driverId: 'driver-uuid-secreto',
);

void main() {
  group('PublicRoutesQuery.parse', () {
    test('sin parámetros', () {
      final query = PublicRoutesQuery.parse({});
      expect(query.search, isNull);
      expect(query.hasLocation, isFalse);
    });

    test('búsqueda recortada y vacía como null', () {
      expect(PublicRoutesQuery.parse({'search': '  centro '}).search, 'centro');
      expect(PublicRoutesQuery.parse({'search': '   '}).search, isNull);
    });

    test('coordenadas válidas', () {
      final query = PublicRoutesQuery.parse({
        'latitude': '19.43',
        'longitude': '-99.13',
      });
      expect(query.latitude, 19.43);
      expect(query.longitude, -99.13);
    });

    test('400 si las coordenadas no vienen juntas o son inválidas', () {
      for (final parameters in [
        {'latitude': '19.43'},
        {'longitude': '-99.13'},
        {'latitude': 'abc', 'longitude': '-99.13'},
        {'latitude': '91', 'longitude': '0'},
        {'latitude': '0', 'longitude': '181'},
        {'latitude': 'NaN', 'longitude': '0'},
        {'search': 'x' * 101},
      ]) {
        expect(
          () => PublicRoutesQuery.parse(parameters),
          throwsA(isA<PublicRoutesValidationError>()),
          reason: '$parameters',
        );
      }
    });
  });

  group('distanceToPathMeters', () {
    test('sobre el trazado es 0', () {
      expect(
        distanceToPathMeters(
          const [
            [0.0, 0.0],
            [0.01, 0.0],
          ],
          0,
          0.005,
        ),
        closeTo(0, 1e-6),
      );
    });

    test('perpendicular al segmento y más allá del extremo', () {
      const path = [
        [0.0, 0.0],
        [0.01, 0.0],
      ];
      // 0,001° de latitud son unos 111,2 m.
      expect(distanceToPathMeters(path, 0.001, 0.005), closeTo(111.2, 0.5));
      // Más allá del extremo final: distancia al vértice.
      expect(distanceToPathMeters(path, 0, 0.011), closeTo(111.2, 0.5));
    });

    test('toma el segmento más cercano', () {
      const path = [
        [0.0, 0.0],
        [0.01, 0.0],
        [0.01, 0.01],
      ];
      expect(distanceToPathMeters(path, 0.005, 0.0105), closeTo(55.6, 0.5));
    });
  });

  group('buildPublicRouteList', () {
    final services = [
      service(
        routeId: 'lejos',
        name: 'Ruta Norte',
        path: const [
          [0.0, 0.05],
          [0.01, 0.05],
        ],
      ),
      service(routeId: 'cerca', name: 'ruta Centro'),
      service(routeId: 'pausa', name: 'Ruta Este', status: 'paused'),
      service(routeId: 'hecha', name: 'Ruta Oeste', status: 'completed'),
      service(routeId: 'prog', name: 'Ruta Sur', status: 'scheduled'),
      service(routeId: 'canc', name: 'Ruta Vieja', status: 'cancelled'),
    ];

    test('solo active/paused, sin GPS por nombre y distance_m null', () {
      final items =
          buildPublicRouteList(services, const PublicRoutesQuery())['items']!
              as List;
      expect(items.map((i) => (i as Map)['id']), ['cerca', 'pausa', 'lejos']);
      expect(items.every((i) => (i as Map)['distance_m'] == null), isTrue);
      expect((items[1] as Map)['service'], {
        'id': 's-pausa',
        'status': 'paused',
        'truck_label': 'Camión 1',
      });
    });

    test('con GPS ordena por distancia al trazado', () {
      final items =
          buildPublicRouteList(
                services,
                const PublicRoutesQuery(latitude: 0.04, longitude: 0.005),
              )['items']!
              as List;
      expect((items.first as Map)['id'], 'lejos');
      final distances = [
        for (final i in items) (i as Map)['distance_m'] as num,
      ];
      expect(distances, orderedEquals([...distances]..sort()));
    });

    test('búsqueda sin distinguir mayúsculas', () {
      final items =
          buildPublicRouteList(
                services,
                const PublicRoutesQuery(search: 'CENTRO'),
              )['items']!
              as List;
      expect(items.map((i) => (i as Map)['id']), ['cerca']);
    });

    test('lista vacía', () {
      expect(buildPublicRouteList([], const PublicRoutesQuery()), {
        'items': [],
      });
    });
  });

  group('buildPublicRouteDetail', () {
    test('activo: posición, stale false y ETA del módulo de tarea 5', () {
      final body = buildPublicRouteDetail(service(), now)!;
      final svc = body['service']! as Map<String, Object?>;
      expect(body['id'], 'r1');
      expect((body['points']! as List).map((p) => (p as Map)['id']), [
        'p1',
        'p2',
      ]);
      expect(svc['status'], 'active');
      expect(svc['revision'], 2);
      expect(svc['stale'], isFalse);
      expect(
        (svc['position']! as Map)['recorded_at'],
        '2026-12-03T17:59:30.000Z',
      );
      final eta = svc['eta_by_point']! as List;
      expect(eta.first, {'point_id': 'p1', 'eta_minutes': null});
      expect((eta.last as Map)['eta_minutes'], isA<int>());
    });

    test('pausa: ETA null', () {
      final svc =
          buildPublicRouteDetail(service(status: 'paused'), now)!['service']!
              as Map;
      expect(svc['status'], 'paused');
      expect(
        (svc['eta_by_point']! as List).every(
          (e) => (e as Map)['eta_minutes'] == null,
        ),
        isTrue,
      );
    });

    test('sin posición: position null, stale true, ETA null', () {
      final svc =
          buildPublicRouteDetail(service(withPosition: false), now)!['service']!
              as Map;
      expect(svc['position'], isNull);
      expect(svc['stale'], isTrue);
      expect(
        (svc['eta_by_point']! as List).every(
          (e) => (e as Map)['eta_minutes'] == null,
        ),
        isTrue,
      );
    });

    test('posición de más de 120 s: stale true', () {
      final old = service(
        position: ServicePositionRecord(
          latitude: 0,
          longitude: 0.004,
          recordedAt: now.subtract(const Duration(seconds: 121)),
          progress: 0.4,
        ),
      );
      final svc = buildPublicRouteDetail(old, now)!['service']! as Map;
      expect(svc['stale'], isTrue);
    });

    test('completed/cancelled/scheduled: null para responder 404', () {
      for (final status in ['completed', 'cancelled', 'scheduled']) {
        expect(buildPublicRouteDetail(service(status: status), now), isNull);
      }
    });

    test('nunca publica datos del chofer ni motivos internos', () {
      final json = jsonEncode([
        buildPublicRouteDetail(service(), now),
        buildPublicRouteList([service()], const PublicRoutesQuery()),
      ]);
      for (final forbidden in [
        'driver',
        'keycloak',
        'phone',
        'reason',
        'driver-uuid-secreto',
        'Calle cerrada',
      ]) {
        expect(json, isNot(contains(forbidden)), reason: forbidden);
      }
    });
  });
}
