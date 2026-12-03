import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import 'catalog_service.dart';
import '../operations/service_rules.dart';
import 'catalog_validation.dart';

class CatalogController {
  CatalogController({required this.verifier, required this.service});
  final TokenVerifier verifier;
  final CatalogService service;
  Future<Response?> handle(Request request) async {
    final path = request.url.pathSegments;
    if (path.length < 3 ||
        path.length > 4 ||
        path[0] != 'api' ||
        path[1] != 'v1' ||
        !{'trucks', 'routes', 'services'}.contains(path[2])) {
      return null;
    }
    return withUser(request, verifier, (user) async {
      try {
        final data = <String, dynamic>{};
        if (request.method == 'POST' || request.method == 'PATCH') {
          if (request.mimeType != 'application/json') {
            invalid('Usa Content-Type application/json.');
          }
          final bytes = <int>[];
          await for (final chunk in request.read()) {
            bytes.addAll(chunk);
            if (bytes.length > 262144) {
              invalid('El cuerpo es demasiado grande.');
            }
          }
          final parsed = jsonDecode(utf8.decode(bytes));
          if (parsed is! Map<String, dynamic>) {
            invalid('El cuerpo debe ser un objeto JSON.');
          }
          data.addAll(parsed);
        }
        final result = await service.execute(
          path[2],
          request.method,
          path.length == 4 ? path[3] : null,
          data,
          day: request.url.queryParameters['date'],
        );
        return jsonResponse(request.method == 'POST' ? 201 : 200, result);
      } on CatalogError catch (error) {
        return errorResponse(error.status, error.code, error.message);
      } on ServiceRuleException catch (e) {
        return errorResponse(e.statusCode, e.code, e.message);
      } on FormatException {
        return errorResponse(400, 'validation_error', 'JSON inválido.');
      } on ServerException catch (error) {
        if (error.code == '23505') {
          return errorResponse(
            409,
            'conflict',
            'La matrícula o asignación ya está registrada.',
          );
        }
        return errorResponse(
          503,
          'dependency_unavailable',
          'Servicio de datos no disponible.',
        );
      } catch (_) {
        return errorResponse(
          503,
          'dependency_unavailable',
          'Servicio de datos no disponible.',
        );
      }
    }, anyOf: const {roleAdmin});
  }
}
