import 'package:flutter/foundation.dart';

import 'me_api.dart';
import 'web_pkce_client.dart';

/// Lo que la sesión necesita del cliente OIDC; permite probar sin navegador.
abstract interface class AdminAuthClient {
  bool get hasSession;
  Future<void> signIn();
  Future<void> completeRedirect();
  Future<String?> accessToken();
  Future<void> signOut();
  void clearLocalSession();
  void dispose();
}

/// Adaptador del [WebPkceClient] preparado en el apoyo SDK (#41).
class WebPkceAuthClient implements AdminAuthClient {
  WebPkceAuthClient(this._client);

  final WebPkceClient _client;

  @override
  bool get hasSession => _client.hasSession;
  @override
  Future<void> signIn() => _client.signIn();
  @override
  Future<void> completeRedirect() => _client.completeRedirect();
  @override
  Future<String?> accessToken() => _client.accessToken();
  @override
  Future<void> signOut() => _client.signOut();
  @override
  void clearLocalSession() => _client.clearLocalSession();
  @override
  void dispose() => _client.dispose();
}

enum AdminSessionStatus {
  starting,
  signedOut,
  working,
  authenticated,
  denied,
  failed,
}

/// Estado de acceso del panel administrador (spec 20, entrega 3).
///
/// Los tokens viven solo en memoria dentro del cliente OIDC; aquí no se
/// guardan ni se muestran. Un token válido no basta: `/api/v1/me` debe
/// confirmar el rol `administrador`.
class AdminSession extends ChangeNotifier {
  AdminSession({required this.auth, required this.api});

  factory AdminSession.fromEnvironment() => AdminSession(
    auth: WebPkceAuthClient(WebPkceClient.fromEnvironment()),
    api: MeApi.fromEnvironment(),
  );

  final AdminAuthClient auth;
  final MeApi api;

  AdminSessionStatus _status = AdminSessionStatus.starting;
  AdminIdentity? _identity;
  String? _message;

  AdminSessionStatus get status => _status;
  AdminIdentity? get identity => _identity;
  String? get message => _message;
  bool get canRetry => auth.hasSession;

  void _set(
    AdminSessionStatus status, {
    AdminIdentity? identity,
    String? message,
  }) {
    _status = status;
    _identity = identity;
    _message = message;
    notifyListeners();
  }

  /// Al abrir el panel: procesa el retorno de Keycloak si existe.
  Future<void> start() async {
    _set(AdminSessionStatus.starting);
    try {
      await auth.completeRedirect();
    } on Object {
      auth.clearLocalSession();
      _set(
        AdminSessionStatus.failed,
        message: 'No se pudo completar el acceso. Vuelve a iniciar sesión.',
      );
      return;
    }
    await _loadIdentity();
  }

  /// Abre la pantalla de Keycloak; la app no captura contraseñas.
  Future<void> signIn() async {
    _set(AdminSessionStatus.working);
    try {
      await auth.signIn();
    } on Object {
      _set(
        AdminSessionStatus.failed,
        message: 'No se pudo abrir el acceso. Revisa tu conexión.',
      );
    }
  }

  Future<void> retry() => _loadIdentity();

  Future<void> signOut() async {
    _set(AdminSessionStatus.working);
    try {
      await auth.signOut();
    } on Object {
      auth.clearLocalSession();
    }
    _set(AdminSessionStatus.signedOut);
  }

  Future<void> _loadIdentity() async {
    if (!auth.hasSession) {
      _set(AdminSessionStatus.signedOut);
      return;
    }
    _set(AdminSessionStatus.working);
    try {
      final token = await auth.accessToken();
      if (token == null || token.isEmpty) {
        auth.clearLocalSession();
        _set(AdminSessionStatus.signedOut);
        return;
      }
      final identity = await api.fetch(token);
      _set(
        identity.isAdmin
            ? AdminSessionStatus.authenticated
            : AdminSessionStatus.denied,
        identity: identity,
      );
    } on SessionExpiredException {
      auth.clearLocalSession();
      _set(
        AdminSessionStatus.failed,
        message: 'Tu sesión venció. Inicia sesión de nuevo.',
      );
    } on AccessDeniedException {
      _set(AdminSessionStatus.denied);
    } on Object {
      _set(
        AdminSessionStatus.failed,
        message:
            'No se pudo consultar tu perfil. Revisa que la API esté '
            'disponible.',
      );
    }
  }

  @override
  void dispose() {
    auth.dispose();
    super.dispose();
  }
}
