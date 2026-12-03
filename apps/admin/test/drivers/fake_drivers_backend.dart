import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_admin/features/drivers/drivers_api.dart';

/// API de choferes en memoria que responde como `/api/v1/drivers`.
class FakeDriversBackend {
  final drivers = <Map<String, Object?>>[
    {
      'id': '00000000-0000-4000-8000-000000000001',
      'keycloak_id': 'kc-1',
      'name': 'Ana Chofer',
      'phone': '7760000001',
      'active': true,
    },
  ];
  final requests = <http.Request>[];
  String temporaryPassword = 'Temporal-ABCdef123456';
  bool conflict = false;
  var _next = 1;

  late final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    if (request.method == 'GET' && path == '/api/v1/drivers') {
      return _json({'items': drivers}, 200);
    }
    if (request.method == 'POST' && path == '/api/v1/drivers') {
      if (conflict) {
        return _json({
          'error': {'code': 'conflict', 'message': 'existe'},
        }, 409);
      }
      final body = jsonDecode(request.body) as Map<String, Object?>;
      final driver = {
        'id': '00000000-0000-4000-8000-00000000000${++_next}',
        'keycloak_id': 'kc-$_next',
        'name': body['name'],
        'phone': body['phone'],
        'active': true,
      };
      drivers.add(driver);
      return _json({
        'driver': driver,
        'temporary_password': temporaryPassword,
      }, 201);
    }
    if (request.method == 'PATCH' && path.startsWith('/api/v1/drivers/')) {
      final id = path.split('/').last;
      final driver = drivers.firstWhere((d) => d['id'] == id);
      driver.addAll(jsonDecode(request.body) as Map<String, Object?>);
      return _json(driver, 200);
    }
    return _json({
      'error': {'code': 'not_found', 'message': 'x'},
    }, 404);
  });

  DriversApi api({String? token = 'token-admin'}) => DriversApi(
    baseUrl: Uri.parse('http://api.test'),
    accessToken: () async => token,
    client: client,
  );

  static http.Response _json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
