import 'dart:math';

import 'driver_profile.dart';
import 'drivers_repository.dart';
import 'keycloak_admin_client.dart';

class DriverValidationException implements Exception {
  const DriverValidationException(this.message);

  final String message;
}

class DriverConflictException implements Exception {
  const DriverConflictException();
}

class DriverNotFoundException implements Exception {
  const DriverNotFoundException();
}

/// Keycloak o PostgreSQL fallaron; nunca lleva secretos ni SQL.
class DriverDependencyException implements Exception {
  const DriverDependencyException();
}

/// Resultado de crear un chofer. [temporaryPassword] se muestra una sola
/// vez al administrador y nunca se guarda ni se registra.
class CreatedDriver {
  const CreatedDriver(this.driver, this.temporaryPassword);

  final DriverProfile driver;
  final String temporaryPassword;
}

const _passwordAlphabet =
    'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789-_.!@#%';

/// Contraseña temporal de 20 caracteres con un generador criptográfico.
String generateTemporaryPassword({Random? random, int length = 20}) {
  final source = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < length; i++)
      _passwordAlphabet.codeUnitAt(source.nextInt(_passwordAlphabet.length)),
  ]);
}

final _username = RegExp(r'^[a-zA-Z0-9._-]{3,50}$');
final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Gestión de choferes desde administración (spec 20, entrega 4).
///
/// Mantiene coherentes la cuenta de Keycloak y el perfil en `drivers`.
class DriversService {
  DriversService({
    required this.store,
    required this.identity,
    String Function()? passwordGenerator,
    void Function(String message)? log,
  }) : _newPassword = passwordGenerator ?? generateTemporaryPassword,
       _log = log ?? ((_) {});

  final DriversStore store;
  final IdentityProvider identity;
  final String Function() _newPassword;
  final void Function(String message) _log;

  Future<List<DriverProfile>> list() => _guard(store.list);

  /// POST /drivers: `username`, `name` y `phone`, sin contraseña.
  Future<CreatedDriver> create(Map<String, Object?> body) async {
    _onlyFields(body, const {'username', 'name', 'phone'});
    final username = _text(body, 'username', 3, 50);
    if (!_username.hasMatch(username)) {
      throw const DriverValidationException(
        'username solo admite letras, números, punto, guion y guion bajo',
      );
    }
    final name = _text(body, 'name', 1, 100);
    final phone = _text(body, 'phone', 1, 30);

    final password = _newPassword();
    final String keycloakId;
    try {
      keycloakId = await identity.createDriverAccount(
        username: username,
        name: name,
        temporaryPassword: password,
      );
    } on IdentityConflictException {
      throw const DriverConflictException();
    } on Object catch (error) {
      _log('No se creó la cuenta en Keycloak: ${_cause(error)}');
      throw const DriverDependencyException();
    }

    try {
      final driver = await store.insert(
        keycloakId: keycloakId,
        username: username,
        name: name,
        phone: phone,
      );
      return CreatedDriver(driver, password);
    } on Object catch (error) {
      _log('No se guardó el perfil del chofer: ${_cause(error)}');
      try {
        await identity.deleteAccount(keycloakId);
      } on Object {
        _log(
          'Perfil no guardado y cuenta Keycloak $keycloakId sin revertir: '
          'eliminarla manualmente (docs/IDENTIDAD.md).',
        );
      }
      throw const DriverDependencyException();
    }
  }

  /// POST /drivers/{id}/reset-password: genera y establece nueva contraseña.
  Future<String> resetPassword(String id) async {
    if (!_uuid.hasMatch(id)) throw const DriverNotFoundException();
    final current = await _guard(() => store.findById(id));
    if (current == null) throw const DriverNotFoundException();
    final password = _newPassword();
    try {
      await identity.resetDriverPassword(current.keycloakId, password);
    } on Object catch (error) {
      _log('No se restableció la contraseña en Keycloak: ${_cause(error)}');
      throw const DriverDependencyException();
    }
    return password;
  }

  /// PATCH /drivers/{id}: `username`, `name`, `phone` y/o `active`.
  Future<DriverProfile> update(String id, Map<String, Object?> body) async {
    if (!_uuid.hasMatch(id)) throw const DriverNotFoundException();
    _onlyFields(body, const {
      'username',
      'name',
      'phone',
      'active',
    }, requireAll: false);
    if (body.isEmpty) {
      throw const DriverValidationException('Envía al menos un campo');
    }
    final username = body.containsKey('username')
        ? _text(body, 'username', 3, 50)
        : null;
    if (username != null && !_username.hasMatch(username)) {
      throw const DriverValidationException(
        'username solo admite letras, números, punto, guion y guion bajo',
      );
    }
    final name = body.containsKey('name') ? _text(body, 'name', 1, 100) : null;
    final phone = body.containsKey('phone')
        ? _text(body, 'phone', 1, 30)
        : null;
    final active = body['active'];
    if (body.containsKey('active') && active is! bool) {
      throw const DriverValidationException('active debe ser true o false');
    }

    final current = await _guard(() => store.findById(id));
    if (current == null) throw const DriverNotFoundException();

    final newName = name != null && name != current.name ? name : null;
    final newEnabled = active is bool && active != current.active
        ? active
        : null;
    if (newName != null || newEnabled != null) {
      try {
        await identity.updateAccount(
          current.keycloakId,
          name: newName,
          enabled: newEnabled,
        );
      } on Object catch (error) {
        _log('No se actualizó la cuenta en Keycloak: ${_cause(error)}');
        throw const DriverDependencyException();
      }
    }

    try {
      final updated = await store.update(
        id,
        username: username,
        name: name,
        phone: phone,
        active: active is bool ? active : null,
      );
      if (updated == null) throw const DriverNotFoundException();
      return updated;
    } on DriverNotFoundException {
      rethrow;
    } on Object catch (error) {
      _log('No se actualizó el perfil del chofer: ${_cause(error)}');
      if (newName != null || newEnabled != null) {
        try {
          await identity.updateAccount(
            current.keycloakId,
            name: newName == null ? null : current.name,
            enabled: newEnabled == null ? null : current.active,
          );
        } on Object {
          _log(
            'Cuenta Keycloak ${current.keycloakId} actualizada sin perfil: '
            'revisar manualmente (docs/IDENTIDAD.md).',
          );
        }
      }
      throw const DriverDependencyException();
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object catch (error) {
      _log('Fallo al leer choferes: ${_cause(error)}');
      throw const DriverDependencyException();
    }
  }

  /// Causa breve para el log del servidor. Nunca incluye contraseñas: la
  /// temporal solo viaja en la petición a Keycloak y no en los errores.
  static String _cause(Object error) {
    if (error is IdentityProviderException) return error.message;
    final text = error.toString().split('\n').first;
    return '${error.runtimeType}: '
        '${text.length > 200 ? text.substring(0, 200) : text}';
  }

  static void _onlyFields(
    Map<String, Object?> body,
    Set<String> allowed, {
    bool requireAll = true,
  }) {
    final unknown = body.keys.where((key) => !allowed.contains(key));
    if (unknown.isNotEmpty) {
      throw DriverValidationException('Campo no permitido: ${unknown.first}');
    }
    if (requireAll) {
      for (final field in allowed) {
        if (!body.containsKey(field)) {
          throw DriverValidationException('Falta el campo $field');
        }
      }
    }
  }

  static String _text(
    Map<String, Object?> body,
    String field,
    int min,
    int max,
  ) {
    final value = body[field];
    if (value is! String) {
      throw DriverValidationException('$field debe ser texto');
    }
    final text = value.trim();
    if (text.length < min || text.length > max) {
      throw DriverValidationException(
        '$field debe tener entre $min y $max caracteres',
      );
    }
    return text;
  }
}
