import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import 'driver_profile.dart';

/// Busca el perfil de negocio por el `sub` de Keycloak; null si no existe.
typedef LoadDriverByKeycloakId = Future<DriverProfile?> Function(
  String keycloakId,
);

/// Identidad autenticada (tarea 2, spec 20): `GET /api/v1/me`.
///
/// [handle] devuelve null si la petición no le corresponde, para que el
/// router común siga buscando.
class IdentityController {
  IdentityController({required this.verifier, required this.loadDriver});

  final TokenVerifier verifier;
  final LoadDriverByKeycloakId loadDriver;

  Future<Response?> handle(Request request) async {
    if (request.url.path != 'api/v1/me' || request.method != 'GET') {
      return null;
    }
    return withUser(
      request,
      verifier,
      _me,
      anyOf: const {roleAdmin, roleDriver},
    );
  }

  /// Respuesta según spec 02: `{id, name, role, driver_id}`.
  ///
  /// Un chofer necesita un perfil activo en `drivers`; si no existe o está
  /// desactivado responde 403 aunque el token siga vigente.
  Future<Response> _me(AuthUser user) async {
    if (user.hasRole(roleAdmin)) {
      return jsonResponse(200, {
        'id': user.subject,
        'name': user.name ?? '',
        'role': roleAdmin,
        'driver_id': null,
      });
    }
    final DriverProfile? driver;
    try {
      driver = await loadDriver(user.subject);
    } on Object {
      // No exponer SQL ni datos de conexión.
      return errorResponse(
        503,
        'dependency_unavailable',
        'Servicio no disponible, intenta más tarde',
      );
    }
    if (driver == null || !driver.active) return forbidden();
    return jsonResponse(200, {
      'id': user.subject,
      'name': driver.name,
      'role': roleDriver,
      'driver_id': driver.id,
    });
  }
}
