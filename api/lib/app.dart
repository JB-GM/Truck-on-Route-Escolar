import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'src/modules/public_routes/public_routes_controller.dart';

Handler createHandler({
  required Future<bool> Function() checkDatabase,
  PublicRoutesController? publicRoutes,
}) {
  return (Request request) async {
    if (request.method == 'GET' && request.url.path == 'health') {
      return _json(200, {'status': 'ok'});
    }
    if (request.method == 'GET' && request.url.path == 'ready') {
      try {
        if (await checkDatabase()) {
          return _json(200, {'status': 'ready'});
        }
      } catch (_) {
        // No exponer datos de conexión en la respuesta.
      }
      return _json(503, {
        'error': {
          'code': 'database_unavailable',
          'message': 'Base no disponible',
        },
      });
    }
    // Consulta pública sin sesión (tarea 4 · ciudadano A, issue #5).
    final publicResponse = await publicRoutes?.handle(request);
    if (publicResponse != null) return publicResponse;
    return _json(404, {
      'error': {'code': 'not_found', 'message': 'Recurso no disponible'},
    });
  };
}

Response _json(int status, Map<String, Object> body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json; charset=utf-8'},
);
