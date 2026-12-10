import 'dart:convert';
import 'dart:io';

/// El username ya existe en Keycloak.
class IdentityConflictException implements Exception {
  const IdentityConflictException();
}

/// Keycloak no respondió como se esperaba. El mensaje no incluye secretos.
class IdentityProviderException implements Exception {
  const IdentityProviderException(this.message);

  final String message;

  @override
  String toString() => 'IdentityProviderException: $message';
}

/// Operaciones de cuentas que necesita la gestión de choferes.
abstract interface class IdentityProvider {
  /// Crea la cuenta con rol chofer, contraseña temporal y cambio obligatorio
  /// de contraseña al primer login. Devuelve el id (sub) de Keycloak.
  Future<String> createDriverAccount({
    required String username,
    required String name,
    required String temporaryPassword,
  });

  /// Cambia el nombre visible y/o habilita o deshabilita la cuenta.
  Future<void> updateAccount(String userId, {String? name, bool? enabled});

  /// Restablece la contraseña del chofer. La nueva contraseña es temporal;
  /// Keycloak obliga al chofer a cambiarla al primer login.
  Future<void> resetDriverPassword(String userId, String newPassword);

  /// Elimina una cuenta recién creada (reversión ante fallos).
  Future<void> deleteAccount(String userId);
}

/// Cliente de la API de administración de Keycloak con el cliente de
/// servicio confidencial (client credentials, spec 20).
///
/// El secreto y las contraseñas temporales nunca se registran ni se
/// incluyen en los mensajes de error.
class KeycloakAdminClient implements IdentityProvider {
  KeycloakAdminClient({
    required Uri baseUrl,
    required this.realm,
    required this.clientId,
    required this.clientSecret,
    HttpClient? httpClient,
  }) : _base = baseUrl.path.endsWith('/')
           ? baseUrl
           : baseUrl.replace(path: '${baseUrl.path}/'),
       _http = httpClient ?? HttpClient();

  final String realm;
  final String clientId;
  final String clientSecret;
  final Uri _base;
  final HttpClient _http;

  String? _token;
  DateTime _tokenExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);

  static const _timeout = Duration(seconds: 10);

  Uri _admin(String path) => _base.resolve('admin/realms/$realm/$path');

  @override
  Future<String> createDriverAccount({
    required String username,
    required String name,
    required String temporaryPassword,
  }) async {
    final created = await _send(
      'POST',
      _admin('users'),
      json: {
        'username': username,
        'enabled': true,
        'firstName': name,
        'requiredActions': ['UPDATE_PASSWORD'],
        'credentials': [
          {'type': 'password', 'value': temporaryPassword, 'temporary': true},
        ],
      },
    );
    if (created.status == 409) throw const IdentityConflictException();
    final location = created.location;
    if (created.status != 201 || location == null) {
      throw IdentityProviderException(
        'Keycloak no creó la cuenta (HTTP ${created.status})',
      );
    }
    final userId = Uri.parse(location).pathSegments.last;
    try {
      await _assignRealmRole(userId, 'chofer');
    } on Object {
      await _tryDelete(userId);
      rethrow;
    }
    return userId;
  }

  /// Usa los roles disponibles para el usuario: basta con manage-users,
  /// view-users y query-users (spec 20), sin permisos de lectura del realm.
  Future<void> _assignRealmRole(String userId, String role) async {
    final available = await _send(
      'GET',
      _admin('users/$userId/role-mappings/realm/available'),
    );
    if (available.status != 200) {
      throw IdentityProviderException(
        'No se leyeron los roles disponibles (HTTP ${available.status})',
      );
    }
    final roles = (jsonDecode(available.body) as List)
        .whereType<Map<String, Object?>>()
        .where((r) => r['name'] == role)
        .toList();
    if (roles.isEmpty) {
      throw IdentityProviderException('No existe el rol $role en el realm');
    }
    final mapped = await _send(
      'POST',
      _admin('users/$userId/role-mappings/realm'),
      json: [roles.first],
    );
    if (mapped.status != 204) {
      throw IdentityProviderException(
        'No se asignó el rol $role (HTTP ${mapped.status})',
      );
    }
  }

  @override
  Future<void> updateAccount(
    String userId, {
    String? name,
    bool? enabled,
  }) async {
    if (name == null && enabled == null) return;
    // Se lee la representación completa para no borrar otros campos.
    final current = await _send('GET', _admin('users/$userId'));
    if (current.status != 200) {
      throw IdentityProviderException(
        'No se encontró la cuenta (HTTP ${current.status})',
      );
    }
    final user = jsonDecode(current.body) as Map<String, Object?>;
    if (name != null) user['firstName'] = name;
    if (enabled != null) user['enabled'] = enabled;
    final updated = await _send('PUT', _admin('users/$userId'), json: user);
    if (updated.status != 204) {
      throw IdentityProviderException(
        'No se actualizó la cuenta (HTTP ${updated.status})',
      );
    }
  }

  @override
  Future<void> resetDriverPassword(String userId, String newPassword) async {
    final response = await _send(
      'PUT',
      _admin('users/$userId/reset-password'),
      json: {'type': 'password', 'value': newPassword, 'temporary': true},
    );
    if (response.status != 204) {
      throw IdentityProviderException(
        'No se cambió la contraseña (HTTP ${response.status})',
      );
    }
  }

  @override
  Future<void> deleteAccount(String userId) async {
    final deleted = await _send('DELETE', _admin('users/$userId'));
    if (deleted.status != 204 && deleted.status != 404) {
      throw IdentityProviderException(
        'No se eliminó la cuenta (HTTP ${deleted.status})',
      );
    }
  }

  Future<void> _tryDelete(String userId) async {
    try {
      await deleteAccount(userId);
    } on Object {
      // Quien llama informa el fallo original.
    }
  }

  Future<String> _accessToken() async {
    final now = DateTime.now();
    final cached = _token;
    if (cached != null && now.isBefore(_tokenExpiresAt)) return cached;
    final response = await _send(
      'POST',
      _base.resolve('realms/$realm/protocol/openid-connect/token'),
      form: {
        'grant_type': 'client_credentials',
        'client_id': clientId,
        'client_secret': clientSecret,
      },
      authenticated: false,
    );
    if (response.status != 200) {
      throw IdentityProviderException(
        'El cliente de servicio no obtuvo token (HTTP ${response.status})',
      );
    }
    final body = jsonDecode(response.body) as Map<String, Object?>;
    final token = body['access_token'];
    if (token is! String) {
      throw const IdentityProviderException('Respuesta de token inválida');
    }
    final expiresIn = (body['expires_in'] as num?)?.toInt() ?? 60;
    _token = token;
    _tokenExpiresAt = now.add(
      Duration(seconds: expiresIn > 20 ? expiresIn - 10 : 5),
    );
    return token;
  }

  Future<_HttpResult> _send(
    String method,
    Uri uri, {
    Object? json,
    Map<String, String>? form,
    bool authenticated = true,
  }) async {
    try {
      final token = authenticated ? await _accessToken() : null;
      final request = await _http.openUrl(method, uri).timeout(_timeout);
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (json != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(json)));
      } else if (form != null) {
        request.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
          charset: 'utf-8',
        );
        request.add(utf8.encode(Uri(queryParameters: form).query));
      }
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decodeStream(response).timeout(_timeout);
      return _HttpResult(
        response.statusCode,
        body,
        response.headers.value(HttpHeaders.locationHeader),
      );
    } on IdentityProviderException {
      rethrow;
    } on Object catch (error) {
      throw IdentityProviderException(
        'Keycloak no disponible (${error.runtimeType})',
      );
    }
  }
}

class _HttpResult {
  const _HttpResult(this.status, this.body, this.location);

  final int status;
  final String body;
  final String? location;
}
