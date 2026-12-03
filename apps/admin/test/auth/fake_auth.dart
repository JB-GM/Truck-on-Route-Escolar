import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:truck_on_route_admin/features/auth/admin_session.dart';

/// Cliente OIDC falso: sin navegador ni Keycloak.
class FakeAuth implements AdminAuthClient {
  @override
  bool hasSession = false;
  String? token = 'token-de-prueba';
  bool failRedirect = false;
  bool failSignIn = false;
  int cleared = 0;
  int signIns = 0;
  int signOuts = 0;

  @override
  Future<void> completeRedirect() async {
    if (failRedirect) throw StateError('callback inválido');
  }

  @override
  Future<void> signIn() async {
    signIns++;
    if (failSignIn) throw StateError('sin red');
  }

  @override
  Future<String?> accessToken() async => token;

  @override
  Future<void> signOut() async {
    signOuts++;
    hasSession = false;
  }

  @override
  void clearLocalSession() {
    cleared++;
    hasSession = false;
  }

  @override
  void dispose() {}
}

/// Respuesta JSON en UTF-8, igual que la API real (`charset=utf-8`).
http.Response jsonResponse(Object? body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
