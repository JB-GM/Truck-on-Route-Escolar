import 'dart:convert';

import 'package:jose/jose.dart';

import 'test_keys.dart';

const testIssuer = 'http://localhost:8091/realms/truck';
const testAudience = 'truck-api';

/// Momento fijo para que las pruebas no dependan del reloj real.
final testNow = DateTime.utc(2026, 12, 3, 12);

/// Claims válidos de Keycloak; [overrides] cambia o agrega claims y un
/// valor null elimina el claim.
Map<String, Object?> claims({
  String sub = 'sub-chofer-1',
  List<String> roles = const ['chofer'],
  Map<String, Object?> overrides = const {},
}) {
  final result = <String, Object?>{
    'iss': testIssuer,
    'aud': ['truck-api', 'account'],
    'sub': sub,
    'exp':
        testNow.add(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000,
    'iat': testNow.millisecondsSinceEpoch ~/ 1000,
    'name': 'Nombre de Prueba',
    'preferred_username': 'prueba',
    'realm_access': {'roles': roles},
  };
  for (final entry in overrides.entries) {
    if (entry.value == null) {
      result.remove(entry.key);
    } else {
      result[entry.key] = entry.value;
    }
  }
  return result;
}

/// Firma [payload] con RS256 y la clave indicada.
String signedToken(
  Map<String, Object?> payload, {
  Map<String, String> jwk = testKeyJwk,
}) {
  final builder = JsonWebSignatureBuilder()
    ..jsonContent = payload
    ..addRecipient(JsonWebKey.fromJson(jwk), algorithm: 'RS256');
  return builder.build().toCompactSerialization();
}

/// Token sin firma (`alg: none`), que nunca debe aceptarse.
String unsignedToken(Map<String, Object?> payload) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'none', 'typ': 'JWT'})}.${encode(payload)}.';
}

/// Almacén con solo la clave pública de prueba, como el JWKS de Keycloak.
JsonWebKeyStore testKeyStore() {
  final public = Map<String, String>.of(testKeyJwk)
    ..removeWhere(
      (key, _) => const ['d', 'p', 'q', 'dp', 'dq', 'qi'].contains(key),
    );
  return JsonWebKeyStore()..addKey(JsonWebKey.fromJson(public));
}
