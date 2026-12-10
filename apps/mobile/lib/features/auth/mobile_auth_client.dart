import 'package:flutter/foundation.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

class MobileAuthClient extends ChangeNotifier {
  MobileAuthClient({
    required this.issuer,
    this.allowInsecureDevAuth = false,
    FlutterAppAuth? sdk,
  }) : _sdk = sdk ?? const FlutterAppAuth() {
    if (!issuer.hasAuthority ||
        issuer.userInfo.isNotEmpty ||
        issuer.hasQuery ||
        issuer.hasFragment ||
        !(issuer.scheme == 'https' ||
            (issuer.scheme == 'http' &&
                allowInsecureDevAuth &&
                !kReleaseMode))) {
      throw ArgumentError(
        'Configura un issuer HTTPS o HTTP explícito solo para desarrollo debug.',
      );
    }
  }

  factory MobileAuthClient.fromEnvironment() => MobileAuthClient(
    issuer: Uri.parse(const String.fromEnvironment('KEYCLOAK_ISSUER')),
    allowInsecureDevAuth: const bool.fromEnvironment('ALLOW_INSECURE_DEV_AUTH'),
  );

  static const clientId = 'truck-mobile';
  static const redirectUri = 'com.tuescuela.truckonroute:/oauthredirect';
  static const scopes = ['openid', 'profile', 'email'];
  final Uri issuer;
  final bool allowInsecureDevAuth;
  final FlutterAppAuth _sdk;
  TokenResponse? _tokens;
  bool _busy = false;
  int _sessionVersion = 0;

  String? get accessToken => _tokens?.accessToken;
  Future<void>? _refreshing;
  Future<String?> validAccessToken() async {
    final expiry = _tokens?.accessTokenExpirationDateTime;
    if (_tokens != null &&
        expiry != null &&
        expiry.isBefore(DateTime.now().add(const Duration(seconds: 30)))) {
      _refreshing ??= refresh();
      try {
        await _refreshing;
      } finally {
        _refreshing = null;
      }
    }
    return accessToken;
  }

  bool get isBusy => _busy;
  bool get hasSession => _tokens != null;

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
    _tokens = null;
    final result = await _sdk.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        clientId,
        redirectUri,
        issuer: issuer.toString(),
        scopes: scopes,
        allowInsecureConnections: allowInsecureDevAuth,
      ),
    );
    if (result.accessToken == null ||
        result.accessToken!.isEmpty ||
        result.idToken == null) {
      throw StateError('El proveedor no devolvió una sesión completa.');
    }
    if (version != _sessionVersion) {
      throw StateError('Acceso cancelado localmente.');
    }
    _tokens = result;
  });

  Future<void> refresh() => _run(() async {
    final version = _sessionVersion;
    final refreshToken = _tokens?.refreshToken;
    if (refreshToken == null) {
      throw StateError('Inicia sesión para renovar el acceso.');
    }
    try {
      final result = await _sdk.token(
        TokenRequest(
          clientId,
          redirectUri,
          issuer: issuer.toString(),
          refreshToken: refreshToken,
          scopes: scopes,
          allowInsecureConnections: allowInsecureDevAuth,
        ),
      );
      if (result.accessToken == null || result.accessToken!.isEmpty) {
        throw StateError('No se pudo renovar el acceso.');
      }
      if (version != _sessionVersion) {
        throw StateError('Sesión cancelada localmente.');
      }
      _tokens = TokenResponse(
        result.accessToken,
        result.refreshToken ?? refreshToken,
        result.accessTokenExpirationDateTime,
        result.idToken ?? _tokens?.idToken,
        result.tokenType,
        result.scopes,
        result.tokenAdditionalParameters,
      );
    } on FlutterAppAuthPlatformException catch (error) {
      // Solo se descarta la sesión si Keycloak la rechazó (por ejemplo
      // invalid_grant). Sin red no hay código del servidor: se conserva para
      // reintentar cuando vuelva la conexión (I2, issue #3).
      if (error.platformErrorDetails.error != null) _tokens = null;
      rethrow;
    } catch (_) {
      _tokens = null;
      rethrow;
    }
  });

  Future<void> signOut() => _run(() async {
    final idToken = _tokens?.idToken;
    _tokens = null;
    if (idToken != null) {
      await _sdk.endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          postLogoutRedirectUrl: redirectUri,
          issuer: issuer.toString(),
          allowInsecureConnections: allowInsecureDevAuth,
        ),
      );
    }
  });

  void clearLocalSession() {
    _sessionVersion++;
    _tokens = null;
    notifyListeners();
  }
}
