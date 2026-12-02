import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';

void main() {
  test('health no depende de PostgreSQL', () async {
    final app = createHandler(
      checkDatabase: () async => throw StateError('off'),
    );
    expect(
      (await app(Request('GET', Uri.parse('http://localhost/health'))))
          .statusCode,
      200,
    );
  });
  test('ready comprueba PostgreSQL y devuelve 503 si falla', () async {
    for (final available in [true, false]) {
      final app = createHandler(checkDatabase: () async => available);
      final response = await app(
        Request('GET', Uri.parse('http://localhost/ready')),
      );
      expect(response.statusCode, available ? 200 : 503);
    }
    final failing = createHandler(
      checkDatabase: () async => throw StateError('secret'),
    );
    final response = await failing(
      Request('GET', Uri.parse('http://localhost/ready')),
    );
    expect(response.statusCode, 503);
    expect(await response.readAsString(), isNot(contains('secret')));
  });
  test('el diseño pendiente no publica endpoints de negocio', () async {
    final app = createHandler(checkDatabase: () async => true);
    final response = await app(
      Request('GET', Uri.parse('http://localhost/api/v1/drivers')),
    );
    expect(response.statusCode, 404);
    expect(
      jsonDecode(await response.readAsString())['error']['code'],
      'not_found',
    );
  });
}
