import 'dart:convert';

import 'package:flutter/foundation.dart' show VoidCallback;

import 'package:http/http.dart' as http;

/// Recurso `Driver` de specs/02-contrato.md. Nunca incluye contraseñas.
class Driver {
  const Driver({
    required this.id,
    required this.keycloakId,
    required this.username,
    required this.name,
    required this.phone,
    required this.active,
  });

  factory Driver.fromJson(Map<String, Object?> json) => Driver(
    id: json['id']! as String,
    keycloakId: json['keycloak_id']! as String,
    username: (json['username'] as String?) ?? '',
    name: json['name']! as String,
    phone: json['phone']! as String,
    active: json['active']! as bool,
  );

  final String id;
  final String keycloakId;
  final String username;
  final String name;
  final String phone;
  final bool active;
}

/// Resultado de crear un chofer. [temporaryPassword] se muestra una sola vez
/// al administrador y no se guarda en ningún lado.
class CreatedDriver {
  const CreatedDriver(this.driver, this.temporaryPassword);

  final Driver driver;
  final String temporaryPassword;
}

/// Error de la API con un mensaje listo para mostrar en la interfaz.
class DriversApiException implements Exception {
  const DriversApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

/// Cliente de `/api/v1/drivers` (solo administrador). Nunca registra el
/// token ni la contraseña temporal.
class DriversApi {
  DriversApi({
    required this.baseUrl,
    required this.accessToken,
    this.onExpired,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Usa API_BASE_URL (dart-define), igual que `/me` en el login.
  factory DriversApi.fromEnvironment(
    Future<String?> Function() accessToken, {
    VoidCallback? onExpired,
  }) => DriversApi(
    baseUrl: Uri.parse(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8090',
      ),
    ),
    accessToken: accessToken,
    onExpired: onExpired,
  );

  final Uri baseUrl;

  /// Token vigente de la sesión del administrador (solo en memoria).
  final Future<String?> Function() accessToken;
  final http.Client _client;
  final VoidCallback? onExpired;
  void close() => _client.close();

  Future<List<Driver>> list() async {
    final body = await _send('GET', '/api/v1/drivers');
    final items = (body as Map<String, Object?>)['items']! as List;
    return [
      for (final item in items) Driver.fromJson(item as Map<String, Object?>),
    ];
  }

  Future<CreatedDriver> create({
    required String username,
    required String name,
    required String phone,
  }) async {
    final body = await _send(
      'POST',
      '/api/v1/drivers',
      json: {'username': username, 'name': name, 'phone': phone},
    ) as Map<String, Object?>;
    return CreatedDriver(
      Driver.fromJson(body['driver']! as Map<String, Object?>),
      body['temporary_password']! as String,
    );
  }

  /// Genera y establece una nueva contraseña; la devuelve una sola vez.
  Future<String> resetPassword(String id) async {
    final body = await _send(
      'POST',
      '/api/v1/drivers/${Uri.encodeComponent(id)}/reset-password',
    ) as Map<String, Object?>;
    return body['temporary_password']! as String;
  }

  /// Solo los campos no nulos; `active: false` desactiva perfil y cuenta.
  Future<Driver> update(
    String id, {
    String? name,
    String? phone,
    bool? active,
  }) async {
    final body = await _send(
      'PATCH',
      '/api/v1/drivers/${Uri.encodeComponent(id)}',
      json: {'name': ?name, 'phone': ?phone, 'active': ?active},
    );
    return Driver.fromJson(body as Map<String, Object?>);
  }

  Future<Object?> _send(String method, String path, {Object? json}) async {
    String? token;
    try {
      token = await accessToken();
    } catch (_) {
      throw const DriversApiException(
        0,
        'No se pudo renovar el acceso. Revisa la conexión.',
      );
    }
    if (token == null || token.isEmpty) {
      onExpired?.call();
      throw const DriversApiException(
        401,
        'Tu sesión venció. Inicia sesión de nuevo.',
      );
    }
    final request = http.Request(method, baseUrl.resolve(path))
      ..headers['authorization'] = 'Bearer $token'
      ..headers['accept'] = 'application/json';
    if (json != null) {
      request
        ..headers['content-type'] = 'application/json; charset=utf-8'
        ..bodyBytes = utf8.encode(jsonEncode(json));
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      );
    } on Object {
      throw const DriversApiException(
        0,
        'No hay conexión con la API. Intenta de nuevo.',
      );
    }
    Object? decoded;
    try {
      decoded = response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (response.statusCode == 401) onExpired?.call();
    throw DriversApiException(
      response.statusCode,
      _message(response.statusCode, decoded),
    );
  }

  static String _message(int status, Object? body) {
    final error = body is Map ? body['error'] : null;
    final apiMessage = error is Map ? error['message'] : null;
    return switch (status) {
      400 when apiMessage is String => apiMessage,
      400 => 'Revisa los datos del formulario.',
      401 => 'Tu sesión venció. Inicia sesión de nuevo.',
      403 => 'Tu cuenta no tiene permiso para administrar choferes.',
      404 => 'El chofer ya no existe.',
      409 => 'Ese nombre de usuario ya existe. Elige otro.',
      _ => 'El servicio no está disponible. Intenta más tarde.',
    };
  }
}
