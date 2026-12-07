import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/modules/identity/driver_profile.dart';
import 'package:truck_on_route_api/src/modules/identity/identity_controller.dart';

import '../support/tokens.dart';

void main() {
  final verifier = JwtVerifier(
    issuer: testIssuer,
    audience: testAudience,
    keyStore: testKeyStore(),
    clock: () => testNow,
  );

  const activeDriver = DriverProfile(
    id: '6f1c2a3b-0000-4000-8000-000000000001',
    keycloakId: 'sub-chofer-1',
    username: 'chofer.prueba',
    name: 'Chofer de Prueba',
    phone: '0000000000',
    active: true,
  );

  IdentityController controller({
    Future<DriverProfile?> Function(String)? loadDriver,
  }) => IdentityController(
    verifier: verifier,
    loadDriver: loadDriver ?? (_) async => activeDriver,
  );

  Request me({String? token, String method = 'GET'}) => Request(
    method,
    Uri.parse('http://localhost/api/v1/me'),
    headers: {if (token != null) 'authorization': 'Bearer $token'},
  );

  Future<Map<String, Object?>> body(Response response) async =>
      jsonDecode(await response.readAsString()) as Map<String, Object?>;

  test('ignora rutas que no son /api/v1/me', () async {
    final other = Request('GET', Uri.parse('http://localhost/api/v1/drivers'));
    expect(await controller().handle(other), isNull);
    expect(await controller().handle(me(method: 'POST')), isNull);
  });

  test('sin token responde 401', () async {
    final response = (await controller().handle(me()))!;
    expect(response.statusCode, 401);
  });

  test('administrador recibe su identidad sin driver_id', () async {
    final token = signedToken(
      claims(sub: 'sub-admin', roles: ['administrador']),
    );
    final response = (await controller().handle(me(token: token)))!;
    expect(response.statusCode, 200);
    expect(await body(response), {
      'id': 'sub-admin',
      'name': 'Nombre de Prueba',
      'role': 'administrador',
      'driver_id': null,
    });
  });

  test('chofer activo recibe su perfil de negocio', () async {
    String? requested;
    final response = (await controller(
      loadDriver: (sub) async {
        requested = sub;
        return activeDriver;
      },
    ).handle(me(token: signedToken(claims()))))!;
    expect(response.statusCode, 200);
    expect(requested, 'sub-chofer-1');
    expect(await body(response), {
      'id': 'sub-chofer-1',
      'name': 'Chofer de Prueba',
      'role': 'chofer',
      'driver_id': activeDriver.id,
    });
  });

  test('chofer desactivado responde 403 aunque el token sea válido', () async {
    const inactive = DriverProfile(
      id: '6f1c2a3b-0000-4000-8000-000000000001',
      keycloakId: 'sub-chofer-1',
      username: 'chofer.prueba',
      name: 'Chofer de Prueba',
      phone: '0000000000',
      active: false,
    );
    final response = (await controller(loadDriver: (_) async => inactive)
        .handle(me(token: signedToken(claims()))))!;
    expect(response.statusCode, 403);
  });

  test('chofer sin perfil de negocio responde 403', () async {
    final response = (await controller(loadDriver: (_) async => null)
        .handle(me(token: signedToken(claims()))))!;
    expect(response.statusCode, 403);
  });

  test('usuario sin rol del sistema responde 403', () async {
    final token = signedToken(claims(roles: ['offline_access']));
    final response = (await controller().handle(me(token: token)))!;
    expect(response.statusCode, 403);
  });

  test('fallo de base responde 503 sin detalles internos', () async {
    final response = (await controller(
      loadDriver: (_) async => throw StateError('password=secreto'),
    ).handle(me(token: signedToken(claims()))))!;
    expect(response.statusCode, 503);
    final text = await response.readAsString();
    expect(text, contains('dependency_unavailable'));
    expect(text, isNot(contains('secreto')));
  });
}
