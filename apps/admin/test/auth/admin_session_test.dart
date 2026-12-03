import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:truck_on_route_admin/features/auth/admin_session.dart';
import 'package:truck_on_route_admin/features/auth/me_api.dart';

import 'fake_auth.dart';

MeApi api(int status, {Map<String, Object?>? body, List<String>? seen}) =>
    MeApi(
      baseUrl: Uri.parse('http://api.test'),
      client: MockClient((request) async {
        seen?.add(request.headers['authorization'] ?? '');
        return jsonResponse(
          body ??
              {
                'error': {'code': 'x', 'message': 'x'},
              },
          status,
        );
      }),
    );

const adminBody = {
  'id': 'sub-admin',
  'name': 'Anahí Admin',
  'role': 'administrador',
  'driver_id': null,
};

void main() {
  test('sin sesión ni retorno queda en signedOut', () async {
    final session = AdminSession(auth: FakeAuth(), api: api(200));
    await session.start();
    expect(session.status, AdminSessionStatus.signedOut);
  });

  test('administrador confirmado por /me entra al panel', () async {
    final seen = <String>[];
    final session = AdminSession(
      auth: FakeAuth()..hasSession = true,
      api: api(200, body: adminBody, seen: seen),
    );
    await session.start();
    expect(session.status, AdminSessionStatus.authenticated);
    expect(session.identity!.name, 'Anahí Admin');
    expect(seen.single, 'Bearer token-de-prueba');
  });

  test('una cuenta chofer recibe acceso denegado', () async {
    final session = AdminSession(
      auth: FakeAuth()..hasSession = true,
      api: api(200, body: {...adminBody, 'role': 'chofer'}),
    );
    await session.start();
    expect(session.status, AdminSessionStatus.denied);
  });

  test('403 de la API (perfil desactivado) es acceso denegado', () async {
    final session = AdminSession(
      auth: FakeAuth()..hasSession = true,
      api: api(403),
    );
    await session.start();
    expect(session.status, AdminSessionStatus.denied);
  });

  test('401 limpia la sesión local y pide iniciar de nuevo', () async {
    final auth = FakeAuth()..hasSession = true;
    final session = AdminSession(auth: auth, api: api(401));
    await session.start();
    expect(session.status, AdminSessionStatus.failed);
    expect(session.message, contains('venció'));
    expect(auth.cleared, 1);
    expect(session.canRetry, isFalse);
  });

  test('API caída permite reintentar sin perder la sesión', () async {
    final auth = FakeAuth()..hasSession = true;
    var status = 503;
    final session = AdminSession(
      auth: auth,
      api: MeApi(
        baseUrl: Uri.parse('http://api.test'),
        client: MockClient(
          (_) async => jsonResponse(status == 200 ? adminBody : {}, status),
        ),
      ),
    );
    await session.start();
    expect(session.status, AdminSessionStatus.failed);
    expect(session.canRetry, isTrue);
    status = 200;
    await session.retry();
    expect(session.status, AdminSessionStatus.authenticated);
  });

  test('retorno inválido de Keycloak limpia y muestra error', () async {
    final auth = FakeAuth()..failRedirect = true;
    final session = AdminSession(auth: auth, api: api(200));
    await session.start();
    expect(session.status, AdminSessionStatus.failed);
    expect(auth.cleared, 1);
  });

  test('error al abrir Keycloak se informa', () async {
    final auth = FakeAuth()..failSignIn = true;
    final session = AdminSession(auth: auth, api: api(200));
    await session.signIn();
    expect(auth.signIns, 1);
    expect(session.status, AdminSessionStatus.failed);
  });

  test('cerrar sesión llama al proveedor y quita la identidad', () async {
    final auth = FakeAuth()..hasSession = true;
    final session = AdminSession(
      auth: auth,
      api: api(200, body: adminBody),
    );
    await session.start();
    await session.signOut();
    expect(auth.signOuts, 1);
    expect(session.status, AdminSessionStatus.signedOut);
    expect(session.identity, isNull);
  });
}
