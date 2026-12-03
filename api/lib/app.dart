import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'src/modules/catalog/catalog_controller.dart';
import 'src/modules/communication/private_communication_controller.dart';
import 'src/modules/communication/communication_controller.dart';
import 'src/modules/identity/drivers_controller.dart';
import 'src/modules/identity/identity_controller.dart';
import 'src/modules/operations/operations_controller.dart';
import 'src/modules/public_routes/public_routes_controller.dart';

Handler createHandler({
  required Future<bool> Function() checkDatabase,
  Map<String, dynamic>? openApi,
  PublicRoutesController? publicRoutes,
  CommunicationController? communication,
  IdentityController? identity,
  CatalogController? catalog,
  PrivateCommunicationController? privateCommunication,
  OperationsController? operations,
  DriversController? drivers,
}) {
  return (Request request) async {
    if (request.method == 'GET' &&
        request.url.path == 'openapi.json' &&
        openApi != null) {
      return _json(200, openApi);
    }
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
    // Contacto y avisos públicos (tarea 5 · ciudadano B, issue #6).
    final communicationResponse = await communication?.handle(request);
    if (communicationResponse != null) return communicationResponse;
    // Identidad autenticada con JWT (tarea 2 · chofer A, issue #3).
    final identityResponse = await identity?.handle(request);
    if (identityResponse != null) return identityResponse;
    // Recorridos del chofer con JWT (tarea 3 · chofer B, issue #4).
    final operationsResponse = await operations?.handle(request);
    if (operationsResponse != null) return operationsResponse;
    // Gestión de choferes por administración (tarea 2 · chofer A, issue #3).
    final driversResponse = await drivers?.handle(request);
    if (driversResponse != null) return driversResponse;
    final privateResponse = await privateCommunication?.handle(request);
    if (privateResponse != null) return privateResponse;
    final catalogResponse = await catalog?.handle(request);
    if (catalogResponse != null) return catalogResponse;
    return _json(404, {
      'error': {'code': 'not_found', 'message': 'Recurso no disponible'},
    });
  };
}

Response _json(int status, Object body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json; charset=utf-8'},
);
