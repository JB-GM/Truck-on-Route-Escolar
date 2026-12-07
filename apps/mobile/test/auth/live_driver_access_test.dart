import 'package:flutter/material.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/core/api_client.dart';
import 'package:truck_on_route_mobile/features/auth/mobile_auth_client.dart';
import 'package:truck_on_route_mobile/features/driver/live_driver_screen.dart';

/// SDK falso: cuenta cierres de sesión en Keycloak y borrados locales.
class _Auth extends MobileAuthClient {
  _Auth({this.cancel = false, this.failSignOut = false})
    : super(issuer: Uri.parse('https://issuer.test'));
  final bool cancel, failSignOut;
  int signIns = 0, signOuts = 0, clears = 0;

  @override
  Future<void> signIn() async {
    signIns++;
    if (cancel) {
      throw FlutterAppAuthUserCancelledException(
        code: 'user_cancelled',
        message: 'cancelado',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
      );
    }
  }

  @override
  Future<String?> validAccessToken() async => 'test';

  @override
  Future<void> signOut() async {
    signOuts++;
    if (failSignOut) throw StateError('Keycloak no respondió');
  }

  @override
  void clearLocalSession() {
    clears++;
    super.clearLocalSession();
  }
}

ApiClient _api(String role) => ApiClient(
  baseUrl: 'http://api.test',
  client: MockClient(
    (r) async =>
        http.Response('{"id":"x","name":"Cuenta","role":"$role"}', 200),
  ),
);

Future<void> _open(WidgetTester t, _Auth auth, ApiClient api) => t.pumpWidget(
  MaterialApp(
    home: LiveDriverScreen(auth: auth, api: api, loadTiles: false),
  ),
);

void main() {
  testWidgets(
    'I1: administrador por error cierra la sesión SSO para poder cambiar '
    'de cuenta',
    (t) async {
      final auth = _Auth();
      await _open(t, auth, _api('administrador'));
      await t.tap(find.text('Entrar con Keycloak'));
      await t.pumpAndSettle();
      expect(auth.signOuts, 1);
      expect(
        find.textContaining('Entra con tu cuenta de chofer'),
        findsOneWidget,
      );
      expect(find.text('Iniciar'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('I1: si Keycloak no responde al cerrar, borra la sesión local', (
    t,
  ) async {
    final auth = _Auth(failSignOut: true);
    await _open(t, auth, _api('administrador'));
    await t.tap(find.text('Entrar con Keycloak'));
    await t.pumpAndSettle();
    expect(auth.signOuts, 1);
    expect(auth.clears, greaterThan(0));
    expect(auth.hasSession, isFalse);
    expect(find.textContaining('solo para choferes'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('I1: cancelar Keycloak se informa como cancelación', (t) async {
    final auth = _Auth(cancel: true);
    await _open(t, auth, _api('chofer'));
    await t.tap(find.text('Entrar con Keycloak'));
    await t.pumpAndSettle();
    expect(find.text('Cancelaste el inicio de sesión.'), findsOneWidget);
    expect(find.text('Entrar con Keycloak'), findsOneWidget);
    expect(auth.signOuts, 0);
    await t.pumpWidget(const SizedBox());
  });
}
