import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:openid_client/openid_client.dart' as oidc;

import 'browser_transport.dart';
import 'browser_transport_stub.dart'
    if (dart.library.js_interop) 'browser_transport_web.dart';

class WebPkceClient extends ChangeNotifier {
  WebPkceClient({
    required this.issuer,
    required this.redirectUri,
    this.allowInsecureDevAuth = false,
    BrowserTransport? browser,
    http.Client? httpClient,
  }) : _browser = browser ?? createBrowserTransport(),
       _http = httpClient {
    for (final uri in [issuer, redirectUri]) {
      if (!uri.hasAuthority ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          !(uri.scheme == 'https' ||
              (uri.scheme == 'http' && allowInsecureDevAuth))) {
        throw ArgumentError(
          'Configura URLs HTTPS o permite HTTP solo en el entorno local.',
        );
      }
    }
    if (_browser.currentUri.origin != redirectUri.origin) {
      throw ArgumentError('El callback debe pertenecer al origen del panel.');
    }
  }

  factory WebPkceClient.fromEnvironment() => WebPkceClient(
    issuer: Uri.parse(const String.fromEnvironment('KEYCLOAK_ISSUER')),
    redirectUri: Uri.parse('${Uri.base.origin}/auth/callback'),
    allowInsecureDevAuth: const bool.fromEnvironment('ALLOW_INSECURE_DEV_AUTH'),
  );

  static const clientId = 'truck-admin-web';
  final Uri issuer, redirectUri;
  final bool allowInsecureDevAuth;
  final BrowserTransport _browser;
  final http.Client? _http;
  oidc.Credential? _credential;
  bool _busy = false;
  int _sessionVersion = 0;
  bool get hasSession => _credential != null;
  bool get isBusy => _busy;

  String _random() {
    final random = Random.secure();
    return base64UrlEncode(List.generate(48, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }

  Future<oidc.Client> _client() async {
    final provider = await oidc.Issuer.discover(issuer, httpClient: _http);
    if (provider.metadata.issuer != issuer) {
      throw StateError('Issuer de discovery incompatible.');
    }
    return oidc.Client(provider, clientId, httpClient: _http);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      throw StateError('Ya hay una operación de autenticación en curso.');
    }
    _busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signIn() => _run(() async {
    final version = _sessionVersion;
    _credential = null;
    _browser.clearPending();
    final client = await _client();
    final state = _random();
    final verifier = _random();
    final flow = oidc.Flow.authorizationCodeWithPKCE(
      client,
      state: state,
      codeVerifier: verifier,
    )..redirectUri = redirectUri;
    if (version != _sessionVersion) {
      throw StateError('Acceso cancelado localmente.');
    }
    _browser.writePending(
      jsonEncode({
        'state': state,
        'verifier': verifier,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'issuer': issuer.toString(),
        'redirect_uri': redirectUri.toString(),
        'client_id': clientId,
      }),
    );
    _browser.navigate(flow.authenticationUri);
  });

  Future<void> completeRedirect() => _run(() async {
    final version = _sessionVersion;
    final current = _browser.currentUri;
    if (!current.queryParameters.containsKey('code') &&
        !current.queryParameters.containsKey('error')) {
      return;
    }
    final raw = _browser.readPending();
    _browser.clearPending();
    final parameters = Map<String, String>.from(current.queryParameters);
    final cleaned = Map<String, String>.from(parameters)
      ..removeWhere(
        (key, _) => const [
          'code',
          'state',
          'session_state',
          'iss',
          'error',
          'error_description',
          'error_uri',
        ].contains(key),
      );
    _browser.replaceLocation(current.replace(queryParameters: cleaned));
    _credential = null;
    if (current.origin != redirectUri.origin ||
        current.path != redirectUri.path ||
        raw == null) {
      throw StateError(
        'No existe una solicitud de acceso válida para este callback.',
      );
    }
    final pending = jsonDecode(raw) as Map<String, dynamic>;
    final created = DateTime.parse(pending['created_at'] as String);
    final age = DateTime.now().toUtc().difference(created);
    if (age.isNegative ||
        age > const Duration(minutes: 10) ||
        pending['issuer'] != issuer.toString() ||
        pending['redirect_uri'] != redirectUri.toString() ||
        pending['client_id'] != clientId ||
        parameters['state'] != pending['state'] ||
        parameters.containsKey('error') ||
        (pending['state'] as String).isEmpty ||
        (pending['verifier'] as String).length < 43) {
      throw StateError(
        'La solicitud de acceso venció, fue cancelada o no coincide.',
      );
    }
    final client = await _client();
    final flow = oidc.Flow.authorizationCodeWithPKCE(
      client,
      state: pending['state'] as String,
      codeVerifier: pending['verifier'] as String,
    )..redirectUri = redirectUri;
    try {
      final credential = await flow.callback(parameters);
      final errors = await credential.validateToken().toList();
      if (errors.isNotEmpty) throw StateError('Identidad inválida.');
      final token = await credential.getTokenResponse();
      if (token.accessToken == null || token.accessToken!.isEmpty) {
        throw StateError('Falta el token de acceso.');
      }
      if (version != _sessionVersion) {
        throw StateError('Sesión cancelada localmente.');
      }
      _credential = credential;
    } catch (_) {
      throw StateError('No se pudo validar la sesión del proveedor.');
    }
  });

  Future<String?> accessToken() async {
    try {
      return (await _credential?.getTokenResponse())?.accessToken;
    } on oidc.OpenIdException catch (e) {
      if (e.code == 'invalid_grant' || e.code == 'invalid_token') {
        clearLocalSession();
        return null;
      }
      rethrow;
    }
  }

  Future<void> signOut() => _run(() async {
    final credential = _credential;
    _credential = null;
    _browser.clearPending();
    if (credential != null) {
      final logout = credential.generateLogoutUrl(
        redirectUri: Uri.parse('${redirectUri.origin}/'),
      );
      if (logout != null) _browser.navigate(logout);
    }
  });

  void clearLocalSession() {
    _sessionVersion++;
    _credential = null;
    _browser.clearPending();
    notifyListeners();
  }
}
