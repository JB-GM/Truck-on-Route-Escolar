import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_admin/features/auth/browser_transport.dart';
import 'package:truck_on_route_admin/features/auth/web_pkce_client.dart';

class FakeBrowser implements BrowserTransport {
  @override
  Uri currentUri = Uri.parse('https://panel.example.com/');
  String? pending;
  Uri? destination;
  @override
  String? readPending() => pending;
  @override
  void writePending(String value) {
    pending = value;
  }

  @override
  void clearPending() {
    pending = null;
  }

  @override
  void navigate(Uri uri) {
    destination = uri;
  }

  @override
  void replaceLocation(Uri uri) {
    currentUri = uri;
  }
}

void main() {
  final issuer = Uri.parse('https://auth.example.com/realms/truck');
  final callback = Uri.parse('https://panel.example.com/auth/callback');
  http.Client provider() => MockClient((request) async {
    if (request.url.path.endsWith('openid-configuration')) {
      return http.Response(
        jsonEncode({
          'issuer': issuer.toString(),
          'authorization_endpoint': '$issuer/protocol/openid-connect/auth',
          'token_endpoint': '$issuer/protocol/openid-connect/token',
          'jwks_uri': '$issuer/protocol/openid-connect/certs',
          'response_types_supported': ['code'],
          'subject_types_supported': ['public'],
          'id_token_signing_alg_values_supported': ['RS256'],
          'scopes_supported': ['openid', 'profile', 'email'],
        }),
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    return http.Response(
      jsonEncode({
        'access_token': 'invalid-test-access',
        'id_token': 'invalid-test-id',
        'token_type': 'Bearer',
        'expires_in': 300,
      }),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  });
  WebPkceClient create(FakeBrowser browser) => WebPkceClient(
    issuer: issuer,
    redirectUri: callback,
    browser: browser,
    httpClient: provider(),
  );

  test('cancelar localmente impide restaurar un acceso en curso', () async {
    final browser = FakeBrowser();
    final auth = create(browser);
    addTearDown(auth.dispose);
    final pending = auth.signIn();
    auth.clearLocalSession();
    await expectLater(pending, throwsStateError);
    expect(browser.pending, isNull);
    expect(browser.destination, isNull);
  });

  test(
    'genera code+S256 y solo conserva el intento transitorio, sin tokens',
    () async {
      final browser = FakeBrowser();
      final auth = create(browser);
      addTearDown(auth.dispose);
      await auth.signIn();
      final query = browser.destination!.queryParameters;
      final pending = jsonDecode(browser.pending!) as Map<String, dynamic>;
      expect(query['response_type'], 'code');
      expect(query['code_challenge_method'], 'S256');
      expect(query['client_id'], 'truck-admin-web');
      expect(query['client_secret'], isNull);
      expect(query['state'], pending['state']);
      expect(query['code_challenge'], isNot(pending['verifier']));
      expect((pending['verifier'] as String).length, inInclusiveRange(43, 128));
      expect(pending.containsKey('access_token'), false);
      expect(auth.hasSession, false);
      expect(auth.isBusy, false);
    },
  );
  test('rechaza state diferente y borra código/estado de la URL', () async {
    final browser = FakeBrowser();
    final auth = create(browser);
    addTearDown(auth.dispose);
    await auth.signIn();
    browser.currentUri = callback.replace(
      queryParameters: {
        'code': 'test-code',
        'state': 'wrong',
        'tab': 'profile',
      },
    );
    await expectLater(auth.completeRedirect(), throwsStateError);
    expect(browser.pending, isNull);
    expect(browser.currentUri.queryParameters, {'tab': 'profile'});
    expect(auth.hasSession, false);
  });
  test('rechaza intento vencido y respuesta de error del proveedor', () async {
    final browser = FakeBrowser();
    final auth = create(browser);
    addTearDown(auth.dispose);
    await auth.signIn();
    final pending = jsonDecode(browser.pending!) as Map<String, dynamic>;
    pending['created_at'] = DateTime.now()
        .subtract(const Duration(minutes: 11))
        .toUtc()
        .toIso8601String();
    browser.pending = jsonEncode(pending);
    browser.currentUri = callback.replace(
      queryParameters: {
        'code': 'test-code',
        'state': pending['state'] as String,
      },
    );
    await expectLater(auth.completeRedirect(), throwsStateError);
    expect(browser.currentUri.queryParameters, isEmpty);
    await auth.signIn();
    final state =
        (jsonDecode(browser.pending!) as Map<String, dynamic>)['state']
            as String;
    browser.currentUri = callback.replace(
      queryParameters: {'error': 'access_denied', 'state': state},
    );
    await expectLater(auth.completeRedirect(), throwsStateError);
    expect(browser.pending, isNull);
  });
  test('una identidad inválida no crea sesión', () async {
    final browser = FakeBrowser();
    final auth = create(browser);
    addTearDown(auth.dispose);
    await auth.signIn();
    final state =
        (jsonDecode(browser.pending!) as Map<String, dynamic>)['state']
            as String;
    browser.currentUri = callback.replace(
      queryParameters: {'code': 'test-code', 'state': state},
    );
    await expectLater(auth.completeRedirect(), throwsStateError);
    expect(auth.hasSession, false);
    expect(browser.pending, isNull);
    expect(browser.currentUri.queryParameters, isEmpty);
  });
  test('callback de otro origen o HTTP sin permiso se rechazan', () {
    expect(
      () => WebPkceClient(
        issuer: issuer,
        redirectUri: Uri.parse('https://other.example.com/callback'),
        browser: FakeBrowser(),
      ),
      throwsArgumentError,
    );
    expect(
      () => WebPkceClient(
        issuer: Uri.parse('http://auth.example.com/realms/truck'),
        redirectUri: callback,
        browser: FakeBrowser(),
      ),
      throwsArgumentError,
    );
  });
}
