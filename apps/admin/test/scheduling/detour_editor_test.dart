import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:truck_on_route_admin/core/api_client.dart';
import 'package:truck_on_route_admin/features/scheduling/service_map.dart';

Map<String, dynamic> service([double? progress = .5]) => {
  'id': 's1',
  'status': 'paused',
  'revision': 2,
  'path': [
    [0.0, 0.0],
    [.01, 0.0],
    [.04, 0.0],
  ],
  'position': progress == null
      ? null
      : {'latitude': 0.0, 'longitude': progress * .04, 'progress': progress},
  'points': [
    {
      'id': 'done',
      'sequence': 1,
      'latitude': 0.0,
      'longitude': .01,
      'status': 'attended',
    },
    {
      'id': 'pending',
      'sequence': 2,
      'latitude': 0.0,
      'longitude': .04,
      'status': 'pending',
    },
  ],
};
Future<void> open(
  WidgetTester t,
  Map<String, dynamic> data,
  ApiClient api,
) async {
  t.view.physicalSize = const Size(1200, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) =>
                  DetourEditor(api: api, service: data, loadMapTiles: false),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Abrir'));
  await t.pumpAndSettle();
}

List<LatLng> draft(WidgetTester t) {
  final lines = t.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines;
  return lines.isEmpty ? [] : lines.single.points;
}

Future<void> add(WidgetTester t, String lat, String lon) async {
  await t.enterText(find.widgetWithText(TextField, 'Latitud'), lat);
  await t.enterText(find.widgetWithText(TextField, 'Longitud'), lon);
  await t.tap(find.byTooltip('Añadir coordenada'));
  await t.pumpAndSettle();
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final progress in [0.0, .25, .5, 1.0]) {
    testWidgets('precarga solo pendiente con progreso $progress', (t) async {
      final data = service(progress), before = jsonEncode(service(progress));
      final api = ApiClient(baseUrl: 'http://api.test');
      addTearDown(api.close);
      await open(t, data, api);
      if (progress == 1) {
        expect(draft(t), isEmpty);
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Guardar desvío'),
              )
              .onPressed,
          isNull,
        );
      } else {
        expect(draft(t), [
          LatLng(0, progress * .04),
          if (progress == 0) const LatLng(0, .01),
          const LatLng(0, .04),
        ]);
      }
      expect(find.byTooltip('Última ubicación del camión'), findsOneWidget);
      expect(
        t.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
        hasLength(2),
      );
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(jsonEncode(data), before);
    });
  }
  testWidgets('sin posición copia todo y permite borrar', (t) async {
    final data = service(null), before = jsonEncode(service(null));
    final api = ApiClient(baseUrl: 'http://api.test');
    addTearDown(api.close);
    await open(t, data, api);
    expect(draft(t), [
      const LatLng(0, 0),
      const LatLng(0, .01),
      const LatLng(0, .04),
    ]);
    await t.tap(find.text('Borrar trazado'));
    await t.pumpAndSettle();
    expect(draft(t), isEmpty);
    expect(find.byTooltip('Última ubicación del camión'), findsNothing);
    expect(jsonEncode(data), before);
  });
  testWidgets('borrar y deshacer conservan ancla; rechaza valores no finitos', (
    t,
  ) async {
    final api = ApiClient(baseUrl: 'http://api.test');
    addTearDown(api.close);
    await open(t, service(), api);
    await t.tap(find.text('Borrar trazado'));
    await t.pumpAndSettle();
    expect(
      t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Deshacer'))
          .onPressed,
      isNull,
    );
    for (final input in [
      ['NaN', '0'],
      ['0', 'NaN'],
      ['Infinity', '0'],
      ['0', '-Infinity'],
      ['91', '0'],
      ['0', '181'],
      ['', '0'],
    ]) {
      await add(t, input[0], input[1]);
      expect(find.text('Coordenadas inválidas.'), findsOneWidget);
      expect(draft(t), isEmpty);
    }
    await add(t, '0', '.02');
    expect(draft(t), isEmpty);
    await add(t, '0', '.03');
    expect(draft(t), [const LatLng(0, .02), const LatLng(0, .03)]);
    expect(find.text('Coordenadas inválidas.'), findsNothing);
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(draft(t), isEmpty);
    expect(find.byTooltip('Última ubicación del camión'), findsOneWidget);
  });
  testWidgets(
    'PATCH solo pendiente; guardado bloquea cambios y error conserva borrador',
    (t) async {
      final response = Completer<http.Response>(), requests = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'http://api.test',
        client: MockClient((r) {
          requests.add(r);
          return requests.length == 1
              ? response.future
              : Future.value(http.Response('{}', 200));
        }),
      );
      addTearDown(api.close);
      final data = service(), before = jsonEncode(service());
      await open(t, data, api);
      await t.tap(find.text('Guardar desvío'));
      await t.pump();
      expect(requests, hasLength(1));
      expect(requests.single.method, 'PATCH');
      expect(requests.single.url.path, '/api/v1/services/s1');
      expect(jsonDecode(requests.single.body), {
        'remaining_path': [
          [.02, 0.0],
          [.04, 0.0],
        ],
      });
      for (final field in t.widgetList<TextField>(find.byType(TextField))) {
        expect(field.enabled, isFalse);
      }
      expect(
        t
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Añadir coordenada'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(
        t
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Borrar trazado'),
            )
            .onPressed,
        isNull,
      );
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Guardar desvío'),
            )
            .onPressed,
        isNull,
      );
      t.widget<FlutterMap>(find.byType(FlutterMap)).options.onTap!(
        const TapPosition(Offset.zero, Offset.zero),
        const LatLng(1, 1),
      );
      await t.pump();
      expect(draft(t), [const LatLng(0, .02), const LatLng(0, .04)]);
      response.complete(
        http.Response(
          '{"error":{"message":"Revisa los puntos pendientes"}}',
          400,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Revisa los puntos pendientes'), findsOneWidget);
      expect(draft(t), [const LatLng(0, .02), const LatLng(0, .04)]);
      await t.tap(find.text('Guardar desvío'));
      await t.pumpAndSettle();
      expect(find.byType(DetourEditor), findsNothing);
      expect(requests, hasLength(2));
      expect(jsonEncode(data), before);
    },
  );
  testWidgets('rechaza duplicado consecutivo por texto y por toque', (t) async {
    final api = ApiClient(baseUrl: 'http://api.test');
    addTearDown(api.close);
    await open(t, service(null), api);
    // El borrador ya tiene [LatLng(0,0), LatLng(0,.01), LatLng(0,.04)].
    // Añadir un punto igual al último debe mostrar error y no extender el borrador.
    await add(t, '0', '.04');
    expect(find.text('Coordenadas inválidas.'), findsOneWidget);
    expect(draft(t), [
      const LatLng(0, 0),
      const LatLng(0, .01),
      const LatLng(0, .04),
    ]);
    // Toque en el mapa con mismas coordenadas que el último punto tampoco agrega.
    await add(t, '0', '.03');
    expect(draft(t), hasLength(4));
    t.widget<FlutterMap>(find.byType(FlutterMap)).options.onTap!(
      const TapPosition(Offset.zero, Offset.zero),
      const LatLng(0, .03),
    );
    await t.pump();
    expect(draft(t), hasLength(4));
  });
}
