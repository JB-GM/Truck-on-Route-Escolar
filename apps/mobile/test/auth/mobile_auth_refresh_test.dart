import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/auth/mobile_auth_client.dart';

/// SDK falso: entrega un token ya vencido y renueva según [next].
class _AppAuth extends FlutterAppAuth {
  Object? next;
  int refreshes = 0;

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async => AuthorizationTokenResponse(
    'access-1',
    'refresh-1',
    DateTime.now().subtract(const Duration(minutes: 1)),
    'id-1',
    'Bearer',
    ['openid'],
    null,
    null,
  );

  @override
  Future<TokenResponse> token(TokenRequest request) async {
    refreshes++;
    final error = next;
    if (error != null) throw error;
    return TokenResponse(
      'access-2',
      null,
      DateTime.now().add(const Duration(minutes: 5)),
      null,
      'Bearer',
      null,
      null,
    );
  }
}

FlutterAppAuthPlatformException _platform({String? serverError}) =>
    FlutterAppAuthPlatformException(
      code: 'token_failed',
      message: 'Failed to get token',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
        error: serverError,
      ),
    );

Future<(MobileAuthClient, _AppAuth)> _signedIn() async {
  final sdk = _AppAuth();
  final auth = MobileAuthClient(
    issuer: Uri.parse('https://issuer.test/realms/truck'),
    sdk: sdk,
  );
  await auth.signIn();
  return (auth, sdk);
}

void main() {
  test('I2: sin red al renovar conserva la sesión para reintentar', () async {
    final (auth, sdk) = await _signedIn();
    addTearDown(auth.dispose);
    sdk.next = _platform();
    await expectLater(auth.validAccessToken(), throwsA(anything));
    expect(auth.hasSession, isTrue);
    expect(auth.accessToken, 'access-1');

    sdk.next = null;
    expect(await auth.validAccessToken(), 'access-2');
    expect(sdk.refreshes, 2);
  });

  test('I2: si Keycloak rechaza la renovación se borra la sesión', () async {
    final (auth, sdk) = await _signedIn();
    addTearDown(auth.dispose);
    sdk.next = _platform(serverError: 'invalid_grant');
    await expectLater(auth.validAccessToken(), throwsA(anything));
    expect(auth.hasSession, isFalse);
    expect(auth.accessToken, isNull);
  });

  test('I2: otros fallos de renovación siguen borrando la sesión', () async {
    final (auth, sdk) = await _signedIn();
    addTearDown(auth.dispose);
    sdk.next = StateError('respuesta incompleta');
    await expectLater(auth.validAccessToken(), throwsA(anything));
    expect(auth.hasSession, isFalse);
  });
}
