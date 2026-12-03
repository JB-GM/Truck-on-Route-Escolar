import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'communication_service.dart';

/// Rutas HTTP públicas del módulo de comunicación (sin JWT):
/// `GET /api/v1/public/contact` y `GET /api/v1/public/notices?route_id=`.
///
/// Las operaciones privadas (PATCH /contact, POST /notices, mensajes e
/// imágenes) se agregan cuando exista el middleware JWT de la tarea 2 (#3).
class CommunicationController {
  const CommunicationController(this.service);

  final CommunicationService service;

  /// Respuesta para las rutas de este módulo, o null si no le corresponden.
  Future<Response?> handle(Request request) async {
    if (request.method != 'GET') return null;
    final path = request.url.path;
    if (path != 'api/v1/public/contact' && path != 'api/v1/public/notices') {
      return null;
    }
    try {
      if (path == 'api/v1/public/contact') {
        final contact = await service.publicContact();
        return _json(200, contact.toJson());
      }
      final routeId = request.url.queryParameters['route_id'];
      final notices = await service.publicNotices(
        routeId: routeId == null || routeId.isEmpty ? null : routeId,
      );
      return _json(200, {
        'items': [for (final notice in notices) notice.toJson()],
      });
    } on ValidationException catch (error) {
      return _error(400, 'validation_error', error.message);
    } catch (_) {
      // No exponer detalles de la base ni del error en la respuesta.
      return _error(
        503,
        'dependency_unavailable',
        'Servicio de datos no disponible.',
      );
    }
  }
}

Response _json(int status, Map<String, Object?> body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Response _error(int status, String code, String message) => _json(status, {
  'error': {'code': code, 'message': message},
});
