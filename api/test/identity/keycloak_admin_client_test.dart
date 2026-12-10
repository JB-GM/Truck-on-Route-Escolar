import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/identity/keycloak_admin_client.dart';

/// Keycloak falso en un puerto local para comprobar las peticiones reales.
class _FakeKeycloak {
  late HttpServer server;
  final requests =
      <({String method, String path, String? auth, String body})>[];
  final users = <String, Map<String, Object?>>{};
  bool conflict = false;
  bool failRoleMapping = false;

  Uri get url => Uri.parse('http://${server.address.host}:${server.port}');

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    final body = await utf8.decodeStream(request);
    final path = request.uri.path;
    requests.add((
      method: request.method,
      path: path,
      auth: request.headers.value('authorization'),
      body: body,
    ));
    final response = request.response;
    void json(int status, Object value) {
      response.statusCode = status;
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode(value));
    }

    if (path == '/realms/truck/protocol/openid-connect/token') {
      final form = Uri.splitQueryString(body);
      if (form['client_secret'] == 'secreto-de-prueba') {
        json(200, {'access_token': 'token-servicio', 'expires_in': 300});
      } else {
        json(401, {'error': 'unauthorized_client'});
      }
    } else if (request.method == 'POST' &&
        path == '/admin/realms/truck/users') {
      if (conflict) {
        json(409, {'errorMessage': 'User exists with same username'});
      } else {
        users['u1'] = jsonDecode(body) as Map<String, Object?>;
        response.statusCode = 201;
        response.headers.set('location', '$url/admin/realms/truck/users/u1');
      }
    } else if (path.endsWith('/role-mappings/realm/available')) {
      json(200, [
        {'id': 'role-0', 'name': 'offline_access'},
        {'id': 'role-1', 'name': 'chofer'},
      ]);
    } else if (path.endsWith('/role-mappings/realm')) {
      response.statusCode = failRoleMapping ? 500 : 204;
    } else if (path == '/admin/realms/truck/users/u1') {
      switch (request.method) {
        case 'GET':
          json(200, {'id': 'u1', ...?users['u1']});
        case 'PUT':
          users['u1'] = jsonDecode(body) as Map<String, Object?>;
          response.statusCode = 204;
        case 'DELETE':
          users.remove('u1');
          response.statusCode = 204;
      }
    } else if (path == '/admin/realms/truck/users/u1/reset-password') {
      users['u1_password'] = jsonDecode(body) as Map<String, Object?>;
      response.statusCode = 204;
    } else {
      response.statusCode = 404;
    }
    await response.close();
  }
}

void main() {
  late _FakeKeycloak keycloak;
  late KeycloakAdminClient client;

  setUp(() async {
    keycloak = _FakeKeycloak();
    await keycloak.start();
    client = KeycloakAdminClient(
      baseUrl: keycloak.url,
      realm: 'truck',
      clientId: 'truck-api-service',
      clientSecret: 'secreto-de-prueba',
    );
  });

  tearDown(() => keycloak.server.close(force: true));

  test('crea la cuenta con contraseña temporal y rol chofer', () async {
    final id = await client.createDriverAccount(
      username: 'chofer.uno',
      name: 'José Chofer',
      temporaryPassword: 'Temporal-1234567890',
    );
    expect(id, 'u1');

    final token = keycloak.requests.first;
    expect(
      Uri.splitQueryString(token.body),
      containsPair('grant_type', 'client_credentials'),
    );

    final user = keycloak.users['u1']!;
    expect(user['username'], 'chofer.uno');
    expect(user['firstName'], 'José Chofer');
    expect(user['enabled'], isTrue);
    expect(user['requiredActions'], ['UPDATE_PASSWORD']);
    expect(user['credentials'], [
      {'type': 'password', 'value': 'Temporal-1234567890', 'temporary': true},
    ]);

    final mapping = keycloak.requests.singleWhere(
      (r) => r.path.endsWith('/role-mappings/realm'),
    );
    expect(jsonDecode(mapping.body), [
      {'id': 'role-1', 'name': 'chofer'},
    ]);
    for (final request in keycloak.requests.skip(1)) {
      expect(request.auth, 'Bearer token-servicio');
    }
  });

  test('reutiliza el token de servicio mientras es válido', () async {
    await client.createDriverAccount(
      username: 'a.b',
      name: 'A',
      temporaryPassword: 'x' * 20,
    );
    await client.updateAccount('u1', enabled: false);
    final tokenCalls = keycloak.requests.where(
      (r) => r.path.endsWith('/openid-connect/token'),
    );
    expect(tokenCalls, hasLength(1));
  });

  test('username repetido lanza conflicto', () async {
    keycloak.conflict = true;
    await expectLater(
      client.createDriverAccount(
        username: 'a.b',
        name: 'A',
        temporaryPassword: 'x' * 20,
      ),
      throwsA(isA<IdentityConflictException>()),
    );
  });

  test('si falla el rol elimina la cuenta recién creada', () async {
    keycloak.failRoleMapping = true;
    await expectLater(
      client.createDriverAccount(
        username: 'a.b',
        name: 'A',
        temporaryPassword: 'x' * 20,
      ),
      throwsA(isA<IdentityProviderException>()),
    );
    expect(keycloak.users, isEmpty);
  });

  test('updateAccount conserva los demás campos', () async {
    await client.createDriverAccount(
      username: 'a.b',
      name: 'A',
      temporaryPassword: 'x' * 20,
    );
    await client.updateAccount('u1', name: 'Nuevo', enabled: false);
    final user = keycloak.users['u1']!;
    expect(user['firstName'], 'Nuevo');
    expect(user['enabled'], isFalse);
    expect(user['username'], 'a.b');
  });

  test('secreto incorrecto falla sin mostrar el secreto', () async {
    final wrong = KeycloakAdminClient(
      baseUrl: keycloak.url,
      realm: 'truck',
      clientId: 'truck-api-service',
      clientSecret: 'secreto-incorrecto',
    );
    await expectLater(
      wrong.deleteAccount('u1'),
      throwsA(
        isA<IdentityProviderException>().having(
          (e) => e.toString(),
          'mensaje',
          isNot(contains('secreto')),
        ),
      ),
    );
  });

  test('Keycloak inaccesible lanza IdentityProviderException', () async {
    await keycloak.server.close(force: true);
    await expectLater(
      client.deleteAccount('u1'),
      throwsA(isA<IdentityProviderException>()),
    );
  });

  test('resetDriverPassword envía temporary:true (spec 20)', () async {
    await client.createDriverAccount(
      username: 'chofer.reset',
      name: 'Reset',
      temporaryPassword: 'x' * 20,
    );
    await client.resetDriverPassword('u1', 'Nueva-Pass-9999!');
    final creds = keycloak.users['u1_password']!;
    expect(
      creds['temporary'],
      isTrue,
      reason: 'El chofer debe cambiar la contraseña al entrar',
    );
    expect(creds['value'], 'Nueva-Pass-9999!');
  });
}
