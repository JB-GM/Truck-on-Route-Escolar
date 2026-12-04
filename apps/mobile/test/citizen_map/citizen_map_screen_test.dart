import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/contact/municipality_contact.dart';
import 'package:truck_on_route_mobile/features/notices/notice.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_location.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_screen.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_route_map.dart';
import 'package:truck_on_route_mobile/features/citizen_map/demo_public_routes.dart';
import 'package:truck_on_route_mobile/features/citizen_map/map_view_data.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_route_models.dart';

final t0 = DateTime.utc(2026, 12, 3, 18);

PublicRouteSummary summary(
  String id,
  String name, {
  String status = 'active',
}) => PublicRouteSummary.fromJson({
  'id': id,
  'name': name,
  'distance_m': null,
  'service': {'id': 's-$id', 'status': status, 'truck_label': 'Camión $id'},
});

PublicRouteDetail detail({
  String status = 'active',
  bool withPosition = true,
  bool stale = false,
  int? eta = 5,
  String serviceId = 's-a',
}) => PublicRouteDetail.fromJson({
  'id': 'a',
  'name': 'Ruta Centro',
  'path': const [
    [-99.13, 19.43],
    [-99.12, 19.43],
  ],
  'points': [
    {
      'id': 'p1',
      'name': 'Plaza',
      'latitude': 19.43,
      'longitude': -99.128,
      'sequence': 1,
      'status': 'attended',
    },
    {
      'id': 'p2',
      'name': 'Mercado',
      'latitude': 19.43,
      'longitude': -99.122,
      'sequence': 2,
      'status': 'pending',
    },
  ],
  'service': {
    'id': serviceId,
    'status': status,
    'truck_label': 'Camión a',
    'revision': 1,
    'position': withPosition
        ? {
            'latitude': 19.43,
            'longitude': -99.125,
            'recorded_at': t0.toIso8601String(),
            'progress': 0.4,
          }
        : null,
    'stale': stale,
    'eta_by_point': [
      {'point_id': 'p1', 'eta_minutes': null},
      {'point_id': 'p2', 'eta_minutes': eta},
    ],
  },
});

class FakeApi {
  List<PublicRouteSummary> routes = [
    summary('a', 'Ruta Centro'),
    summary('b', 'Ruta Norte', status: 'paused'),
  ];
  PublicRouteDetail? routeDetail = detail();
  bool failList = false;
  bool failDetail = false;
  int listCalls = 0;
  String? lastSearch;
  double? lastLatitude;
  int detailCalls = 0;

  /// Si no es null, el detalle queda pendiente hasta completarlo.
  Completer<PublicRouteDetail>? pendingDetail;

  Future<List<PublicRouteSummary>> loadRoutes({
    String? search,
    double? latitude,
    double? longitude,
  }) async {
    listCalls++;
    lastSearch = search;
    lastLatitude = latitude;
    if (failList) throw Exception('sin red');
    return routes;
  }

  Future<PublicRouteDetail> loadDetail(String id) async {
    detailCalls++;
    if (pendingDetail case final pending?) return pending.future;
    if (failDetail) throw Exception('sin red');
    return routeDetail ?? (throw const PublicRouteNotFound());
  }
}

void main() {
  late FakeApi api;
  late CitizenMapController controller;

  setUp(() {
    api = FakeApi();
    controller = CitizenMapController(
      loadRoutes: api.loadRoutes,
      loadDetail: api.loadDetail,
      clock: () => t0.add(const Duration(seconds: 30)),
    );
  });

  tearDown(() => controller.dispose());

  Future<void> open(WidgetTester tester, {LocationProvider? locate}) async {
    // Alto suficiente para ver mapa y puntos sin desplazar la lista.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CitizenMapScreen(
          controller: controller,
          locate: locate,
          loadTiles: false,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> openRoute(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Ruta Centro'));
    await tester.pump();
  }

  testWidgets('lista rutas activas y en pausa sin sesión', (tester) async {
    await open(tester);
    expect(find.text('Rutas de recolección'), findsOneWidget);
    expect(find.text('Ruta Centro'), findsOneWidget);
    expect(find.text('Ruta Norte'), findsOneWidget);
    expect(find.text('En recorrido'), findsOneWidget);
    expect(find.text('En pausa'), findsOneWidget);
  });

  testWidgets('búsqueda manual por nombre', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), ' centro ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(api.lastSearch, 'centro');
  });

  testWidgets('lista vacía', (tester) async {
    api.routes = [];
    await open(tester);
    expect(
      find.text('No hay rutas en recorrido en este momento.'),
      findsOneWidget,
    );
  });

  testWidgets('error HTTP en listado con reintento', (tester) async {
    api.failList = true;
    await open(tester);
    expect(find.text('No se pudieron consultar las rutas.'), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsOneWidget);

    api.failList = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    expect(find.text('Ruta Centro'), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsNothing);
  });

  testWidgets('detalle en vivo con ETA del servidor y vuelta al listado', (
    tester,
  ) async {
    await openRoute(tester);
    expect(find.text('En recorrido'), findsWidgets);
    expect(find.text('Llegada aproximada: 5 min'), findsOneWidget);
    expect(find.text('Atendido'), findsOneWidget);
    expect(find.textContaining('Última actualización'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver al listado'));
    await tester.pump();
    expect(find.text('Rutas de recolección'), findsOneWidget);
  });

  testWidgets('sin posición: no inventa ubicación', (tester) async {
    api.routeDetail = detail(withPosition: false, stale: true, eta: null);
    await openRoute(tester);
    expect(find.text('Sin ubicación del camión'), findsOneWidget);
    expect(find.textContaining('Última actualización'), findsNothing);
    expect(find.text('Llegada aproximada no disponible'), findsOneWidget);
  });

  testWidgets('pausa: ETA no disponible', (tester) async {
    api.routeDetail = detail(status: 'paused', eta: null);
    await openRoute(tester);
    expect(find.text('Recorrido en pausa'), findsOneWidget);
    expect(find.text('Llegada aproximada no disponible'), findsOneWidget);
  });

  testWidgets('datos antiguos: sin actualización', (tester) async {
    api.routeDetail = detail(stale: true);
    await openRoute(tester);
    expect(find.text('Sin actualización'), findsOneWidget);
    expect(find.text('Llegada aproximada no disponible'), findsOneWidget);
  });

  testWidgets('sin red conserva el último detalle', (tester) async {
    await openRoute(tester);
    api.failDetail = true;
    await controller.refreshDetail();
    await tester.pump();
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(find.text('Llegada aproximada: 5 min'), findsOneWidget);
  });

  testWidgets('recorrido terminado vuelve al listado con aviso', (
    tester,
  ) async {
    await openRoute(tester);
    api.routeDetail = null;
    api.routes = [summary('b', 'Ruta Norte', status: 'paused')];
    await controller.refreshDetail();
    await tester.pump();
    expect(
      find.text('El recorrido de esta ruta ya no está activo.'),
      findsOneWidget,
    );
    expect(find.text('Ruta Norte'), findsOneWidget);
  });

  testWidgets('consulta cada 60 s y se detiene al salir', (tester) async {
    await open(tester);
    expect(api.listCalls, 1);
    await tester.pump(const Duration(seconds: 60));
    expect(api.listCalls, 2);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(controller.isPolling, isFalse);
    await tester.pump(const Duration(minutes: 3));
    expect(api.listCalls, 2);
  });

  testWidgets('modo demo identificado y libera su controlador', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CitizenMapScreen.demo(loadTiles: false)),
    );
    await tester.pump();
    expect(find.text(demoDataNotice), findsOneWidget);
    expect(find.textContaining('DEMO ·'), findsWidgets);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });

  group('mapa', () {
    testWidgets('muestra mapa, atribución OSM y leyenda gris/verde', (
      tester,
    ) async {
      await openRoute(tester);
      await tester.pump();
      expect(find.byType(CitizenRouteMap), findsOneWidget);
      expect(find.text(osmAttribution), findsOneWidget);
      expect(find.text('Recorrido'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.byTooltip('Camión a'), findsOneWidget);
      expect(find.byTooltip('Mercado'), findsOneWidget);
    });

    testWidgets('sin posición no dibuja el camión', (tester) async {
      api.routeDetail = detail(withPosition: false, eta: null);
      await openRoute(tester);
      await tester.pump();
      expect(find.byType(CitizenRouteMap), findsOneWidget);
      expect(find.byTooltip('Camión a'), findsNothing);
      expect(find.byTooltip('Plaza'), findsOneWidget);
    });
  });

  group('avisos y contacto (tarea 5)', () {
    Future<void> settleRoute(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('abre avisos de ejemplo y pausa la consulta del mapa', (
      tester,
    ) async {
      await open(tester);
      expect(controller.isPolling, isTrue);
      await tester.tap(find.byTooltip('Avisos'));
      await settleRoute(tester);
      expect(find.text('Avisos del servicio'), findsOneWidget);
      expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
      expect(controller.isPolling, isFalse);

      final calls = api.listCalls;
      await tester.pageBack();
      await settleRoute(tester);
      expect(find.text('Rutas de recolección'), findsOneWidget);
      expect(controller.isPolling, isTrue);
      expect(api.listCalls, calls + 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('abre el contacto del municipio de ejemplo', (tester) async {
      await openRoute(tester);
      await tester.tap(find.byTooltip('Contacto'));
      await settleRoute(tester);
      expect(find.text('Contacto del municipio'), findsOneWidget);
      expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
      expect(find.text('Teléfono'), findsOneWidget);
      await tester.pageBack();
      await settleRoute(tester);
      expect(controller.selectedRouteId, 'a');
      expect(controller.isPolling, isTrue);
    });

    testWidgets('con datos reales no muestra la marca de ejemplo', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CitizenMapScreen(
            controller: controller,
            loadTiles: false,
            loadNotices: ({routeId}) async => [],
            loadContact: () async => const MunicipalityContact(),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Contacto'));
      await settleRoute(tester);
      expect(find.text('Contacto aún no configurado'), findsOneWidget);
      expect(find.textContaining('Datos de ejemplo'), findsNothing);
      await tester.pageBack();
      await settleRoute(tester);
      await tester.tap(find.byTooltip('Avisos'));
      await settleRoute(tester);
      expect(find.text('Sin avisos por ahora.'), findsOneWidget);
      expect(find.textContaining('Datos de ejemplo'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('avisos de la ruta abierta y de todas desde el listado', (
      tester,
    ) async {
      final requested = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: CitizenMapScreen(
            controller: controller,
            loadTiles: false,
            loadNotices: ({routeId}) async {
              requested.add(routeId);
              return [
                Notice(
                  id: 'n1',
                  routeId: 'a',
                  message: 'Retraso por lluvia',
                  createdAt: t0,
                ),
              ];
            },
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Avisos'));
      await settleRoute(tester);
      expect(find.text('Retraso por lluvia'), findsOneWidget);
      await tester.pageBack();
      await settleRoute(tester);

      await tester.tap(find.text('Ruta Centro'));
      await tester.pump();
      await tester.tap(find.byTooltip('Avisos'));
      await settleRoute(tester);
      expect(requested, [null, 'a']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('contacto: error de red con reintento', (tester) async {
      var fail = true;
      await tester.pumpWidget(
        MaterialApp(
          home: CitizenMapScreen(
            controller: controller,
            loadTiles: false,
            loadContact: () async {
              if (fail) throw Exception('sin red');
              return const MunicipalityContact(phone: '+52 55 1234 5678');
            },
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Contacto'));
      await settleRoute(tester);
      expect(find.text('No se pudo cargar el contacto.'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Reintentar'));
      await settleRoute(tester);
      expect(find.text('Teléfono'), findsOneWidget);
      expect(find.text('+52 55 1234 5678'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('GPS', () {
    testWidgets('con ubicación consulta cercanía y abre la más cercana', (
      tester,
    ) async {
      await open(
        tester,
        locate: () async => const CitizenLocation(
          LocationOutcome.found,
          latitude: 19.43,
          longitude: -99.125,
        ),
      );
      await tester.pump();
      expect(api.lastLatitude, 19.43);
      expect(controller.selectedRouteId, 'a');
      expect(find.byType(CitizenRouteMap), findsOneWidget);

      await tester.tap(find.byTooltip('Volver al listado'));
      await tester.pump();
      expect(
        find.text('Se muestra primero la ruta más cercana a ti.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ruta Norte'));
      await tester.pump();
      expect(controller.selectedRouteId, 'b');
    });

    testWidgets('permiso rechazado: buscador y reintento a petición', (
      tester,
    ) async {
      var calls = 0;
      await open(
        tester,
        locate: () async {
          calls++;
          return const CitizenLocation(LocationOutcome.denied);
        },
      );
      await tester.pump();
      expect(
        find.text('Sin ubicación. Busca tu ruta por nombre.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(controller.selectedRouteId, isNull);
      expect(calls, 1);

      await tester.tap(find.text('Usar mi ubicación'));
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('permiso bloqueado: no insiste', (tester) async {
      await open(
        tester,
        locate: () async => const CitizenLocation(LocationOutcome.blocked),
      );
      await tester.pump();
      expect(find.textContaining('bloqueado'), findsOneWidget);
      expect(find.text('Usar mi ubicación'), findsNothing);
    });

    testWidgets('GPS apagado: continúa con el buscador', (tester) async {
      await open(
        tester,
        locate: () async =>
            const CitizenLocation(LocationOutcome.serviceDisabled),
      );
      await tester.pump();
      expect(find.textContaining('está apagada'), findsOneWidget);
      expect(find.text('Ruta Centro'), findsOneWidget);
    });
  });

  // M3 · ciclo de vida del mapa (spec 40). AppLifecycleListener necesita las
  // transiciones en orden: resumed ↔ inactive ↔ hidden.
  group('ciclo de vida (M3)', () {
    void hideApp(WidgetTester tester) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    }

    void showApp(WidgetTester tester) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    testWidgets('ocultar la app suspende la consulta y volver la reanuda', (
      tester,
    ) async {
      await open(tester);
      expect(controller.isPolling, isTrue);

      hideApp(tester);
      expect(controller.isPolling, isFalse);
      final calls = api.listCalls;
      await tester.pump(const Duration(minutes: 3));
      expect(api.listCalls, calls);

      showApp(tester);
      expect(controller.isPolling, isTrue);
      await tester.pump(const Duration(seconds: 60));
      expect(api.listCalls, calls + 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ocultar y volver varias veces no duplica el timer', (
      tester,
    ) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        hideApp(tester);
        showApp(tester);
      }
      final calls = api.listCalls;
      await tester.pump(const Duration(seconds: 60));
      expect(api.listCalls, calls + 1);
      await tester.pump(const Duration(seconds: 60));
      expect(api.listCalls, calls + 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('volver a la app con avisos encima no reanuda el mapa', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byTooltip('Avisos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(controller.isPolling, isFalse);

      hideApp(tester);
      showApp(tester);
      expect(controller.isPolling, isFalse);
      final calls = api.listCalls;
      await tester.pump(const Duration(minutes: 2));
      expect(api.listCalls, calls);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('en el detalle refresca la ruta, no el listado', (
      tester,
    ) async {
      await openRoute(tester);
      final list = api.listCalls;
      final details = api.detailCalls;
      await tester.pump(const Duration(seconds: 60));
      expect(api.detailCalls, details + 1);
      expect(api.listCalls, list);
      await tester.pumpWidget(const SizedBox());
    });

    // C3 (coordinado con Oswaldo, #6): una respuesta que llega con la app
    // oculta no debe consumir el aviso de cercanía sin mostrarlo.
    testWidgets('respuesta en vuelo con la app oculta: el aviso de '
        'cercanía se muestra al volver', (tester) async {
      api.routeDetail = detail(eta: 12, serviceId: 's-m3-c3');
      await openRoute(tester);
      await tester.tap(
        find.byTooltip('Avisarme al acercarse (con la app abierta)').last,
      );
      await tester.pump();
      expect(find.textContaining('aproximado'), findsNothing);

      final pending = api.pendingDetail = Completer<PublicRouteDetail>();
      final refresh = controller.refreshDetail();
      hideApp(tester);
      pending.complete(detail(eta: 3, serviceId: 's-m3-c3'));
      await refresh;
      // Sin dibujar cuadros mientras está oculta, como en el dispositivo.

      showApp(tester);
      await tester.pump();
      await tester.pump();
      expect(
        find.text('El camión llegará a Mercado en unos 3 min (aproximado).'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
