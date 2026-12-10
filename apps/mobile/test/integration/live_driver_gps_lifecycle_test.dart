import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/core/api_client.dart';
import 'package:truck_on_route_mobile/features/auth/mobile_auth_client.dart';
import 'package:truck_on_route_mobile/features/driver/live_driver_screen.dart';

// R1 (issue #4): una lectura GPS pendiente al ocultar la app no debe
// publicarse al volver. GPS y HTTP simulados: no sustituye la prueba física.

class _Auth extends MobileAuthClient {
  _Auth() : super(issuer: Uri.parse('https://issuer.test'));
  @override
  Future<void> signIn() async {}
  @override
  Future<String?> validAccessToken() async => 'test';
}

/// Lectura ficticia de prueba, no es una ubicación real.
Position _reading(double latitude) => Position(
  longitude: -99,
  latitude: latitude,
  timestamp: DateTime.now(),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

/// Servidor simulado con un recorrido; registra cada PUT de posición.
class _Server {
  String status = 'scheduled';
  final published = <Map<String, dynamic>>[];

  Map<String, dynamic> service() => {
    'id': 's',
    'route_id': 'r',
    'route_name': 'Centro',
    'truck_id': 't',
    'truck_label': 'Camión 01',
    'driver_id': 'd',
    'service_date': '2026-12-08',
    'status': status,
    'revision': 1,
    'path': [
      [-99.0, 19.0],
      [-99.001, 19.001],
    ],
    'points': <Map<String, dynamic>>[],
    'position': null,
  };

  ApiClient api() => ApiClient(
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
      if (r.method == 'PUT') {
        final body = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
        published.add(body);
        return http.Response(
          jsonEncode({...body, 'progress': 0}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode(service()),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

void main() {
  Future<List<Completer<Position>>> openAndStart(
    WidgetTester t,
    _Server server,
  ) async {
    final readings = <Completer<Position>>[];
    await t.pumpWidget(
      MaterialApp(
        home: LiveDriverScreen(
          auth: _Auth(),
          api: server.api(),
          loadTiles: false,
          locate: () {
            final reading = Completer<Position>();
            readings.add(reading);
            return reading.future;
          },
        ),
      ),
    );
    await t.tap(find.text('Entrar con Keycloak'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Iniciar', skipOffstage: false));
    await t.pump();
    await t.tap(find.text('Iniciar'));
    await _settle(t);
    return readings;
  }

  testWidgets('R1: sin ocultar la app, la lectura pendiente sí se publica', (
    t,
  ) async {
    final server = _Server();
    final readings = await openAndStart(t, server);
    expect(server.status, 'active');
    expect(readings, hasLength(1));
    expect(server.published, isEmpty);

    readings.single.complete(_reading(19.0001));
    await _settle(t);
    expect(server.published, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('R1: lectura pendiente al ocultar y volver se descarta; '
      'la siguiente lectura sí se publica', (t) async {
    final server = _Server();
    final readings = await openAndStart(t, server);
    expect(readings, hasLength(1));

    // Ocultar y volver mientras la primera lectura sigue pendiente.
    _lifecycle(t, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await _settle(t);

    // La lectura anterior llega después de volver: no se publica.
    readings.first.complete(_reading(19.0001));
    await _settle(t);
    expect(server.published, isEmpty);

    // En el siguiente ciclo de 60 s se toma y publica una lectura nueva.
    await t.pump(const Duration(seconds: 61));
    await _settle(t);
    expect(readings, hasLength(2));
    readings[1].complete(_reading(19.0002));
    await _settle(t);
    expect(server.published, hasLength(1));
    expect(server.published.single['latitude'], 19.0002);
    await t.pumpWidget(const SizedBox());
  });
}

void _lifecycle(WidgetTester t, List<AppLifecycleState> states) {
  for (final state in states) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Deja avanzar las respuestas simuladas sin esperar animaciones infinitas.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}
