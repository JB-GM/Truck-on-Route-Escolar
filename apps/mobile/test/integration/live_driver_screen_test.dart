import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/core/api_client.dart';
import 'package:truck_on_route_mobile/features/auth/mobile_auth_client.dart';
import 'package:truck_on_route_mobile/features/driver/live_driver_screen.dart';

class Auth extends MobileAuthClient {
  Auth() : super(issuer: Uri.parse('https://issuer.test'));
  @override
  Future<void> signIn() async {}
  @override
  Future<String?> validAccessToken() async => 'test';
}

void main() {
  testWidgets('administrador no abre operación móvil', (t) async {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient(
        (r) async => http.Response(
          '{"id":"admin","name":"Admin","role":"administrador"}',
          200,
        ),
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: LiveDriverScreen(auth: Auth(), api: api, loadTiles: false),
      ),
    );
    await t.tap(find.text('Entrar con Keycloak'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Esta entrada es solo para choferes'),
      findsOneWidget,
    );
    expect(find.text('Iniciar'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('inicio publica GPS y pausa detiene siguientes lecturas', (
    t,
  ) async {
    var gps = 0, puts = 0;
    String status = 'scheduled';
    Map<String, dynamic> service() => {
      'id': 's',
      'route_id': 'r',
      'route_name': 'Centro',
      'truck_id': 't',
      'truck_label': 'Camión 01',
      'driver_id': 'd',
      'service_date': '2026-12-03',
      'status': status,
      'revision': 1,
      'path': [
        [-99.0, 19.0],
        [-99.001, 19.001],
      ],
      'points': <Map<String, dynamic>>[],
      'position': null,
    };
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((r) async {
        if (r.url.path.endsWith('/me')) {
          return http.Response(
            '{"id":"sub","name":"Chofer","role":"chofer","driver_id":"d"}',
            200,
          );
        }
        if (r.url.path.endsWith('/contact')) {
          return http.Response('{"phone":"5555555555"}', 200);
        }
        if (r.url.path.endsWith('/start')) status = 'active';
        if (r.url.path.endsWith('/pause')) status = 'paused';
        if (r.method == 'PUT') {
          puts++;
          return http.Response(
            '{"latitude":19.0,"longitude":-99.0,"recorded_at":"2026-12-03T12:00:00Z","progress":0}',
            200,
          );
        }
        return http.Response(
          jsonEncode(service()),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    await t.pumpWidget(
      MaterialApp(
        home: LiveDriverScreen(
          auth: Auth(),
          api: api,
          loadTiles: false,
          locate: () async {
            gps++;
            return Position(
              longitude: -99,
              latitude: 19,
              timestamp: DateTime.now(),
              accuracy: 5,
              altitude: 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: 0,
              speedAccuracy: 0,
            );
          },
        ),
      ),
    );
    await t.tap(find.text('Entrar con Keycloak'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.textContaining('Centro'));
    expect(find.textContaining('Centro'), findsOneWidget);
    await t.ensureVisible(find.text('Iniciar', skipOffstage: false));
    await t.pump();
    await t.tap(find.text('Iniciar'));
    await t.pumpAndSettle();
    expect(gps, 1);
    expect(puts, 1);
    await t.ensureVisible(find.text('Pausar', skipOffstage: false));
    await t.pump();
    await t.tap(find.text('Pausar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Descarga');
    await t.tap(find.text('Confirmar'));
    await t.pumpAndSettle();
    expect(status, 'paused');
    await t.pump(const Duration(seconds: 61));
    await t.pumpAndSettle();
    expect(gps, 1);
    expect(puts, 1);
    expect(find.textContaining('Ubicación pausada'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
