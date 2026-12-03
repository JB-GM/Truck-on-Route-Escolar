import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'public_route_presenter.dart';

/// Lee los servicios active/paused con su ruta, puntos y última posición.
/// Lo implementará el repositorio SQL cuando existan las tablas 020/021/030.
typedef LoadPublicServices = Future<List<PublicServiceRecord>> Function();

/// Lee el servicio active/paused de una ruta, o null si no tiene.
typedef LoadPublicServiceByRoute = Future<PublicServiceRecord?> Function(
  String routeId,
);

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Controlador HTTP de la consulta pública (sin sesión), spec 40:
///
/// - `GET /api/v1/public/routes?search=&latitude=&longitude=`
/// - `GET /api/v1/public/routes/{id}`
///
/// [handle] devuelve null si la petición no le corresponde, para que el
/// router común siga buscando. Todavía **no está registrado** en
/// `api/lib/app.dart` (archivo compartido): se coordinará en el issue #5.
class PublicRoutesController {
  PublicRoutesController({
    required this._loadServices,
    required this._loadServiceByRoute,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LoadPublicServices _loadServices;
  final LoadPublicServiceByRoute _loadServiceByRoute;
  final DateTime Function() _clock;

  Future<Response?> handle(Request request) async {
    final segments = request.url.pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    final isOwn =
        segments.length >= 4 &&
        segments.length <= 5 &&
        segments[0] == 'api' &&
        segments[1] == 'v1' &&
        segments[2] == 'public' &&
        segments[3] == 'routes';
    if (!isOwn || request.method != 'GET') return null;

    try {
      if (segments.length == 4) return await _list(request);
      return await _detail(segments[4]);
    } on PublicRoutesValidationError catch (error) {
      return _error(400, 'validation_error', error.message);
    } on Object {
      // No exponer SQL, stack traces ni datos de conexión.
      return _error(
        503,
        'dependency_unavailable',
        'La consulta de rutas no está disponible en este momento',
      );
    }
  }

  Future<Response> _list(Request request) async {
    final query = PublicRoutesQuery.parse(request.url.queryParameters);
    final services = await _loadServices();
    return _json(200, buildPublicRouteList(services, query));
  }

  Future<Response> _detail(String routeId) async {
    if (!_uuid.hasMatch(routeId)) return _notFound();
    final service = await _loadServiceByRoute(routeId);
    if (service == null || service.routeId != routeId) return _notFound();
    final body = buildPublicRouteDetail(service, _clock().toUtc());
    return body == null ? _notFound() : _json(200, body);
  }

  Response _notFound() => _error(
    404,
    'not_found',
    'La ruta no tiene un recorrido activo en este momento',
  );
}

Response _error(int status, String code, String message) => _json(status, {
  'error': {'code': code, 'message': message},
});

Response _json(int status, Map<String, Object?> body) => Response(
  status,
  body: jsonEncode(body),
  headers: {
    'content-type': 'application/json; charset=utf-8',
    // La posición cambia cada minuto: no guardar respuestas en caché.
    'cache-control': 'no-store',
  },
);
