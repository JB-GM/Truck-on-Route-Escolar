import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/modules/identity/identity_controller.dart';

import '../support/tokens.dart';

void main() {
  final app = createHandler(
    checkDatabase: () async => true,
    identity: IdentityController(
      verifier: JwtVerifier(
        issuer: testIssuer,
        audience: testAudience,
        keyStore: testKeyStore(),
        clock: () => testNow,
      ),
      loadDriver: (_) async => null,
    ),
  );

  Future<int> status(String path, {String? token}) async => (await app(
    Request(
      'GET',
      Uri.parse('http://localhost/$path'),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
    ),
  )).statusCode;

  test('/api/v1/me queda registrado y exige token', () async {
    expect(await status('api/v1/me'), 401);
  });

  test('/api/v1/me responde al administrador', () async {
    final token = signedToken(claims(roles: ['administrador']));
    expect(await status('api/v1/me', token: token), 200);
  });

  test('health sigue siendo público', () async {
    expect(await status('health'), 200);
  });

  test('no existe endpoint público de registro', () async {
    expect(await status('api/v1/register'), 404);
    expect(await status('api/v1/drivers'), 404);
  });
}
