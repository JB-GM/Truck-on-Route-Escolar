import 'dart:convert';

import 'package:shelf/shelf.dart';

Handler createHandler({required Future<bool> Function() checkDatabase}) {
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
