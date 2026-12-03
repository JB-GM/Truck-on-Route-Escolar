import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_screen.dart';
import 'package:truck_on_route_mobile/features/citizen_map/demo_public_routes.dart';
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
    'id': 's-a',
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

  Future<List<PublicRouteSummary>> loadRoutes({
    String? search,
    double? latitude,
    double? longitude,
  }) async {
    listCalls++;
    lastSearch = search;
    if (failList) throw Exception('sin red');
    return routes;
  }

  Future<PublicRouteDetail> loadDetail(String id) async {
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

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CitizenMapScreen(controller: controller)),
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
    await tester.pumpWidget(MaterialApp(home: CitizenMapScreen.demo()));
    await tester.pump();
    expect(find.text(demoDataNotice), findsOneWidget);
    expect(find.textContaining('DEMO ·'), findsWidgets);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });
}
