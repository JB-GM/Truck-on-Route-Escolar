import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_admin/core/api_client.dart';
import 'package:truck_on_route_admin/features/auth/admin_session.dart';
import 'package:truck_on_route_admin/features/auth/me_api.dart';
import 'package:truck_on_route_admin/features/dashboard/live/live_admin_dashboard.dart';

import '../auth/fake_auth.dart';

void main() {
  testWidgets(
    'panel real conserva formulario ante 409 y guarda camión al reintentar',
    (t) async {
      t.view.physicalSize = const Size(1440, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var conflict = true;
      final trucks = <Map<String, dynamic>>[];
      var posts = 0;
      final api = ApiClient(
        baseUrl: 'http://api.test',
        client: MockClient((r) async {
          if (r.method == 'POST') {
            posts++;
            if (conflict) {
              return http.Response(
                '{"error":{"message":"Matricula ocupada"}}',
                409,
              );
            }
            final data = jsonDecode(r.body) as Map;
            trucks.add({
              'id': 'truck',
              'label': data['label'],
              'plate': data['plate'],
              'active': true,
            });
            return http.Response(jsonEncode(trucks.last), 201);
          }
          if (r.url.path.endsWith('/contact')) return http.Response('{}', 200);
          return http.Response(
            jsonEncode({'items': r.url.path.endsWith('/trucks') ? trucks : []}),
            200,
          );
        }),
      );
      final session = AdminSession(
        auth: FakeAuth()..hasSession = true,
        api: MeApi(
          baseUrl: Uri.parse('http://api.test'),
          client: MockClient(
            (_) async => http.Response(
              '{"id":"a","name":"Admin","role":"administrador","driver_id":null}',
              200,
            ),
          ),
        ),
      );
      await session.start();
      await t.pumpWidget(
        MaterialApp(
          home: LiveAdminDashboard(session: session, api: api),
        ),
      );
      await t.pumpAndSettle();
      // 'Camiones' aparece también en el stat-card del resumen; usar el
      // NavigationRail para evitar la ambigüedad.
      await t.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Camiones'),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Registrar camión'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).at(0), 'Camion uno');
      await t.enterText(find.byType(TextFormField).at(1), 'ESC-001');
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      expect(find.text('Matricula ocupada'), findsOneWidget);
      expect(find.text('Camion uno'), findsOneWidget);
      conflict = false;
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      expect(posts, 2);
      expect(trucks.single['plate'], 'ESC-001');
      expect(find.text('Camion uno'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      session.dispose();
    },
  );
}
