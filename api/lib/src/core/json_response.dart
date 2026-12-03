import 'dart:convert';

import 'package:shelf/shelf.dart';

/// Respuesta JSON con el tipo de contenido común de la API.
Response jsonResponse(int status, Object? body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Error con el formato del contrato:
/// `{"error":{"code":"...","message":"..."}}`.
Response errorResponse(int status, String code, String message) =>
    jsonResponse(status, {
      'error': {'code': code, 'message': message},
    });
