import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import 'driver_profile.dart';
import 'identity_controller.dart';

/// Para operaciones del chofer (recorridos, posición, mensajes): además del
/// JWT con rol chofer exige un perfil activo en `drivers` (spec 20).
///
/// Un chofer desactivado recibe 403 aunque su token siga vigente. Los
/// módulos lo reutilizan en lugar de duplicar la comprobación.
Future<Response> withActiveDriver(
  Request request,
  TokenVerifier verifier,
  LoadDriverByKeycloakId loadDriver,
  Future<Response> Function(AuthUser user, DriverProfile driver) handler,
) => withUser(request, verifier, (user) async {
  final DriverProfile? driver;
  try {
    driver = await loadDriver(user.subject);
  } on Object {
    return errorResponse(
      503,
      'dependency_unavailable',
      'Servicio no disponible, intenta más tarde',
    );
  }
  if (driver == null || !driver.active) return forbidden();
  return handler(user, driver);
}, anyOf: const {roleDriver});
