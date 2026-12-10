import 'package:truck_on_route_api/src/modules/identity/driver_profile.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_repository.dart';
import 'package:truck_on_route_api/src/modules/identity/keycloak_admin_client.dart';

/// Keycloak en memoria para probar la gestión de choferes.
class FakeIdentityProvider implements IdentityProvider {
  final accounts = <String, Map<String, Object?>>{};
  final deleted = <String>[];
  bool conflict = false;
  bool failCreate = false;
  bool failUpdate = false;
  bool failDelete = false;
  bool failResetPassword = false;
  String? lastPassword;
  String? lastResetPassword;
  var _next = 0;

  @override
  Future<String> createDriverAccount({
    required String username,
    required String name,
    required String temporaryPassword,
  }) async {
    if (conflict) throw const IdentityConflictException();
    if (failCreate) throw const IdentityProviderException('caída');
    lastPassword = temporaryPassword;
    final id = 'kc-${++_next}';
    accounts[id] = {'username': username, 'name': name, 'enabled': true};
    return id;
  }

  @override
  Future<void> updateAccount(
    String userId, {
    String? name,
    bool? enabled,
  }) async {
    if (failUpdate) throw const IdentityProviderException('caída');
    final account = accounts[userId]!;
    if (name != null) account['name'] = name;
    if (enabled != null) account['enabled'] = enabled;
  }

  @override
  Future<void> deleteAccount(String userId) async {
    if (failDelete) throw const IdentityProviderException('caída');
    deleted.add(userId);
    accounts.remove(userId);
  }

  @override
  Future<void> resetDriverPassword(String userId, String newPassword) async {
    if (failResetPassword) throw const IdentityProviderException('caída');
    lastResetPassword = newPassword;
  }
}

/// Tabla drivers en memoria.
class FakeDriversStore implements DriversStore {
  final rows = <String, DriverProfile>{};
  bool failInsert = false;
  bool failUpdate = false;
  var _next = 0;

  @override
  Future<List<DriverProfile>> list() async => rows.values.toList();

  @override
  Future<DriverProfile?> findById(String id) async => rows[id];

  @override
  Future<DriverProfile> insert({
    required String keycloakId,
    required String username,
    required String name,
    required String phone,
  }) async {
    if (failInsert) throw StateError('insert falló');
    final id =
        '00000000-0000-4000-8000-${(++_next).toString().padLeft(12, '0')}';
    return rows[id] = DriverProfile(
      id: id,
      keycloakId: keycloakId,
      username: username,
      name: name,
      phone: phone,
      active: true,
    );
  }

  @override
  Future<DriverProfile?> update(
    String id, {
    String? username,
    String? name,
    String? phone,
    bool? active,
  }) async {
    if (failUpdate) throw StateError('update falló');
    final current = rows[id];
    if (current == null) return null;
    return rows[id] = DriverProfile(
      id: id,
      keycloakId: current.keycloakId,
      username: username ?? current.username,
      name: name ?? current.name,
      phone: phone ?? current.phone,
      active: active ?? current.active,
    );
  }
}
