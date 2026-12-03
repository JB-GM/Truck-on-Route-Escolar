import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/auth/mobile_auth_client.dart';

class FakeAppAuth extends FlutterAppAuth {
  AuthorizationTokenRequest? authorization;
  EndSessionRequest? logout;
  bool failLogin = false, failRefresh = false, failLogout = false;
  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async {
    authorization = request;
    if (failLogin) throw StateError('SDK rechazó la operación de ejemplo.');
    return AuthorizationTokenResponse(
      'test-access',
      'test-refresh',
      DateTime.now().add(const Duration(minutes: 5)),
      'test-id',
      'Bearer',
      ['openid'],
      null,
      null,
    );
  }

  @override
  Future<TokenResponse> token(TokenRequest request) async {
    if (failRefresh) throw StateError('SDK rechazó la renovación de ejemplo.');
    return TokenResponse(
      'test-access-new',
      null,
      DateTime.now().add(const Duration(minutes: 5)),
      null,
      'Bearer',
      null,
      null,
    );
  }

  @override
  Future<EndSessionResponse> endSession(EndSessionRequest request) async {
    logout = request;
    if (failLogout) throw StateError('SDK rechazó el cierre de ejemplo.');
    return EndSessionResponse(null);
  }
}

void main() {
  test('borrar sesión local cancela resultado tardío del SDK', () async {
    final auth = MobileAuthClient(
      issuer: Uri.parse('https://auth.example.com/realms/truck'),
      sdk: FakeAppAuth(),
    );
    addTearDown(auth.dispose);
    final pending = auth.signIn();
    auth.clearLocalSession();
    await expectLater(pending, throwsStateError);
    expect(auth.hasSession, false);
    expect(auth.accessToken, isNull);
  });

  test('configuración exige HTTPS o HTTP debug explícito', () {
    expect(
      () => MobileAuthClient(
        issuer: Uri.parse('http://localhost:8091/realms/truck'),
      ),
      throwsArgumentError,
    );
    final local = MobileAuthClient(
      issuer: Uri.parse('http://10.0.2.2:8091/realms/truck'),
      allowInsecureDevAuth: true,
    );
    expect(local.hasSession, false);
    local.dispose();
  });
  test(
    'configura cliente público y callback; sesión solo en memoria',
    () async {
      final sdk = FakeAppAuth();
      final auth = MobileAuthClient(
        issuer: Uri.parse('https://auth.example.com/realms/truck'),
        sdk: sdk,
      );
      addTearDown(auth.dispose);
      await auth.signIn();
      expect(auth.accessToken, 'test-access');
      expect(sdk.authorization!.clientId, 'truck-mobile');
      expect(sdk.authorization!.redirectUrl, MobileAuthClient.redirectUri);
      expect(sdk.authorization!.clientSecret, isNull);
      expect(sdk.authorization!.allowInsecureConnections, false);
      expect(auth.isBusy, false);
      final fresh = MobileAuthClient(issuer: auth.issuer, sdk: sdk);
      expect(fresh.hasSession, false);
      fresh.dispose();
    },
  );
  test('renueva y elimina sesión al fallar la renovación', () async {
    final sdk = FakeAppAuth();
    final auth = MobileAuthClient(
      issuer: Uri.parse('https://auth.example.com/realms/truck'),
      sdk: sdk,
    );
    addTearDown(auth.dispose);
    await auth.signIn();
    await auth.refresh();
    expect(auth.accessToken, 'test-access-new');
    sdk.failRefresh = true;
    await expectLater(auth.refresh(), throwsStateError);
    expect(auth.accessToken, isNull);
    expect(auth.isBusy, false);
  });
  test(
    'cierre fallido del proveedor mantiene borrada la sesión local',
    () async {
      final sdk = FakeAppAuth()..failLogout = true;
      final auth = MobileAuthClient(
        issuer: Uri.parse('https://auth.example.com/realms/truck'),
        sdk: sdk,
      );
      addTearDown(auth.dispose);
      await auth.signIn();
      await expectLater(auth.signOut(), throwsStateError);
      expect(auth.hasSession, false);
      expect(sdk.logout!.postLogoutRedirectUrl, MobileAuthClient.redirectUri);
    },
  );
  test('fallo de acceso no crea sesión ni deja cliente ocupado', () async {
    final auth = MobileAuthClient(
      issuer: Uri.parse('https://auth.example.com/realms/truck'),
      sdk: FakeAppAuth()..failLogin = true,
    );
    addTearDown(auth.dispose);
    await expectLater(auth.signIn(), throwsStateError);
    expect(auth.hasSession, false);
    expect(auth.isBusy, false);
  });
}
