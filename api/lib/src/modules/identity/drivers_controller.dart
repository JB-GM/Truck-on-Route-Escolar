import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import 'drivers_service.dart';

/// Gestión de choferes, solo administrador (spec 20 y 02):
///
/// - `GET /api/v1/drivers`
/// - `POST /api/v1/drivers`: crea la cuenta en Keycloak y el perfil.
/// - `PATCH /api/v1/drivers/{id}`: name, phone o active.
/// - `POST /api/v1/drivers/{id}/reset-password`: genera nueva contraseña.
///
/// No existe DELETE ni registro público. [handle] devuelve null si la
/// petición no le corresponde.
class DriversController {
  DriversController({required this.verifier, required this.service});

  final TokenVerifier verifier;
  final DriversService service;

  Future<Response?> handle(Request request) async {
    final segments = request.url.pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    final isOwn =
        segments.length >= 3 &&
        segments.length <= 5 &&
        segments[0] == 'api' &&
        segments[1] == 'v1' &&
        segments[2] == 'drivers';
    if (!isOwn) return null;
    final id = segments.length >= 4 ? segments[3] : null;
    final action = segments.length == 5 ? segments[4] : null;
    final method = request.method;
    final allowed = id == null
        ? (method == 'GET' || method == 'POST')
        : action == null
        ? method == 'PATCH'
        : action == 'reset-password' && method == 'POST';
    if (!allowed) return null;

    return withUser(request, verifier, (_) async {
      try {
        if (id != null && action == 'reset-password') {
          final password = await service.resetPassword(id);
          return jsonResponse(200, {'temporary_password': password}).change(
            headers: {'cache-control': 'no-store', 'pragma': 'no-cache'},
          );
        }
        if (id != null) {
          final updated = await service.update(id, await _body(request));
          return jsonResponse(200, updated.toJson());
        }
        if (method == 'GET') {
          final drivers = await service.list();
          return jsonResponse(200, {
            'items': [for (final driver in drivers) driver.toJson()],
          });
        }
        final created = await service.create(await _body(request));
        // La contraseña temporal se muestra una sola vez: sin caché.
        return jsonResponse(201, {
          'driver': created.driver.toJson(),
          'temporary_password': created.temporaryPassword,
        }).change(headers: {'cache-control': 'no-store', 'pragma': 'no-cache'});
      } on DriverValidationException catch (error) {
        return errorResponse(400, 'validation_error', error.message);
      } on DriverConflictException {
        return errorResponse(409, 'conflict', 'El nombre de usuario ya existe');
      } on DriverNotFoundException {
        return errorResponse(404, 'not_found', 'Chofer no encontrado');
      } on DriverDependencyException {
        return errorResponse(
          503,
          'dependency_unavailable',
          'Servicio no disponible, intenta más tarde',
        );
      }
    }, anyOf: const {roleAdmin});
  }

  static Future<Map<String, Object?>> _body(Request request) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(await request.readAsString());
    } on FormatException {
      throw const DriverValidationException('El cuerpo debe ser JSON');
    }
    if (decoded is! Map<String, Object?>) {
      throw const DriverValidationException('El cuerpo debe ser un objeto');
    }
    return decoded;
  }
}
