import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_controller.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_service.dart';

import '../support/fake_drivers.dart';
import '../support/tokens.dart';

void main() {
  late FakeIdentityProvider identity;
  late FakeDriversStore store;
  late DriversController controller;

  final adminToken = signedToken(
    claims(sub: 'sub-admin', roles: ['administrador']),
  );
  final driverToken = signedToken(claims());

  setUp(() {
    identity = FakeIdentityProvider();
    store = FakeDriversStore();
    controller = DriversController(
      verifier: JwtVerifier(
        issuer: testIssuer,
        audience: testAudience,
        keyStore: testKeyStore(),
        clock: () => testNow,
      ),
      service: DriversService(store: store, identity: identity),
    );
  });

  Future<Response> call(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async => (await controller.handle(
    Request(
      method,
      Uri.parse('http://localhost/$path'),
      headers: {'authorization': ?(token == null ? null : 'Bearer $token')},
      body: body == null ? null : (body is String ? body : jsonEncode(body)),
    ),
  ))!;

  Future<Map<String, Object?>> json(Response response) async =>
      jsonDecode(await response.readAsString()) as Map<String, Object?>;

  final newDriver = {
    'username': 'chofer.uno',
    'name': 'Chofer Uno',
    'phone': '7760000000',
  };

  test('ignora rutas y métodos ajenos', () async {
    for (final (method, path) in [
      ('GET', 'api/v1/me'),
      ('DELETE', 'api/v1/drivers/00000000-0000-4000-8000-000000000001'),
      ('PUT', 'api/v1/drivers'),
    ]) {
      final request = Request(method, Uri.parse('http://localhost/$path'));
      expect(await controller.handle(request), isNull, reason: path);
    }
  });

  test('sin token responde 401 y un chofer recibe 403', () async {
    expect((await call('GET', 'api/v1/drivers')).statusCode, 401);
    expect(
      (await call('GET', 'api/v1/drivers', token: driverToken)).statusCode,
      403,
    );
    expect(
      (await call(
        'POST',
        'api/v1/drivers',
        token: driverToken,
        body: newDriver,
      )).statusCode,
      403,
    );
    expect(identity.accounts, isEmpty);
  });

  test('POST crea chofer: 201, contraseña una vez y sin caché', () async {
    final response = await call(
      'POST',
      'api/v1/drivers',
      token: adminToken,
      body: newDriver,
    );
    expect(response.statusCode, 201);
    expect(response.headers['cache-control'], 'no-store');
    final body = await json(response);
    final driver = body['driver']! as Map<String, Object?>;
    expect(driver.keys, {
      'id',
      'keycloak_id',
      'username',
      'name',
      'phone',
      'active',
    });
    expect(driver['active'], isTrue);
    expect(body['temporary_password'], identity.lastPassword);
    expect(
      (body['temporary_password']! as String).length,
      greaterThanOrEqualTo(16),
    );
  });

  test('GET lista los perfiles sin contraseñas', () async {
    await call('POST', 'api/v1/drivers', token: adminToken, body: newDriver);
    final response = await call('GET', 'api/v1/drivers', token: adminToken);
    expect(response.statusCode, 200);
    final text = await response.readAsString();
    expect(text, isNot(contains(identity.lastPassword!)));
    final items = (jsonDecode(text) as Map)['items'] as List;
    expect(items, hasLength(1));
  });

  test('POST valida el cuerpo: 400', () async {
    for (final body in [
      'no es json',
      [1, 2],
      {...newDriver, 'password': 'secreta'},
    ]) {
      final response = await call(
        'POST',
        'api/v1/drivers',
        token: adminToken,
        body: body,
      );
      expect(response.statusCode, 400, reason: '$body');
      expect(
        (await json(response))['error'],
        containsPair('code', 'validation_error'),
      );
    }
  });

  test('username existente responde 409', () async {
    identity.conflict = true;
    final response = await call(
      'POST',
      'api/v1/drivers',
      token: adminToken,
      body: newDriver,
    );
    expect(response.statusCode, 409);
    expect((await json(response))['error'], containsPair('code', 'conflict'));
  });

  test('PATCH desactiva y 404 si no existe', () async {
    final created = await json(
      await call('POST', 'api/v1/drivers', token: adminToken, body: newDriver),
    );
    final id = (created['driver']! as Map)['id'];
    final response = await call(
      'PATCH',
      'api/v1/drivers/$id',
      token: adminToken,
      body: {'active': false},
    );
    expect(response.statusCode, 200);
    expect((await json(response))['active'], isFalse);

    final missing = await call(
      'PATCH',
      'api/v1/drivers/00000000-0000-4000-8000-999999999999',
      token: adminToken,
      body: {'active': false},
    );
    expect(missing.statusCode, 404);
  });

  test('fallo de Keycloak responde 503 sin detalles', () async {
    identity.failCreate = true;
    final response = await call(
      'POST',
      'api/v1/drivers',
      token: adminToken,
      body: newDriver,
    );
    expect(response.statusCode, 503);
    expect(await response.readAsString(), isNot(contains('caída')));
  });
}
