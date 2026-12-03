import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/core/database.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_controller.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_service.dart';

import '../support/tokens.dart';

final verifier = JwtVerifier(
  issuer: testIssuer,
  audience: testAudience,
  keyStore: testKeyStore(),
  clock: () => testNow,
);
final adminToken = signedToken(claims(roles: ['administrador']));
final driverToken = signedToken(claims());
void main() {
  var accesses = 0;
  Future<T> disconnected<T>(Future<T> Function(Connection) action) async {
    accesses++;
    throw StateError('No debe acceder');
  }

  final handler = createHandler(
    checkDatabase: () async => true,
    catalog: CatalogController(
      verifier: verifier,
      service: CatalogService(Database(disconnected)),
    ),
  );
  for (final path in [
    '/api/v1/trucks',
    '/api/v1/routes',
    '/api/v1/services',
    '/api/v1/trucks/00000000-0000-4000-8000-000000000001',
    '/api/v1/routes/00000000-0000-4000-8000-000000000001',
    '/api/v1/services/00000000-0000-4000-8000-000000000001',
  ]) {
    test('401 y 403 antes de DB: $path', () async {
      final before = accesses;
      for (final method in ['GET', 'POST', 'PATCH']) {
        for (final token in <String?>[null, 'invalido', driverToken]) {
          final res = await handler(
            Request(
              method,
              Uri.parse('http://localhost$path'),
              headers: {
                if (token != null) 'authorization': 'Bearer $token',
                'content-type': 'application/json',
              },
              body: '{}',
            ),
          );
          expect(res.statusCode, token == driverToken ? 403 : 401);
        }
      }
      expect(accesses, before);
    });
  }
  test('JSON inválido y campos desconocidos no escriben', () async {
    final before = accesses;
    for (final body in [
      '{',
      '[]',
      '{}',
      '{"label":"X","plate":"A","role":"administrador"}',
    ]) {
      final res = await handler(
        Request(
          'POST',
          Uri.parse('http://localhost/api/v1/trucks'),
          headers: {
            'authorization': 'Bearer $adminToken',
            'content-type': 'application/json',
          },
          body: body,
        ),
      );
      expect(res.statusCode, 400);
    }
    expect(accesses, before);
  });
}
