import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';

import '../support/test_keys.dart';
import '../support/tokens.dart';

void main() {
  final verifier = JwtVerifier(
    issuer: testIssuer,
    audience: testAudience,
    keyStore: testKeyStore(),
    clock: () => testNow,
  );

  Future<String> rejection(String token) async {
    try {
      await verifier.verify(token);
    } on InvalidTokenException catch (error) {
      return error.reason;
    }
    fail('El token debió rechazarse');
  }

  group('JwtVerifier', () {
    test('acepta un token válido y lee roles de realm_access', () async {
      final user = await verifier.verify(
        signedToken(claims(roles: ['chofer', 'offline_access'])),
      );
      expect(user.subject, 'sub-chofer-1');
      expect(user.roles, {'chofer', 'offline_access'});
      expect(user.name, 'Nombre de Prueba');
    });

    test('acepta aud como texto simple', () async {
      final user = await verifier.verify(
        signedToken(claims(overrides: {'aud': 'truck-api'})),
      );
      expect(user.hasRole('chofer'), isTrue);
    });

    test('rechaza un token manipulado', () async {
      final parts = signedToken(claims()).split('.');
      final forged = base64Url
          .encode(utf8.encode(jsonEncode(claims(roles: ['administrador']))))
          .replaceAll('=', '');
      expect(await rejection('${parts[0]}.$forged.${parts[2]}'), 'firma');
    });

    test('rechaza un token firmado con otra clave', () async {
      expect(await rejection(signedToken(claims(), jwk: otherKeyJwk)), 'firma');
    });

    test('rechaza alg none', () async {
      expect(await rejection(unsignedToken(claims())), 'algoritmo');
    });

    test('rechaza un token expirado', () async {
      final expired = testNow.subtract(const Duration(minutes: 5));
      expect(
        await rejection(
          signedToken(
            claims(overrides: {'exp': expired.millisecondsSinceEpoch ~/ 1000}),
          ),
        ),
        'expirado',
      );
    });

    test('rechaza un token sin exp', () async {
      expect(
        await rejection(signedToken(claims(overrides: {'exp': null}))),
        'sin exp',
      );
    });

    test('rechaza audience incorrecta', () async {
      expect(
        await rejection(signedToken(claims(overrides: {'aud': 'account'}))),
        'audience',
      );
    });

    test('rechaza issuer incorrecto', () async {
      expect(
        await rejection(
          signedToken(
            claims(overrides: {'iss': 'http://otro:8091/realms/truck'}),
          ),
        ),
        'issuer',
      );
    });

    test('rechaza texto que no es JWT', () async {
      expect(await rejection('no-es-un-token'), 'formato');
    });
  });

  group('withUser', () {
    Request request([Map<String, String> headers = const {}]) => Request(
      'GET',
      Uri.parse('http://localhost/api/v1/me'),
      headers: headers,
    );

    Future<Response> ok(AuthUser user) async =>
        Response.ok(user.roles.join(','));

    test('sin Authorization responde 401 con formato del contrato', () async {
      final response = await withUser(request(), verifier, ok);
      expect(response.statusCode, 401);
      final body = jsonDecode(await response.readAsString());
      expect(body['error']['code'], 'unauthorized');
    });

    test('Authorization sin Bearer responde 401', () async {
      final response = await withUser(
        request({'authorization': 'Basic abc'}),
        verifier,
        ok,
      );
      expect(response.statusCode, 401);
    });

    test('token inválido responde 401', () async {
      final response = await withUser(
        request({'authorization': 'Bearer ${unsignedToken(claims())}'}),
        verifier,
        ok,
      );
      expect(response.statusCode, 401);
    });

    test('rol sin permiso responde 403', () async {
      final response = await withUser(
        request({'authorization': 'Bearer ${signedToken(claims())}'}),
        verifier,
        ok,
        anyOf: const {roleAdmin},
      );
      expect(response.statusCode, 403);
      final body = jsonDecode(await response.readAsString());
      expect(body['error']['code'], 'forbidden');
    });

    test('un rol enviado en headers no cuenta', () async {
      final response = await withUser(
        request({
          'authorization': 'Bearer ${signedToken(claims())}',
          'x-role': roleAdmin,
        }),
        verifier,
        ok,
        anyOf: const {roleAdmin},
      );
      expect(response.statusCode, 403);
    });

    test('rol permitido ejecuta el handler', () async {
      final response = await withUser(
        request({'authorization': 'Bearer ${signedToken(claims())}'}),
        verifier,
        ok,
        anyOf: const {roleAdmin, roleDriver},
      );
      expect(response.statusCode, 200);
      expect(await response.readAsString(), 'chofer');
    });
  });
}
