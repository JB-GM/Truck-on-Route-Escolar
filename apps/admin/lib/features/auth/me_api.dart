import 'dart:convert';

import 'package:http/http.dart' as http;

/// Identidad de `GET /api/v1/me` (specs/02-contrato.md).
class AdminIdentity {
  const AdminIdentity({
    required this.id,
    required this.name,
    required this.role,
    this.driverId,
  });

  factory AdminIdentity.fromJson(Map<String, Object?> json) => AdminIdentity(
    id: json['id']! as String,
    name: (json['name'] as String?) ?? '',
    role: json['role']! as String,
    driverId: json['driver_id'] as String?,
  );

  final String id;
  final String name;
  final String role;
  final String? driverId;

  /// El rol lo decide la API a partir del token verificado, no Flutter.
  bool get isAdmin => role == 'administrador';
}

/// 401: token ausente, vencido o inválido.
class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

/// 403: identidad válida sin permiso (por ejemplo, perfil desactivado).
class AccessDeniedException implements Exception {
  const AccessDeniedException();
}

/// Sin conexión, 5xx o respuesta inesperada.
class ApiUnavailableException implements Exception {
  const ApiUnavailableException();
}

/// Cliente de `/api/v1/me`. Nunca registra el token.
class MeApi {
  MeApi({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  factory MeApi.fromEnvironment() => MeApi(
    baseUrl: Uri.parse(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8090',
      ),
    ),
  );

  final Uri baseUrl;
  final http.Client _client;

  Future<AdminIdentity> fetch(String accessToken) async {
    final http.Response response;
    try {
      response = await _client
          .get(
            baseUrl.resolve('/api/v1/me'),
            headers: {
              'authorization': 'Bearer $accessToken',
              'accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));
    } on Object {
      throw const ApiUnavailableException();
    }
    switch (response.statusCode) {
      case 200:
        try {
          final body = jsonDecode(utf8.decode(response.bodyBytes));
          return AdminIdentity.fromJson(body as Map<String, Object?>);
        } on Object {
          throw const ApiUnavailableException();
        }
      case 401:
        throw const SessionExpiredException();
      case 403:
        throw const AccessDeniedException();
      default:
        throw const ApiUnavailableException();
    }
  }
}
