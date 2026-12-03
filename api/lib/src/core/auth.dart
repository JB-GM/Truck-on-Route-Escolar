import 'dart:convert';

import 'package:jose/jose.dart';
import 'package:shelf/shelf.dart';

import 'json_response.dart';

/// Roles exactos del realm `truck` (docs/ESTANDARES.md).
const roleAdmin = 'administrador';
const roleDriver = 'chofer';

/// Identidad verificada a partir de un JWT de Keycloak.
class AuthUser {
  const AuthUser({required this.subject, required this.roles, this.name});

  /// Claim `sub` de OIDC.
  final String subject;

  /// Solo los roles de `realm_access.roles` del token firmado.
  final Set<String> roles;

  /// Claim `name` o, si falta, `preferred_username`.
  final String? name;

  bool hasRole(String role) => roles.contains(role);
}

/// Token ausente, mal formado, con firma inválida o claims incorrectos.
///
/// [reason] sirve para pruebas y diagnóstico; nunca se envía al cliente.
class InvalidTokenException implements Exception {
  const InvalidTokenException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidTokenException: $reason';
}

/// Verifica un JWT y devuelve la identidad, o lanza [InvalidTokenException].
abstract interface class TokenVerifier {
  Future<AuthUser> verify(String token);
}

/// Verificación de JWT de Keycloak: firma RS256 con las claves del JWKS,
/// issuer configurado, audience, expiración y `sub`.
class JwtVerifier implements TokenVerifier {
  JwtVerifier({
    required this.issuer,
    required this.audience,
    required JsonWebKeyStore keyStore,
    DateTime Function()? clock,
    this.clockSkew = const Duration(seconds: 30),
  }) : _keyStore = keyStore,
       _clock = clock ?? DateTime.now;

  /// Descarga las claves públicas de [jwksUrl] cuando las necesita.
  factory JwtVerifier.fromJwksUrl({
    required String issuer,
    required String audience,
    required Uri jwksUrl,
  }) => JwtVerifier(
    issuer: issuer,
    audience: audience,
    keyStore: JsonWebKeyStore()..addKeySetUrl(jwksUrl),
  );

  /// Valor exacto esperado en el claim `iss`.
  final String issuer;

  /// Valor que debe aparecer en el claim `aud`, por ejemplo `truck-api`.
  final String audience;

  /// Tolerancia de reloj al comprobar la expiración.
  final Duration clockSkew;

  final JsonWebKeyStore _keyStore;
  final DateTime Function() _clock;

  @override
  Future<AuthUser> verify(String token) async {
    final parts = token.split('.');
    if (parts.length != 3) throw const InvalidTokenException('formato');
    // Solo RS256: evita tokens sin firma (alg none) o con otro algoritmo.
    if (_decodeSegment(parts[0])['alg'] != 'RS256') {
      throw const InvalidTokenException('algoritmo');
    }

    final JsonWebToken jwt;
    try {
      jwt = await JsonWebToken.decodeAndVerify(token, _keyStore);
    } on Object {
      throw const InvalidTokenException('firma');
    }
    final claims = jwt.claims.toJson();

    if (claims['iss'] != issuer) throw const InvalidTokenException('issuer');

    final aud = claims['aud'];
    final audiences = aud is String
        ? [aud]
        : aud is List
        ? aud.whereType<String>().toList()
        : const <String>[];
    if (!audiences.contains(audience)) {
      throw const InvalidTokenException('audience');
    }

    final exp = claims['exp'];
    if (exp is! num) throw const InvalidTokenException('sin exp');
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
    if (!_clock().toUtc().isBefore(expiresAt.add(clockSkew))) {
      throw const InvalidTokenException('expirado');
    }

    final subject = claims['sub'];
    if (subject is! String || subject.isEmpty) {
      throw const InvalidTokenException('sin sub');
    }

    final roles = <String>{};
    final realmAccess = claims['realm_access'];
    if (realmAccess is Map && realmAccess['roles'] is List) {
      roles.addAll((realmAccess['roles'] as List).whereType<String>());
    }
    final name = claims['name'] ?? claims['preferred_username'];
    return AuthUser(
      subject: subject,
      roles: roles,
      name: name is String ? name : null,
    );
  }

  static Map<String, Object?> _decodeSegment(String segment) {
    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(segment))),
      );
      if (decoded is Map<String, Object?>) return decoded;
    } on FormatException {
      // Se trata como token inválido abajo.
    }
    throw const InvalidTokenException('formato');
  }
}

final _bearer = RegExp(r'^Bearer\s+(\S+)$', caseSensitive: false);

/// Token de `Authorization: Bearer <token>`, o null si falta.
String? bearerToken(Request request) {
  final header = request.headers['authorization'];
  if (header == null) return null;
  return _bearer.firstMatch(header.trim())?.group(1);
}

Response unauthorized() =>
    errorResponse(401, 'unauthorized', 'Inicia sesión para usar este recurso');

Response forbidden() =>
    errorResponse(403, 'forbidden', 'No tienes permiso para este recurso');

/// Middleware compartido para endpoints privados; los módulos no deben
/// duplicar esta verificación.
///
/// Sin token o con token inválido responde 401. Si [anyOf] no está vacío y
/// el usuario no tiene ninguno de esos roles, responde 403. Los roles salen
/// solo del token verificado, nunca de headers, parámetros ni cuerpo.
Future<Response> withUser(
  Request request,
  TokenVerifier verifier,
  Future<Response> Function(AuthUser user) handler, {
  Set<String> anyOf = const {},
}) async {
  final token = bearerToken(request);
  if (token == null) return unauthorized();
  final AuthUser user;
  try {
    user = await verifier.verify(token);
  } on InvalidTokenException {
    return unauthorized();
  }
  if (anyOf.isNotEmpty && !anyOf.any(user.hasRole)) return forbidden();
  return handler(user);
}
