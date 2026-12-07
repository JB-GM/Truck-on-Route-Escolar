import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/modules/identity/active_driver.dart';
import 'package:truck_on_route_api/src/modules/identity/driver_profile.dart';

import '../support/tokens.dart';

void main() {
  final verifier = JwtVerifier(
    issuer: testIssuer,
    audience: testAudience,
    keyStore: testKeyStore(),
    clock: () => testNow,
  );

  DriverProfile profile({bool active = true}) => DriverProfile(
    id: '00000000-0000-4000-8000-000000000001',
    keycloakId: 'sub-chofer-1',
    username: 'chofer.prueba',
    name: 'Chofer',
    phone: '1',
    active: active,
  );

  Future<int> status(
    Future<DriverProfile?> Function(String) load, {
    List<String> roles = const ['chofer'],
  }) async {
    final request = Request(
      'POST',
      Uri.parse('http://localhost/api/v1/services/x/start'),
      headers: {'authorization': 'Bearer ${signedToken(claims(roles: roles))}'},
    );
    final response = await withActiveDriver(
      request,
      verifier,
      load,
      (user, driver) async => Response.ok(driver.id),
    );
    return response.statusCode;
  }

  test('chofer activo puede operar', () async {
    expect(await status((_) async => profile()), 200);
  });

  test('chofer desactivado con token vigente recibe 403', () async {
    expect(await status((_) async => profile(active: false)), 403);
  });

  test('chofer sin perfil recibe 403', () async {
    expect(await status((_) async => null), 403);
  });

  test('administrador no opera como chofer', () async {
    expect(await status((_) async => profile(), roles: ['administrador']), 403);
  });

  test('fallo de base responde 503', () async {
    expect(await status((_) async => throw StateError('db')), 503);
  });
}
