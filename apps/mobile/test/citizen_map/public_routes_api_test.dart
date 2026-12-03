import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_routes_api.dart';

import 'public_route_models_test.dart' show detailJson;

http.Response jsonResponse(int status, Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late List<http.Request> requests;

  PublicRoutesApi api(http.Response Function(http.Request) respond) {
    requests = [];
    return PublicRoutesApi(
      baseUrl: 'http://api.test:8090',
      client: MockClient((request) async {
        requests.add(request);
        return respond(request);
      }),
    );
  }

  group('listado', () {
    test('GET /api/v1/public/routes sin token ni parámetros', () async {
      final client = api(
        (_) => jsonResponse(200, {
          'items': [
            {
              'id': 'r1',
              'name': 'Ruta Centro',
              'distance_m': null,
              'service': {
                'id': 's1',
                'status': 'active',
                'truck_label': 'Camión 3',
              },
            },
          ],
        }),
      );
      final routes = await client.loadRoutes();
      expect(routes.single.name, 'Ruta Centro');
      expect(routes.single.service.truckLabel, 'Camión 3');
      final request = requests.single;
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'http://api.test:8090/api/v1/public/routes',
      );
      expect(request.headers.keys, isNot(contains('authorization')));
    });

    test('envía search y coordenadas juntas', () async {
      final client = api((_) => jsonResponse(200, {'items': []}));
      await client.loadRoutes(
        search: '  centro ',
        latitude: 19.43,
        longitude: -99.13,
      );
      expect(requests.single.url.queryParameters, {
        'search': 'centro',
        'latitude': '19.43',
        'longitude': '-99.13',
      });
    });

    test('no envía coordenadas incompletas ni búsqueda vacía', () async {
      final client = api((_) => jsonResponse(200, {'items': []}));
      await client.loadRoutes(search: '  ', latitude: 19.43);
      expect(requests.single.url.queryParameters, isEmpty);
    });

    test('400 y 503 lanzan PublicRoutesApiException con el código', () async {
      for (final (status, code) in [
        (400, 'validation_error'),
        (503, 'dependency_unavailable'),
      ]) {
        final client = api(
          (_) => jsonResponse(status, {
            'error': {'code': code, 'message': 'x'},
          }),
        );
        await expectLater(
          client.loadRoutes(),
          throwsA(
            isA<PublicRoutesApiException>()
                .having((e) => e.statusCode, 'statusCode', status)
                .having((e) => e.code, 'code', code),
          ),
        );
      }
    });

    test('respuesta inválida lanza FormatException', () async {
      final client = api((_) => jsonResponse(200, {'nada': true}));
      await expectLater(client.loadRoutes(), throwsFormatException);
    });
  });

  group('detalle', () {
    test('GET /api/v1/public/routes/{id}', () async {
      final client = api((_) => jsonResponse(200, detailJson()));
      final detail = await client.loadDetail('r1');
      expect(detail.name, 'Ruta Centro');
      expect(detail.points.map((p) => p.id), ['p1', 'p2']);
      expect(
        requests.single.url.toString(),
        'http://api.test:8090/api/v1/public/routes/r1',
      );
    });

    test('404 lanza PublicRouteNotFound', () async {
      final client = api(
        (_) => jsonResponse(404, {
          'error': {'code': 'not_found', 'message': 'Recurso no disponible'},
        }),
      );
      await expectLater(
        client.loadDetail('r1'),
        throwsA(isA<PublicRouteNotFound>()),
      );
    });

    test('el id se codifica como un solo segmento', () async {
      final client = api((_) => jsonResponse(404, {}));
      await expectLater(
        client.loadDetail('a/b?c'),
        throwsA(isA<PublicRouteNotFound>()),
      );
      expect(requests.single.url.pathSegments.last, 'a/b?c');
      expect(requests.single.url.query, isEmpty);
    });
  });

  group('avisos y contacto (tarea 5)', () {
    test('GET /api/v1/public/notices con y sin route_id', () async {
      final client = api(
        (_) => jsonResponse(200, {
          'items': [
            {
              'id': 'n1',
              'route_id': 'r1',
              'message': 'La ruta inició su recorrido',
              'created_at': '2026-12-03T14:00:00Z',
            },
          ],
        }),
      );
      final notices = await client.loadNotices();
      expect(notices.single.message, 'La ruta inició su recorrido');
      expect(notices.single.createdAt, DateTime.utc(2026, 12, 3, 14));
      await client.loadNotices(routeId: 'r1');
      expect(requests.map((r) => r.url.toString()), [
        'http://api.test:8090/api/v1/public/notices',
        'http://api.test:8090/api/v1/public/notices?route_id=r1',
      ]);
      expect(requests.first.headers.keys, isNot(contains('authorization')));
    });

    test('GET /api/v1/public/contact con campos null', () async {
      final client = api(
        (_) => jsonResponse(200, {
          'name': null,
          'email': null,
          'phone': null,
          'whatsapp': null,
        }),
      );
      final contact = await client.loadContact();
      expect(contact.isConfigured, isFalse);
      expect(
        requests.single.url.toString(),
        'http://api.test:8090/api/v1/public/contact',
      );
    });

    test('GET /api/v1/public/contact configurado', () async {
      final client = api(
        (_) => jsonResponse(200, {
          'name': 'Municipio',
          'email': 'contacto@example.com',
          'phone': '+52 55 1234 5678',
          'whatsapp': null,
        }),
      );
      final contact = await client.loadContact();
      expect(contact.name, 'Municipio');
      expect(contact.isConfigured, isTrue);
    });

    test('503 y cuerpo inválido lanzan error', () async {
      var client = api(
        (_) => jsonResponse(503, {
          'error': {'code': 'dependency_unavailable', 'message': 'x'},
        }),
      );
      await expectLater(
        client.loadNotices(),
        throwsA(isA<PublicRoutesApiException>()),
      );
      client = api((_) => jsonResponse(200, []));
      await expectLater(client.loadContact(), throwsFormatException);
    });
  });

  test('sirve como cargador del controlador', () async {
    final client = api(
      (request) => request.url.pathSegments.length == 4
          ? jsonResponse(200, {'items': []})
          : jsonResponse(200, detailJson()),
    );
    final controller = CitizenMapController(
      loadRoutes: client.loadRoutes,
      loadDetail: client.loadDetail,
    );
    addTearDown(controller.dispose);
    await controller.loadRoutes();
    expect(controller.listStatus, RouteListStatus.empty);
  });
}
