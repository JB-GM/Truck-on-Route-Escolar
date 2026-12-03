import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:truck_on_route_admin/features/auth/admin_auth_gate.dart';
import 'package:truck_on_route_admin/features/auth/admin_session.dart';
import 'package:truck_on_route_admin/features/auth/me_api.dart';

import 'fake_auth.dart';

void main() {
  Widget app(AdminSession Function() create) => MaterialApp(
    home: AdminAuthGate(
      createSession: create,
      builder: (context, identity, onSignOut, _) => AdminSessionFrame(
        identity: identity,
        onSignOut: onSignOut,
        child: const Text('Panel protegido'),
      ),
    ),
  );

  AdminSession session(
    FakeAuth auth,
    int status, [
    Map<String, Object?>? body,
  ]) => AdminSession(
    auth: auth,
    api: MeApi(
      baseUrl: Uri.parse('http://api.test'),
      client: MockClient((_) async => jsonResponse(body ?? {}, status)),
    ),
  );

  testWidgets('sin sesión muestra el botón de Keycloak y no el panel', (
    tester,
  ) async {
    final auth = FakeAuth();
    await tester.pumpWidget(app(() => session(auth, 200)));
    await tester.pumpAndSettle();
    expect(find.text('Acceso de administración'), findsOneWidget);
    expect(find.text('Panel protegido'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pump();
    expect(auth.signIns, 1);
  });

  testWidgets('administrador ve el panel con su nombre y cerrar sesión', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        () => session(FakeAuth()..hasSession = true, 200, {
          'id': 'sub-admin',
          'name': 'Anahí Admin',
          'role': 'administrador',
          'driver_id': null,
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Panel protegido'), findsOneWidget);
    expect(find.textContaining('Anahí Admin'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
  });

  testWidgets('chofer ve acceso denegado', (tester) async {
    await tester.pumpWidget(
      app(
        () => session(FakeAuth()..hasSession = true, 200, {
          'id': 'sub-chofer',
          'name': 'Chofer',
          'role': 'chofer',
          'driver_id': 'd1',
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Acceso denegado'), findsOneWidget);
    expect(find.text('Panel protegido'), findsNothing);
  });

  testWidgets('configuración inválida lo indica sin fallar', (tester) async {
    await tester.pumpWidget(app(() => throw ArgumentError('sin issuer')));
    await tester.pumpAndSettle();
    expect(find.textContaining('KEYCLOAK_ISSUER'), findsOneWidget);
  });
}
